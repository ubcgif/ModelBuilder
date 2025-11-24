function [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_meanNearestEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids)
% BUFFER_REF_MEANNEARESTELLIPSOID Calculate reference model buffer values.
%
% Each buffer cell takes the mean of the reference property values associated
% with the nearest data-bearing cells, and the maximum Ws of those cells.
% No distance weighting is used.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

fprintf('Painting %.1f m reference property buffers...\n ->Reference property is the mean from the nearest data cells.\n ->Smallness is the mean from the nearest data cells.\n', max(bufferDistances));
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
% This method takes the reference property from the nearest neighbor data
% cell. If multiple data-cells are the same distance, then their mean property is taken.
%
% Two storage mechanisms are used for the buffers.
% STORAGE 1:
% 3 vectors (of length nCellsTotal) that store the reference
% property, smallness weight, and nearest-neighbour distance for each
% buffer cell.
% Distance to nearest data cell - initialised to the maximum buffer
% distance
refBufferCurrMinDist = (max(bufferDistances) + 1) * ones(nCellsTotal,1);
% Distance weighted lower bound applying from that data cell
refBufferCurrRef = reshape(paintedModel3D.ref,nCellsTotal,1);
refBufferCurrWs = reshape(paintedModel3D.ws,nCellsTotal,1);
% Logical flag indicating whether there is more than 1 data cell at the same distance.
bRefBufferMoreThanOne = false(nCellsTotal,1);

% STORAGE 2:
% 4 vectors for storing all bounds when the distances to
% more than 1 data cell are equal
% Initial storage vector length
nRefBufferValues = nCellsTotal .* 10;
% Counter into the current position within the vectors
ivRefBufferDistances = 0;
% Vector of cell indices corresponding to the
% buffer cell that has multiple data cells at equal distances
iMoreRefBufferCell = zeros(nRefBufferValues,1);
% Vector of distances to each multiple data cell.
moreRefBufferDistances = zeros(nRefBufferValues,1);
% Vectors of properties from nearest data cell
moreRefBufferRef = zeros(nRefBufferValues,1);
moreRefBufferWs = zeros(nRefBufferValues,1);

% This additional storage is used to track where the reference property
% exceeds the default bounds. It is populated here, but is only used when
% calculating bounds buffers.
if isempty(paintedModel3D.lb)
    % Assign default bounds values if no default bounds have been assigned
    extremeRefProp.forLb = zeros(mesh.numZ, mesh.numX, mesh.numY);
    extremeRefProp.forUb = 1e3 * ones(mesh.numZ, mesh.numX, mesh.numY);
