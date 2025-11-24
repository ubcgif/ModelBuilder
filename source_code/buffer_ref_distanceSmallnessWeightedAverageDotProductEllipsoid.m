function [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_distanceSmallnessWeightedAverageDotProductEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF)
% BUFFER_REF_DISTANCESMALLNESSWEIGHTEDAVERAGEDOTPRODUCT Calculate reference model buffer values.
%
% Each buffer cell takes the distance- and smallness-weighted average of the 
% adjacent data cells' reference properties. The cool part is that buffer
% distance is modified for each data cell to extend to the nearest of the
% designated buffer distance or the distance to adjacent data cells. We
% don't want the buffer to extend beyond cells that are closer to a
% different data cell. The dot product is used as a measure of the angle
% between the adjacent data cells and each buffer cell to determine if the
% data cell is nearby. The adjusted buffer is calculated for each data cell
% in the buffer zone, and the minimum of all adjusted distances is
% retained.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% save data.mat

fprintf('Painting <%.1f m reference property buffers...\n ->Reference property is smallness- and inverse-distance-weighted average from nearby data cells.\n ->Smallness is the highest inverse-distance-weighted of adjacent cells.\n', max(bufferDistances));
nCellsTotal = mesh.numX * mesh.numY * mesh.numZ;

% If using a lognormal distribution, then weighting needs to been done on log
% property values. Threshold zero values to near zero values prior to taking log. 
NEARZERO = 1e-9;
if isNormalPDF
    refValues = refModelStorage.ref;
else
    refValues = log10(max(refModelStorage.ref, NEARZERO));
end

% =========================================================================
% ASSIGN BUFFER STORAGE
% --------------------------
% Calculate the maximum number of cells in each dimension for the buffer
% block. This is simply the buffer distance divided by the minimum cell
% sizes.
minCellSize = [min(mesh.widthsZ), min(mesh.widthsX), min(mesh.widthsY)];
nBufferCells = floor(bufferDistances(:,ones(1,3)) ./ minCellSize(ones(numel(bufferDistances),1),:));

% Every cell that is used as a buffer is assigned a weighted average
% reference property. The weighting is based on both the distance from
% a data cell and the certainty (smallness) assigned to that data cells
% data type:
%   ref_weighted = sum(distanceWs * ref) / sum(distanceWs)
% bufferWsWeightedProps is a column vector that stores all the
% distanceWs * ref terms for the weighted average.

% Out of memory errors when the full
% nCellsTotal by nRefBufferValuesPerCell matrix is created, so instead
% start with an arbitrary multiple of nCellsTotal and increase storage
% later as necassary.

% Initial storage vector length
refPropertyBuffers.maxNumValues = nCellsTotal .* 7;
% 3 vectors for sparse matrix creation: I, J, X
% Vector of weighted average reference properties for each time a cell
% is used in a buffer. These are the values to be stored in the sparse
% matrix
refPropertyBuffers.wsWeightedProps_x4sparse = zeros(refPropertyBuffers.maxNumValues,1);
% Vector of cell indices corresponding to each weight. These are the
% row indices in the sparse matrix
refPropertyBuffers.cellIndex_i4sparse = zeros(refPropertyBuffers.maxNumValues,1);
% Vector of cell buffer counts. . These are the row indices in the sparse matrix.
% The counts are actually accumulated in a second vector that is only
% nCellsTotal long.
refPropertyBuffers.cellCount_j4sparse = zeros(refPropertyBuffers.maxNumValues,1);
refPropertyBuffers.cellCount = zeros(nCellsTotal,1);
% bufferWsWeights is a vector to store the sum of the distance weights
% for each cell
refPropertyBuffers.weights = zeros(nCellsTotal,1);
% The maximum Ws for each buffer cell is retained. This is initialised
% to the default ws assigned to each cell - either based on domains, a geology model, or a
% uniform default model.
refPropertyBuffers.maxWsV = reshape(paintedModel3D.ws,nCellsTotal,1);
%   refPropertyBuffers.maxWsV = doProperty.default.ws * ones(nCellsTotal,1);
% refPropertyBuffers.totalNum is a counter into the current position within
% the I, J, X vectors
refPropertyBuffers.totalNum = 0;

