function [paintedModel3D, dataTypeFlags] = buffer_bounds_distanceSmallnessWeightedAverageDotProdEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF)
% BUFFER_BOUNDS_DISTANCESMALLNESSWEIGHTEDAVERAGEDOTPRODELLIPSOID Calculate bounds model buffer values.
%
% Each buffer cell takes the distance- and smallness-weighted average
% bounds from all adjacent cells. The buffer is deflated using the dot
% product method to ensure no data extend beyond another observation.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

fprintf('Painting <%.1f m bounds buffers...\n  ->Smallness- and inverse distance-weighted average of all adjacent data cells.\n', max(bufferDistances))
nCellsTotal = mesh.numX * mesh.numY * mesh.numZ;

NEARZERO = 1e-9;
if isNormalPDF
    lbValues = boundsModelStorage.lb;
    ubValues = boundsModelStorage.ub;
else
    lbValues = log10(max(boundsModelStorage.lb, NEARZERO));
    ubValues = log10(max(boundsModelStorage.ub, NEARZERO));
end

% =========================================================================
% ASSIGN BUFFER STORAGE
% --------------------------
disp('  Preparing buffer storage...');
% Calculate the maximum number of cells in each dimension for the buffer
% block. This is simply the buffer distance divided by the minimum cell
% sizes.
minCellSize = [min(mesh.widthsZ), min(mesh.widthsX), min(mesh.widthsY)];
nBufferCells = floor(bufferDistances(:,ones(1,3)) ./ minCellSize(ones(numel(bufferDistances),1),:));

% Every cell that is used as a buffer is assigned a weighted average
% bounds  property. The weighting is based on both the distance from
% a data cell and the certainty (smallness) assigned to that data cells
% data type:
%   ref_weighted = sum(distanceWs * ref) / sum(distanceWs)
% ref_weighted is a column vector that stores all the
% distanceWs * ref terms for the weighted average.

% Out of memory errors when the full
% nCellsTotal by nboundsBufferValuesPerCell matrix is created, so instead
% start with an arbitrary multiple of nCellsTotal and increase storage
% later as necassary.

% Initial storage vector length
boundsBuffers.maxNumValues = nCellsTotal .* 5;
% 3 vectors for sparse matrix creation: I, J, X
% Vectors of weighted average bounds  for each time a cell
% is used in a buffer. These are the values to be stored in the sparse
% matrix
boundsBuffers.wsWeightedLb_x4sparse = zeros(boundsBuffers.maxNumValues,1);
boundsBuffers.wsWeightedUb_x4sparse = zeros(boundsBuffers.maxNumValues,1);
% Vector of cell indices corresponding to each weight. These are the
% row indices in the sparse matrix
boundsBuffers.cellIndex_i4sparse = zeros(boundsBuffers.maxNumValues,1);
% Vector of cell buffer counts. These are the column indices in the sparse matrix.
% The counts are actually accumulated in a second vector that is only
% nCellsTotal long.
boundsBuffers.cellCount_j4sparse = zeros(boundsBuffers.maxNumValues,1);
boundsBuffers.cellCount = zeros(nCellsTotal,1);
% Vector to store the sum of the distance weights
% for each cell
boundsBuffers.weights = zeros(nCellsTotal,1);
% boundsBuffers.totalNum is a counter into the current position within
% the I, J, X vectors
boundsBuffers.totalNum = 0;

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Calculating buffers...');
currStatusBar = statusbar('Calculating bounds buffers...');
nCellWithBounds = boundsModelStorage.count - 1;

