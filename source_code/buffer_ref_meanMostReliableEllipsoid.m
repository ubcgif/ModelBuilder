function [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_meanMostReliableEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids)
% BUFFER_REF_MEANMOSTRELIABLEELLIPSOID Calculate reference model buffer values.
%
% Each buffer cell takes the mean of the most reliable reference property
% values associated with adjacent data-bearing cells. Reliability is
% measured by distance- and smallness-weighting.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

fprintf('Painting <%.1f m reference property buffers...\n ->Reference property is the mean from the most reliable adjacent data cells.\n ->Smallness is the maximum from the most reliable adjacent data cells.\n', max(bufferDistances));
nCellsTotal = mesh.numX * mesh.numY * mesh.numZ;

% =========================================================================
% ASSIGN BUFFER STORAGE
% --------------------------
disp('  Preparing buffer storage...');
% Calculate the maximum number of cells in each dimension for the buffer
% block. This is simply the buffer distance divided by the minimum cell
% sizes.
minCellSize = [min(mesh.widthsZ), min(mesh.widthsX), min(mesh.widthsY)];
nBufferCells = floor(bufferDistances(:,ones(1,3)) ./ minCellSize(ones(length(bufferDistances),1),:));

% Where only a single data cell lies within the buffer zone, the properties
% assigned in the buffer are just those of the data cell. But, if adjacent
% buffers overlap then how are properties assigned in the overlapping zones?
% This method calculates a distance- and smallness-weighted reliability
% score to indicate the contribution of each data-bearing cell's properties
% to each unconstrained cell. The property associated with the highest
% reliability score in each cell is taken. If multiple data-cells
% contribute the same reliability, then their mean property is taken.
%
% Two storage mechanisms are used for the buffers.
% STORAGE 1:
% 3 vectors (of length nCellsTotal) that store the reference
% property, smallness weight, and computed reliability score for each
% buffer cell.
refBufferCurrRef = reshape(paintedModel3D.ref,nCellsTotal,1);
refBufferCurrWs = reshape(paintedModel3D.ws,nCellsTotal,1);
refBufferCurrReliability = -ones(nCellsTotal,1);
% Logical flag indicating whether there is more than 1 data cell
% contributes the same reliability score.
bRefBufferMoreThanOne = false(nCellsTotal,1);

% STORAGE 2:
% 4 vectors for storing all bounds when the distances to
% more than 1 data cell are equal
% Initial storage vector length
nRefBufferValues = nCellsTotal .* 10;
% Counter into the current position within the vectors
ivRefBufferDistances = 0;
% Vector of cell indices corresponding to the
% buffer cell that has multiple data cells with equal reliability scores
iMoreRefBufferCell = zeros(nRefBufferValues,1);
% Reference properties, smallness weights, and reliability scores from each
% adjacent data-bearing cell.
moreRefBufferRef = zeros(nRefBufferValues,1);
moreRefBufferWs = zeros(nRefBufferValues,1);
moreRefBufferReliability = -ones(nRefBufferValues,1);

% This additional storage is used to track where the reference property
% exceeds the default bounds. It is populated here, but is only used when
% calculating bounds buffers.
if isempty(paintedModel3D.lb)
    % Assign default bounds values if no default bounds have been assigned
    extremeRefProp.forLb = 1e-9 * ones(mesh.numZ, mesh.numX, mesh.numY);
    extremeRefProp.forUb = 1e3 * ones(mesh.numZ, mesh.numX, mesh.numY);
else
    % Use the already assigned default values
    extremeRefProp.forLb = max(1e-9, paintedModel3D.lb);
    extremeRefProp.forUb = paintedModel3D.ub;
end

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Calculating buffers...');
currStatusBar = statusbar('Calculating reference property buffers...');
nCellWithRef = refModelStorage.count - 1;