else
    % Use the already assigned default values
    extremeRefProp.forLb = paintedModel3D.lb;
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
            % NOTE: We don't need to calculate anything for the ellipsoid here,
            % because we only take the nearest neighbour values, and don't
            % apply any distance weighting

            newRef = refModelStorage.ref(i);
            newWs = refModelStorage.ws(i);

            % STEP 1 --------------------------------
            % If the distance to the current data cell is less
            % than previous data cells then keep the new distance,
            % and the new property and smallness.
            oldDistances = refBufferCurrMinDist(refBuffer.indices);
    %         lSmallerDistance = refBuffer.distanceFromCell < refBufferCurrMinDist(refBuffer.indices) | ...
    %             currentBufferDist < refBufferCurrMinDist(refBuffer.indices);
            lSmallerDistance = refBuffer.distanceFromCell < refBufferCurrMinDist(refBuffer.indices);
            refBufferCurrMinDist(refBuffer.indices(lSmallerDistance)) = refBuffer.distanceFromCell(lSmallerDistance);
            refBufferCurrRef(refBuffer.indices(lSmallerDistance)) = newRef;
            refBufferCurrWs(refBuffer.indices(lSmallerDistance)) = newWs;
            % Reset the multiple data cell flag
            bRefBufferMoreThanOne(refBuffer.indices(lSmallerDistance)) = 0;
            dataTypeFlags.refBuffer(refBuffer.indices(lSmallerDistance)) = currentDataType;

            % STEP 2 --------------------------------
            % If the distance to the current data cell is equal
            % to the previously stored distance, and the buffer cell
            % has NOT already been flagged as having multiple data
            % cells at the same distance, then transfer the
            % existing smallest distance information from the
            % other storage system.
            iEqualDistance = find(refBuffer.distanceFromCell == oldDistances);
            lFirstAdditionalBuffer = bRefBufferMoreThanOne(refBuffer.indices(iEqualDistance)) == 0;
            iCells2Update = refBuffer.indices(iEqualDistance(lFirstAdditionalBuffer));
            if ~isempty(iCells2Update)
                % Store existing numbers
                iStart = ivRefBufferDistances + 1;
                iEnd = ivRefBufferDistances + length(iCells2Update);

                if iEnd > nRefBufferValues
                    disp('Add reference property storage.');
                    nRefBufferValues = nRefBufferValues + (nCellsTotal .* 5);
                    iMoreRefBufferCell(nRefBufferValues) = 0;
                    moreRefBufferDistances(nRefBufferValues) = 0;
                    moreRefBufferRef(nRefBufferValues) = 0;
                    moreRefBufferWs(nRefBufferValues) = 0;
                end
                iMoreRefBufferCell(iStart:iEnd) = iCells2Update;
                moreRefBufferDistances(iStart:iEnd) = refBufferCurrMinDist(iCells2Update);
                moreRefBufferRef(iStart:iEnd) = newRef;
                moreRefBufferWs(iStart:iEnd) = newWs;
                ivRefBufferDistances = iEnd;
            end

            % STEP 3 --------------------------------
            % If the distance to the current data cell is equal
            % to the previously stored distance, and the buffer cell
            % HAS already been flagged as having multiple data
            % cells at the same distance, then store the
            % new additional smallest distance information.
            iCells2Update = refBuffer.indices(iEqualDistance);
            if ~isempty(iCells2Update)
                % Store existing numbers
                iStart = ivRefBufferDistances + 1;
                iEnd = ivRefBufferDistances + length(iCells2Update);

                if iEnd > nRefBufferValues
                    fprintf('Adding storage, ');
                    nRefBufferValues = nRefBufferValues + (nCellsTotal .* 5);
                    iMoreRefBufferCell(nRefBufferValues) = 0;
                    moreRefBufferDistances(nRefBufferValues) = 0;
                    moreRefBufferRef(nRefBufferValues) = 0;
                    moreRefBufferWs(nRefBufferValues) = 0;
                end
                iMoreRefBufferCell(iStart:iEnd) = iCells2Update;
                moreRefBufferDistances(iStart:iEnd) = refBuffer.distanceFromCell(iEqualDistance);
                moreRefBufferRef(iStart:iEnd) = newRef;
                moreRefBufferWs(iStart:iEnd) = newWs;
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

% Paint in the closest cells (those single cells that were the closest)
iSingleValues = find(bRefBufferMoreThanOne == 0 & lHasBuffer);
paintedModel3D.ref(iSingleValues) = refBufferCurrRef(iSingleValues);
paintedModel3D.ws(iSingleValues) = refBufferCurrWs(iSingleValues);

% Paint in those cells where many data cells lay at the same distance
iMultipleValues = find(bRefBufferMoreThanOne > 0 & lHasBuffer);
if ~isempty(iMultipleValues),
    % First delete cell information for those cells that were superceeded
    % by a single cell with smaller distance
    lRows2Delete = logical(1 - ismember(iMoreRefBufferCell, iMultipleValues));
    iMoreRefBufferCell(lRows2Delete) = [];
    moreRefBufferDistances(lRows2Delete) = [];
    moreRefBufferRef(lRows2Delete) = [];
    moreRefBufferWs(lRows2Delete) = [];

    % Paint the buffers.
    currStatusBar = statusbar('Painting reference property buffers...');
    for i = 1:length(iMultipleValues)
        currStatusBar = statusbar((i-1)/length(iMultipleValues),currStatusBar);
        lCurrCell = (iMoreRefBufferCell == iMultipleValues(i) & moreRefBufferDistances == refBufferCurrMinDist(iMultipleValues(i)));
        paintedModel3D.ref(iMultipleValues(i)) = mean(moreRefBufferRef(lCurrCell));
        paintedModel3D.ws(iMultipleValues(i)) = max(moreRefBufferWs(lCurrCell));
    end
    delete(currStatusBar);
end