% This addition storage is used to track where the reference property
% exceeds the default bounds. It is populated here, but is only used when
% calculating bounds buffers.
if isempty(paintedModel3D.lb)
    % Assign default bounds values if no default bounds have been assigned
    extremeRefProp.forLb = NEARZERO * ones(mesh.numZ, mesh.numX, mesh.numY);
    extremeRefProp.forUb = 1e3 * ones(mesh.numZ, mesh.numX, mesh.numY);
else
    % Use the already assigned default values
    extremeRefProp.forLb = max(NEARZERO, paintedModel3D.lb);
    extremeRefProp.forUb = paintedModel3D.ub;
end

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Calculating buffers...');
currStatusBar = statusbar('Calculating reference property buffers...');
nCellWithRef = refModelStorage.count - 1;

% matlabpool open local
for i = 1:nCellWithRef
%     i =3;
    currStatusBar = statusbar((i - 1)/nCellWithRef,currStatusBar);

    % Get the buffer properties associated with the current cell's data type
    currentDataType = dataTypeFlags.refData(refModelStorage.subscripts(i,1), refModelStorage.subscripts(i,2), refModelStorage.subscripts(i,3));
%     currentEllipsoidID = ellipsoids.id(refModelStorage.subscripts(i,1), refModelStorage.subscripts(i,2), refModelStorage.subscripts(i,3));
    currentBufferDist = bufferDistances(currentDataType);
    % Make sure there is something to do. If there are no buffer cells,
    % then skip to next data cell. 
    currentNBufferCells = nBufferCells(currentDataType,:);
    
    if any(currentNBufferCells)
        % Ensure a minimum buffer block of 3 x 3 x 3
        currentNBufferCells = max(currentNBufferCells, [3 3 3]);

        % Find all buffer cells and any other data cells within the buffer zone
        [refBuffer, currData] = findBufferCellsEllipsoid(paintedModel3D.geologyID, paintedModel3D.completeSeismicUnits, mesh, dataTypeFlags.refData, refModelStorage.subscripts(i,:), currentNBufferCells, currentBufferDist, ellipsoids, currentDataType);

        % Number of cells in the original buffer zone
        nStartingBufferCells = numel(refBuffer.indices);

        % Get the coordinates of the current central data cell (around
        % which the buffer has been calculated)
        currCellCoords = [mesh.centersZ(refModelStorage.subscripts(i,1)), mesh.centersX(refModelStorage.subscripts(i,2)), mesh.centersY(refModelStorage.subscripts(i,3))];
        % Calculate the vectors to each buffer cell and normalise them by
        % their lengths
        vectors2BufferCells = refBuffer.coords - currCellCoords(ones(numel(refBuffer.distanceFromCell),1),:);
        vectors2BufferCellsNorm = vectors2BufferCells ./ refBuffer.distanceFromCell(:,ones(1,3));

        % Distance to nearest other data cell. Initiallised to the default
        % ellipsoid
        minimumBufferDistance = refBuffer.radius;

        % If there are no other data cells then continue using the standard
        % buffer distances
        if ~isempty(currData)
            % Otherwise we need to calculate new buffer distances that curve in
            % towards any other data cells. This ensures that the buffer only
            % extrapolates data as far as the next data point in any direction.
            % We calculate the angle between vectors to every buffer cell and
            % every data cell using the dot product (cos theta). If the angle >
            % 0 then there is a data cell within the same hemisphere as the
            % buffer cell, and the distance to the edge of the buffer needs to
            % reduced so that it matches the distance to the nearest data
            % cells. The buffer distance is interpolated based on the angle.

            % 2012 07 25: this is a stab at using a natural neighbor
            % interpolator instead of IDW. But the problem is that for a
            % single drill hole the triangulation is colinear, so natural
            % neighbour won't work.