for i = 1:nCellWithBounds
    currStatusBar = statusbar((i - 1)/nCellWithBounds,currStatusBar);
  
    % Get the buffer properties associated with the current cell's data type
    currentDataType = dataTypeFlags.boundsData(boundsModelStorage.subscripts(i,1), boundsModelStorage.subscripts(i,2), boundsModelStorage.subscripts(i,3));
    currentBufferDist = bufferDistances(currentDataType);
    % Make sure there is something to do. If there are no buffer cells,
    % then skip to next data cell. 
    currentNBufferCells = nBufferCells(currentDataType,:);
    
    if any(currentNBufferCells)
        % Ensure a minimum buffer block of 3 x 3 x 3
        currentNBufferCells = max(currentNBufferCells, [3 3 3]);

        % Find all buffer cells within the buffer zone
        [boundsBuffer, currData] = findBufferCellsEllipsoid(paintedModel3D.geologyID, paintedModel3D.completeSeismicUnits, mesh, dataTypeFlags.boundsData, boundsModelStorage.subscripts(i,:), currentNBufferCells, currentBufferDist, ellipsoids, currentDataType);

        % Number of cells in the original buffer zone
        nStartingBufferCells = numel(boundsBuffer.indices);

        % Get the coordinates of the current central data cell (around
        % which the buffer has been calculated)
        currCellCoords = [mesh.centersZ(boundsModelStorage.subscripts(i,1)), mesh.centersX(boundsModelStorage.subscripts(i,2)), mesh.centersY(boundsModelStorage.subscripts(i,3))];
        % Calculate the vectors to each buffer cell and normalise them by
        % their lengths
        vectors2BufferCells = boundsBuffer.coords - currCellCoords(ones(numel(boundsBuffer.distanceFromCell),1),:);
        vectors2BufferCellsNorm = vectors2BufferCells ./ boundsBuffer.distanceFromCell(:,ones(1,3));

        % To calculate the radius of the ellipsoid in any direction, we use
        % a spherical coordinate parameterisation as descibed by 
        % http://mathworld.wolfram.com/Ellipsoid.html, where the phi is latitude
        % (degrees from C axis), and theta is longitude (degrees from A
        % axis), and radius is the distance to the ellipsoid along each buffer
        % cell's vector
    %     aAxisNorm = ellipsoids.ellipsoidAxes_in_cartesianSpace(:,3,currentEllipsoidID)' ./ norm(ellipsoids.ellipsoidAxes_in_cartesianSpace(:,3,currentEllipsoidID));
    %     cAxisNorm = ellipsoids.ellipsoidAxes_in_cartesianSpace(:,2,currentEllipsoidID)' ./ norm(ellipsoids.ellipsoidAxes_in_cartesianSpace(:,2,currentEllipsoidID));
    %     phi = acos(dot(cAxisNorm(ones(nStartingBufferCells,1),:), vectors2BufferCellsNorm, 2));
    %     theta = acos(dot(aAxisNorm(ones(nStartingBufferCells,1),:), vectors2BufferCellsNorm, 2));
    %     radius = sqrt(1 ./ ...
    %         ((((cos(theta) .^ 2) .* (sin(phi) .^ 2)) ./ ((currentBufferDist .* ellipsoids.aLengthMajorAxis(currentEllipsoidID)) .^ 2)) + ...
    %         (((sin(theta) .^ 2) .* (sin(phi) .^ 2)) ./ ((currentBufferDist .* ellipsoids.bLengthInterAxis(currentEllipsoidID)) .^ 2)) + ...
    %         ((cos(phi) .^ 2) ./ ((currentBufferDist .* ellipsoids.cLengthMinorAxis(currentEllipsoidID)) .^ 2))));

        % Distance to nearest other data cell. Initiallised to the default
        % ellipsoid
        minimumBufferDistance = boundsBuffer.radius;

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

            % Preallocate a vector of ones of the appropriate length 
            tVectorStorage = ones(numel(boundsBuffer.indices),1);
            % Calculate the vectors to each buffer cell and normalise them by
            % their lengths
            vector2DataNorm = (currData.coords - currCellCoords(ones(numel(currData.distances),1),:)) ./ currData.distances(:,ones(1,3));
            for j = 1:numel(currData.distances)
                currDataVectorN = vector2DataNorm(j,:);
                % Inline version of the following dot product command
                dotProd = sum(vectors2BufferCellsNorm .* currDataVectorN(tVectorStorage,:), 2);
    %             dotProd = dot(vectors2BufferCellsNorm, currDataVectorN(tVectorStorage,:), 2);
                % Find all cells that are within 180 degrees of the current
                % data cell
                lPositiveAngles = dotProd > 0.0;
                dP = dotProd(lPositiveAngles);
                % Adjust the buffer distance inwards to the current data point
                angleFactor = dP .* dP .* dP;
                rad = boundsBuffer.radius(lPositiveAngles);
                bufferDistanceToCurrentDataCell = rad + (angleFactor .* (currData.distances(j) - rad));
                % Save the minimum buffer distances
                minimumBufferDistance(lPositiveAngles) = min(bufferDistanceToCurrentDataCell, minimumBufferDistance(lPositiveAngles));
            end

            % Remove any candidate buffer cell that lies beyond the adjusted
            % buffer distances
            % This comparison is the same as minimumBufferDistance < boundsBuffer.distanceFromCell, but allows
            % for tolerance in the result due to numerical imprecision in the ellipsoid radius
            % formula
            lDelete = (minimumBufferDistance - boundsBuffer.distanceFromCell) < 1e-12 * tVectorStorage;
            boundsBuffer.indices(lDelete) = [];
            boundsBuffer.distanceFromCell(lDelete) = [];
            minimumBufferDistance(lDelete) = [];
            nStartingBufferCells = numel(boundsBuffer.indices);
        end

        % Check that there are any cells remaining in the buffer before
        % proceeding
        if nStartingBufferCells > 0
            newLb = lbValues(i);
            newUb = ubValues(i);
            newWs = boundsModelStorage.ws(i);

            % Proportion of distance from cell center to buffer
            % distance.
            t = boundsBuffer.distanceFromCell ./ minimumBufferDistance;
            distanceFactor = 1 - (t .* t);