for i = 1:nCellWithRef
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
        refBuffer = findBufferCellsEllipsoid(paintedModel3D.geologyID, paintedModel3D.completeSeismicUnits, mesh, dataTypeFlags.refData, refModelStorage.subscripts(i,:), currentNBufferCells, currentBufferDist, ellipsoids, currentDataType);

        % Number of cells in the original buffer zone
        nStartingBufferCells = length(refBuffer.indices);

        % Ensure there are some buffer cells to process
        if nStartingBufferCells > 0
            % The new data to be applied
            newRef = refModelStorage.ref(i);
            newWs = refModelStorage.ws(i);

            % Proportion of distance from cell center to buffer
            % distance.
            t = refBuffer.distanceFromCell ./ refBuffer.radius;
            distanceFactor = 1 - (t .* t);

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
            reliabilityWeightRef = distanceFactor .* (newWs - 1);

            % STEP 1 --------------------------------
            % If the reliability weight for the current data cell is greater
            % than for previous data cells then keep the new reference
            % property, distance-weighted smallness, and reliability weight.
            oldReliability = refBufferCurrReliability(refBuffer.indices);
            lMostReliable = reliabilityWeightRef > refBufferCurrReliability(refBuffer.indices);
            refBufferCurrRef(refBuffer.indices(lMostReliable)) = newRef;
            refBufferCurrWs(refBuffer.indices(lMostReliable)) = distanceWs(lMostReliable);
            refBufferCurrReliability(refBuffer.indices(lMostReliable)) = reliabilityWeightRef(lMostReliable);
            % Reset the multiple data cell flag, as the properties are 
            % defined by only one data cell.
            bRefBufferMoreThanOne(refBuffer.indices(lMostReliable)) = 0;
            dataTypeFlags.refBuffer(refBuffer.indices(lMostReliable)) = currentDataType;

            % STEP 2 --------------------------------
            % If the reliability weight for the current data cell is equal
            % to the previously stored reliability weight, and the buffer cell
            % has NOT already been flagged as having multiple data
            % cells at the same distance, then transfer the previously-stored cell  
            % information into the second storage system.
            iEquallyReliable = find(reliabilityWeightRef == oldReliability);
            lFirstAdditionalBuffer = bRefBufferMoreThanOne(refBuffer.indices(iEquallyReliable)) == 0;
            iCells2Update = refBuffer.indices(iEquallyReliable(lFirstAdditionalBuffer));
            if ~isempty(iCells2Update)
                % Find how many cells need to be stored
                iStart = ivRefBufferDistances + 1;
                iEnd = ivRefBufferDistances + length(iCells2Update);

                % Check if we are about to exceed the pre-allocation size. If
                % so, then find more memory.
                if iEnd > nRefBufferValues
                    disp('Add reference property storage.');
                    nRefBufferValues = nRefBufferValues + (nCellsTotal .* 5);
                    iMoreRefBufferCell(nRefBufferValues) = 0;
                    moreRefBufferRef(nRefBufferValues) = 0;
                    moreRefBufferWs(nRefBufferValues) = 0;
                    moreRefBufferReliability = -1;
                end

                % Store the old information, including the indices to the
                % updated cells, the properties, weights, and reliabilities
                iMoreRefBufferCell(iStart:iEnd) = iCells2Update;
                moreRefBufferRef(iStart:iEnd) = refBufferCurrRef(iCells2Update);
                moreRefBufferWs(iStart:iEnd) = refBufferCurrWs(iCells2Update);
                moreRefBufferReliability(iStart:iEnd) = refBufferCurrReliability(iCells2Update);
                ivRefBufferDistances = iEnd;
            end

            % STEP 3 --------------------------------
            % If the reliability weight for the current data cell is equal
            % to the previously stored reliability weight, and the buffer cell
            % HAS already been flagged as having multiple data
            % cells at the same distance, then store the
            % new cell information.
            iCells2Update = refBuffer.indices(iEquallyReliable);
            if ~isempty(iCells2Update)
                % Store existing numbers
                iStart = ivRefBufferDistances + 1;
                iEnd = ivRefBufferDistances + length(iCells2Update);

                if iEnd > nRefBufferValues
                    fprintf('Adding storage, ');
                    nRefBufferValues = nRefBufferValues + (nCellsTotal .* 5);
                    iMoreRefBufferCell(nRefBufferValues) = 0;
                    moreRefBufferRef(nRefBufferValues) = 0;
                    moreRefBufferWs(nRefBufferValues) = 0;
                    moreRefBufferReliability = -1;
                end
                iMoreRefBufferCell(iStart:iEnd) = iCells2Update;
                moreRefBufferRef(iStart:iEnd) = newRef;
                moreRefBufferWs(iStart:iEnd) = distanceWs(iEquallyReliable);
                moreRefBufferReliability(iStart:iEnd) = reliabilityWeightRef(iEquallyReliable);
                ivRefBufferDistances = iEnd;
            end
            bRefBufferMoreThanOne(iCells2Update) = 1;

            % Update the buffer data type for all cells in the new
            % buffer. Keep the minimum value above 0 (the most reliable data). 
            lFlags2Update = dataTypeFlags.refBuffer(refBuffer.indices) <= 0 | dataTypeFlags.refBuffer(refBuffer.indices) > currentDataType;
            dataTypeFlags.refBuffer(refBuffer.indices(lFlags2Update)) = currentDataType;

            % Keep track of where the reference properties exceed the default
            % bounds in case bounds need to be set.
            extremeRefProp.forLb(refBuffer.indices) = min(newRef, extremeRefProp.forLb(refBuffer.indices));
            extremeRefProp.forUb(refBuffer.indices) = max(newRef, extremeRefProp.forUb(refBuffer.indices));
        end
    end
end
delete(statusbar);

% =========================================================================
% CALCULATE REFERENCE PROPERTY BUFFERS
% --------------------------
disp('  Assigning properties to buffers...');

% convert the bufferBit to a vector
vRefBufferBit = reshape(dataTypeFlags.refBuffer, nCellsTotal, 1);

% Find which cells are used in the buffers
lHasBuffer = vRefBufferBit > 0;

% Paint in the most reliable cells (those that had single highest
% reliability scores)
iSingleValues = find(bRefBufferMoreThanOne == 0 & lHasBuffer);
paintedModel3D.ref(iSingleValues) = refBufferCurrRef(iSingleValues);
paintedModel3D.ws(iSingleValues) = refBufferCurrWs(iSingleValues);

% Paint in those cells where many data cells contributed equal reliability
% scores
iMultipleValues = find(bRefBufferMoreThanOne > 0 & lHasBuffer);
if ~isempty(iMultipleValues),
    % First delete cell information for those cells that were superceeded
    % by a single cell with a higher reliability score
    lRows2Delete = ~ismember(iMoreRefBufferCell, iMultipleValues);
    iMoreRefBufferCell(lRows2Delete) = [];
    moreRefBufferRef(lRows2Delete) = [];
    moreRefBufferWs(lRows2Delete) = [];
    moreRefBufferReliability(lRows2Delete) = [];
    
    % Paint the buffers.
    currStatusBar = statusbar('Painting reference property buffers...');
    for i = 1:length(iMultipleValues)
        currStatusBar = statusbar((i-1)/length(iMultipleValues),currStatusBar);
        lCurrCell = (iMoreRefBufferCell == iMultipleValues(i) & moreRefBufferReliability == refBufferCurrReliability(iMultipleValues(i)));
        paintedModel3D.ref(iMultipleValues(i)) = mean(moreRefBufferRef(lCurrCell));
        paintedModel3D.ws(iMultipleValues(i)) = max(moreRefBufferWs(lCurrCell));
    end
    delete(currStatusBar);
end