%             F = griddata(currData.coords(:,2),currData.coords(:,3),currData.coords(:,1),...
%                 paintedModel3D.ref(sub2ind(size(paintedModel3D.ref),currData.subscripts(:,1), currData.subscripts(:,2), currData.subscripts(:,3))), ...
%                 refBuffer.coords(:,2),refBuffer.coords(:,3),refBuffer.coords(:,1),'natural');
            
            % Preallocate a vector of ones of the appropriate length 
            tVectorStorage = ones(nStartingBufferCells,1);
            % Calculate the vectors to each data-bearing cell and normalise them by
            % their lengths
            vector2DataNorm = (currData.coords - currCellCoords(ones(numel(currData.distances),1),:)) ./ currData.distances(:,ones(1,3));
            for j = 1:numel(currData.distances)
                % We only need to deflate the ellipsoid on the hemisphere facing the
                % data point. To assess this we only need to compare the
                % colatitudes and longitudes to find which buffer cells lie in
                % the same hemisphere as the data point
    %             lInHemisphere = (refBuffer.colatitude - pi/2) .* (currData.colatitude(j) - pi/2) > 0.0;
    %             lInAcuteHemisphere = (refBuffer.longitude - pi/2) .* (currData.longitude(j) - pi/2) >= 0 & refBuffer.colatitude >= currData.colatitude(j) & refBuffer.colatitude <= pi/2;
    % %             lInHemisphere = (refBuffer.colatitude - pi/2) .* (currData.colatitude - pi/2) >= 0.0 & (refBuffer.longitude - pi/2) .* (currData.longitude - pi/2) >= 0 ;
    % 
    % %             currDataVectorN = vector2DataNorm(j,:);
    % %             dotProd = dot(vectors2BufferCellsNorm(lInHemisphere,:), currDataVectorN(ones(nnz(lInHemisphere),1),:), 2);
    %             % Adjust the buffer distance inwards to the current data point
    %             angleFactor = zeros(nStartingBufferCells,1);
    %             angleFactor(lInAcuteHemisphere & lInHemisphere) = 1 - ((sin(refBuffer.colatitude(lInAcuteHemisphere & lInHemisphere)) - sin(currData.colatitude(j))) ./ (1 - sin(currData.colatitude(j))));
    %             angleFactor(~lInAcuteHemisphere & lInHemisphere) = 1 - (cos(currData.colatitude(j) ./ ((pi/2) + currData.colatitude(j))) - cos(refBuffer.colatitude(~lInAcuteHemisphere & lInHemisphere)));
    %             bufferDistanceToCurrentDataCell = refBuffer.radius + (angleFactor .* (currData.distances(j) - refBuffer.radius));
    %             % Save the minimum buffer distances
    %             minimumBufferDistance = min(bufferDistanceToCurrentDataCell, minimumBufferDistance);
    % 
                currDataVectorN = vector2DataNorm(j,:);
                % Inline version of the following dot product command
                dotProd = sum(vectors2BufferCellsNorm .* currDataVectorN(tVectorStorage,:), 2);
    %            dotProd = dot(vectors2BufferCellsNorm, currDataVectorN(tVectorStorage,:), 2);
                % Find all cells that are within 180 degrees of the current
                % data cell
                lPositiveAngles = dotProd > 0.0;
                dP = dotProd(lPositiveAngles);
                % Adjust the buffer distance inwards to the current data point
%                 angleFactor = dP .* dP .* dP;
                rad = refBuffer.radius(lPositiveAngles);
%                 bufferDistanceToCurrentDataCell = rad + (dP .* dP .* dP .* (currData.distances(j) - rad));
                bufferDistanceToCurrentDataCell = rad + (dP .* dP  .* (currData.distances(j) - rad));