%             distanceFactor = (1 - t) .^ 4;

            % ReliabilityWeight distance-weights the smallness value - 1 so as
            % to indicate the reliability of the contribution in each cell. It
            % goes from newWs-1 at the data cell to 0 at the edge of the buffer
            reliabilityWeightBounds = distanceFactor .* (newWs - 1);

            % Determine the background bounds in the buffer. Although this is
            % primarily defined by the default bounds, it also allows for
            % extremem physical property observations as stored in
            % extremeRefProp
            if isNormalPDF
                backgroundLb = min(paintedModel3D.lb(boundsBuffer.indices), extremeRefProp.forLb(boundsBuffer.indices));
                backgroundUb = max(paintedModel3D.ub(boundsBuffer.indices), extremeRefProp.forUb(boundsBuffer.indices));
            else
                % Weighting needs to be done on log10(X), but we need to be
                % careful not to take log10(0). Threshold zeros to equal
                % 1e-9. In the final model output these values will be
                % basically zero.
                backgroundLb = log10(max(min(paintedModel3D.lb(boundsBuffer.indices), extremeRefProp.forLb(boundsBuffer.indices)), NEARZERO));
                backgroundUb = log10(max(paintedModel3D.ub(boundsBuffer.indices), extremeRefProp.forUb(boundsBuffer.indices)));
            end
            
            % Calculate distance-weighted bounds
            distanceLb = backgroundLb + (distanceFactor .* (newLb - backgroundLb));
            distanceUb = backgroundUb + (distanceFactor .* (newUb - backgroundUb));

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
            iStart = boundsBuffers.totalNum + 1;
            iEnd = boundsBuffers.totalNum + numel(boundsBuffer.indices);

            % Increment the count of the number of available bounds  stored
            % in each model cell
            boundsBuffers.cellCount(boundsBuffer.indices) = boundsBuffers.cellCount(boundsBuffer.indices) + 1;

            % Add more storage to the structure if necassary
            if iEnd > boundsBuffers.maxNumValues