%                 bufferDistanceToCurrentDataCell = rad + (dP  .* (currData.distances(j) - rad));
                % Save the minimum buffer distances
                minimumBufferDistance(lPositiveAngles) = min(bufferDistanceToCurrentDataCell, minimumBufferDistance(lPositiveAngles));
            end

            % Remove any candidate buffer cell that lies beyond the adjusted
            % buffer distance
            % This comparison is the same as minimumBufferDistance < refBuffer.distanceFromCell, but allows
            % for tolerance in the result due to numerical imprecision in the ellipsoid radius
            % formula
            lDelete = (minimumBufferDistance - refBuffer.distanceFromCell) < 1e-12 * tVectorStorage;
            refBuffer.indices(lDelete) = [];
            refBuffer.distanceFromCell(lDelete) = [];
            minimumBufferDistance(lDelete) = [];
            nStartingBufferCells = numel(refBuffer.indices);
        end

        % Check that there are any cells remaining in the buffer before
        % proceeding
        if nStartingBufferCells > 0
            % The new data to be applied
            newRef = refValues(i);
            newWs = refModelStorage.ws(i);

            % Proportion of distance from cell center to buffer
            % distance.
            t = refBuffer.distanceFromCell ./ minimumBufferDistance;
            distanceFactor = 1 - (t .* t);
%             distanceFactor = 1 - (t .^ 2);
%             distanceFactor = (cos(pi * t) + 1) / 2;
%             distanceFactorRef = (1 - t) .* (1 - t);
            distanceFactorRef = (1 - t) .^ 2; % A power of 8 or 16 is good
%             distanceFactorRef = (cos(pi * t) + 1) / 2;
            
%             figure
%             plot(t,(1 - t) .^ 2,'k.')
%             hold on
%             plot(t,(1 - t) .^ 16,'ro')
%             plot(t,(1 - t) .^ 8,'bx')
%             plot(t,(1 - t) .^ 4,'g^')
            
            % Calculate the new Ws for each cell in the buffer. This smoothly
            % transitions the data cell Ws to the background Ws values
            % stored in paintedModel3D.ws, with an inverse distance-squared
            % weighting
            distanceWs = paintedModel3D.ws(refBuffer.indices) + (distanceFactor .* (newWs - paintedModel3D.ws(refBuffer.indices)));

            % ReliabilityWeight is the same as distanceWs but
            % subtracts 1 so that
            % the weight approaches 0 at the edge of the buffer
            % and therefore smoothly transitions the properties
            % to outside the buffer.
            reliabilityWeightRef = distanceFactorRef .* (newWs - 1);