%                 fprintf('    Add bounds buffer storage.\n');
                boundsBuffers.maxNumValues = boundsBuffers.maxNumValues + (nCellsTotal .* 10);
                boundsBuffers.wsWeightedLb_x4sparse(boundsBuffers.maxNumValues) = 0;
                boundsBuffers.wsWeightedUb_x4sparse(boundsBuffers.maxNumValues) = 0;
                boundsBuffers.cellIndex_i4sparse(boundsBuffers.maxNumValues) = 0;
                boundsBuffers.cellCount_j4sparse(boundsBuffers.maxNumValues) = 0;
            end

            % Add the new bounds  buffer data to the bounds  buffer structure that is
            % used to create the sparse matrix (need matrix indices I, J, and data X)
            boundsBuffers.cellIndex_i4sparse(iStart:iEnd) = boundsBuffer.indices;
            boundsBuffers.cellCount_j4sparse(iStart:iEnd) = boundsBuffers.cellCount(boundsBuffer.indices);
            boundsBuffers.wsWeightedLb_x4sparse(iStart:iEnd) = reliabilityWeightBounds .* distanceLb;
            boundsBuffers.wsWeightedUb_x4sparse(iStart:iEnd) = reliabilityWeightBounds .* distanceUb;

            % Increment the storage indices of the cells in
            % this buffer
            boundsBuffers.totalNum = iEnd;

            % Store the sum of the weights
            boundsBuffers.weights(boundsBuffer.indices) = boundsBuffers.weights(boundsBuffer.indices) + reliabilityWeightBounds;

            % Update the buffer bit for all cells in the new
            % buffer. Some of these will already be 1.
            lFlags2Update = dataTypeFlags.boundsBuffer(boundsBuffer.indices) <= 0 | dataTypeFlags.boundsBuffer(boundsBuffer.indices) > currentDataType;
            dataTypeFlags.boundsBuffer(boundsBuffer.indices(lFlags2Update)) = currentDataType;
        end
    end
end
delete(statusbar);

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Assigning properties to buffers...');
clear lbValues ubValues;

% convert the bufferBit to a vector
vBoundsBufferBit = reshape(dataTypeFlags.boundsBuffer, nCellsTotal, 1);

tempLb = paintedModel3D.lb;
tempUb = paintedModel3D.ub;

% Find which cells are used in the buffers
iHasBuffer = find(vBoundsBufferBit > 0 & boundsBuffers.weights > 0);
lvectorHasBuffer = boundsBuffers.cellCount_j4sparse > 0;

if nnz(iHasBuffer) > 0
    % Paint the weighted properties for all the buffer cells
    sparseBuffersLb = sparse(boundsBuffers.cellIndex_i4sparse(lvectorHasBuffer), boundsBuffers.cellCount_j4sparse(lvectorHasBuffer), boundsBuffers.wsWeightedLb_x4sparse(lvectorHasBuffer), nCellsTotal, max(boundsBuffers.cellCount_j4sparse(lvectorHasBuffer)));
    if isNormalPDF
        tempLb(iHasBuffer) = full(sum(sparseBuffersLb(iHasBuffer,:), 2)) ./ boundsBuffers.weights(iHasBuffer);
    else
        tempLb(iHasBuffer) = 10.^(full(sum(sparseBuffersLb(iHasBuffer,:), 2)) ./ boundsBuffers.weights(iHasBuffer));
    end        
    clear sparseBuffersLb boundsBuffers.wsWeightedLb_x4sparse

    sparseBuffersUb = sparse(boundsBuffers.cellIndex_i4sparse(lvectorHasBuffer), boundsBuffers.cellCount_j4sparse(lvectorHasBuffer), boundsBuffers.wsWeightedUb_x4sparse(lvectorHasBuffer), nCellsTotal, max(boundsBuffers.cellCount_j4sparse(lvectorHasBuffer)));
    if isNormalPDF
        tempUb(iHasBuffer) = full(sum(sparseBuffersUb(iHasBuffer,:), 2)) ./ boundsBuffers.weights(iHasBuffer);
    else
        tempUb(iHasBuffer) = 10.^(full(sum(sparseBuffersUb(iHasBuffer,:), 2)) ./ boundsBuffers.weights(iHasBuffer));
    end        
    clear sparseBuffersUb boundsBuffers.wsWeightedUb_x4sparse boundsBuffers.cellIndex_i4sparse boundsBuffers.cellCount_j4sparse

%     if ~isempty(paintedModel3D.ref)
%         % Ensure that reference property is within or equal to bounds
%         % Paint the lower bounds for all the buffer cells
%         paintedModel3D.lb(:) = min(tempLb(:), paintedModel3D.ref(:));
%         % Paint the upper bounds for all the buffer cells
%         paintedModel3D.ub(:) = max(tempUb(:), paintedModel3D.ref(:));
%     else
        % Paint the lower bounds for all the buffer cells
        paintedModel3D.lb(:) = tempLb(:);
        % Paint the upper bounds for all the buffer cells
        paintedModel3D.ub(:) = tempUb(:);
%     end
else
    disp('    Bounds buffers could not be applied to any cells.');
end