%             figure
%             plot(t,((1 - t) .^ 2) .* (newWs - 1),'k.')
%             hold on
%             plot(t,((1 - t) .^ 16) .* (newWs - 1),'ro')
%             plot(t,((1 - t) .^ 8) .* (newWs - 1),'bx')
%             plot(t,((1 - t) .^ 4) .* (newWs - 1),'g^')
            
            % Calculate weighted property. The property of
            % each buffer cell is weighted by (Ws - 1: the Ws
            % magnitude above 0) of each time the cell is
            % used as a buffer. The final property is the sum
            % of all the weighted properties divided by the sum
            % of the weights. This weighted average data will
            % reflect the contribution of all adjacent cells
            % weighted by data quality (map versus drilling)
            % and distance (distance factor). The maximum Ws
            % encountered for each cell will be used as its Ws.
            % Store the weighted property
            iStart = refPropertyBuffers.totalNum + 1;
            iEnd = refPropertyBuffers.totalNum + nStartingBufferCells;

            % Increment the count of the number of available reference properties stored
            % in each model cell
            refPropertyBuffers.cellCount(refBuffer.indices) = refPropertyBuffers.cellCount(refBuffer.indices) + 1;

            % Add more storage to the structure if necassary
            if iEnd > refPropertyBuffers.maxNumValues
                fprintf('    Add reference property buffer storage.\n');
                refPropertyBuffers.maxNumValues = refPropertyBuffers.maxNumValues + (nCellsTotal .* 10);
                refPropertyBuffers.wsWeightedProps_x4sparse(refPropertyBuffers.maxNumValues) = 0;
                refPropertyBuffers.cellIndex_i4sparse(refPropertyBuffers.maxNumValues) = 0;
                refPropertyBuffers.cellCount_j4sparse(refPropertyBuffers.maxNumValues) = 0;
            end

            % Add the new reference buffer data to the reference buffer structure that is
            % used to create the sparse matrix (need matrix indices I, J, and data X)
            refPropertyBuffers.cellIndex_i4sparse(iStart:iEnd) = refBuffer.indices;
            refPropertyBuffers.cellCount_j4sparse(iStart:iEnd) = refPropertyBuffers.cellCount(refBuffer.indices);
            refPropertyBuffers.wsWeightedProps_x4sparse(iStart:iEnd) = reliabilityWeightRef .* newRef;

            % Increment the storage indices of the cells in
            % this buffer
            refPropertyBuffers.totalNum = iEnd;

            % Store the sum of the weights
            refPropertyBuffers.weights(refBuffer.indices) = refPropertyBuffers.weights(refBuffer.indices) + reliabilityWeightRef;

            % Store the maximum Ws. This ensures that the
            % smallness never decreases within a buffer
            % cell. This is important if domains or a geological model has been
            % set with Ws > defaultWs.
            refPropertyBuffers.maxWsV(refBuffer.indices) = max(refPropertyBuffers.maxWsV(refBuffer.indices), distanceWs);

            % Update the buffer data type for all cells in the new
            % buffer. Keep the minimum value above 0 (the most reliable data). 
            lFlags2Update = dataTypeFlags.refBuffer(refBuffer.indices) <= 0 | dataTypeFlags.refBuffer(refBuffer.indices) > currentDataType;
            dataTypeFlags.refBuffer(refBuffer.indices(lFlags2Update)) = currentDataType;

            % Keep track of where the reference properties exceed the default
            % bounds in case bounds need to be set.
            if isNormalPDF
                extremeRefProp.forLb(refBuffer.indices) = min(newRef, extremeRefProp.forLb(refBuffer.indices));
                extremeRefProp.forUb(refBuffer.indices) = max(newRef, extremeRefProp.forUb(refBuffer.indices));
            else
                extremeRefProp.forLb(refBuffer.indices) = min(10.^newRef, extremeRefProp.forLb(refBuffer.indices));
                extremeRefProp.forUb(refBuffer.indices) = max(10.^newRef, extremeRefProp.forUb(refBuffer.indices));
            end
        end
    end
end
delete(statusbar);
% matlabpool close

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Assigning properties to buffers...');

% convert the bufferBit to a vector
vRefBufferBit = reshape(dataTypeFlags.refBuffer, nCellsTotal, 1);

% Find which cells are used in the buffers
iHasBuffer = find(vRefBufferBit > 0 & refPropertyBuffers.weights > 0);
lvectorHasBuffer = refPropertyBuffers.cellCount_j4sparse > 0;

if nnz(iHasBuffer) > 0
    % Paint the weighted properties for all the buffer cells
    sparseBuffers = sparse(refPropertyBuffers.cellIndex_i4sparse(lvectorHasBuffer), refPropertyBuffers.cellCount_j4sparse(lvectorHasBuffer), refPropertyBuffers.wsWeightedProps_x4sparse(lvectorHasBuffer), nCellsTotal, max(refPropertyBuffers.cellCount_j4sparse(lvectorHasBuffer)));
    if isNormalPDF
        paintedModel3D.ref(iHasBuffer) = full(sum(sparseBuffers(iHasBuffer,:), 2)) ./ refPropertyBuffers.weights(iHasBuffer);
    else
        paintedModel3D.ref(iHasBuffer) = 10.^(full(sum(sparseBuffers(iHasBuffer,:), 2)) ./ refPropertyBuffers.weights(iHasBuffer));
    end        

    % Paint the maximum Ws for all of the buffer cells.
    paintedModel3D.ws(iHasBuffer) = refPropertyBuffers.maxWsV(iHasBuffer);
else
    disp('    Reference property buffers could not be applied to any cells.');
end