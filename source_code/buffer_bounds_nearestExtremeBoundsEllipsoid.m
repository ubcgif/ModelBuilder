function [paintedModel3D, dataTypeFlags] = buffer_bounds_nearestExtremeBoundsEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids)
% BUFFER_BOUNDS_NEARESTEXTREMEBOUNDSELLIPSOID Calculate bounds model buffer values.
%
% Each buffer cell takes the most extreme bounds from the nearest data cell.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

fprintf('Painting <%.1f m bounds buffers...\n  ->Most extreme bounds from nearest data cells.\n', max(bufferDistances))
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

% STORAGE: 4 vectors (of length nCellsTotal) that store the minimum
% distance to a data cell for each buffer cell, the most extreme bounds associated
% with the data cells with the shortest distance are kept.
% Minimum distances to nearby data
boundsBufferCurrMinDistLb = max(bufferDistances) * ones(nCellsTotal,1);
boundsBufferCurrMinDistUb = boundsBufferCurrMinDistLb;
% Most extreme lower bound applying from that data cell
boundsBufferCurrLb = 1e6 * ones(nCellsTotal,1);
% Most extreme upper bound applying from that data cell
boundsBufferCurrUb = -1e6 * ones(nCellsTotal,1);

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
        boundsBuffer = findBufferCellsEllipsoid(paintedModel3D.geologyID, paintedModel3D.completeSeismicUnits, mesh, dataTypeFlags.boundsData, boundsModelStorage.subscripts(i,:), currentNBufferCells, currentBufferDist, ellipsoids, currentDataType);

        % Number of cells in the original buffer zone
        nStartingBufferCells = length(boundsBuffer.indices);

        % Ensure there are some buffer cells to process
        if nStartingBufferCells > 0
            % NOTE: We don't need to calculate anything for the ellipsoid here,
            % because we only take the nearest neighbour values, and don't
            % apply any distance weighting

            newLb = boundsModelStorage.lb(i);
            newUb = boundsModelStorage.ub(i);

            % Find only those cells that are closer than any previous cells
            % and have more extreme bounds
            lCells2UpdateLb = boundsBuffer.distanceFromCell <= boundsBufferCurrMinDistLb(boundsBuffer.indices) & ...
                newLb < boundsBufferCurrLb(boundsBuffer.indices);
            lCells2UpdateUb = boundsBuffer.distanceFromCell <= boundsBufferCurrMinDistUb(boundsBuffer.indices) & ...
                newUb > boundsBufferCurrUb(boundsBuffer.indices);
            % Store the new distance and extreme bounds
            boundsBufferCurrMinDistLb(boundsBuffer.indices(lCells2UpdateLb)) = boundsBuffer.distanceFromCell(lCells2UpdateLb);
            boundsBufferCurrMinDistUb(boundsBuffer.indices(lCells2UpdateUb)) = boundsBuffer.distanceFromCell(lCells2UpdateUb);
            boundsBufferCurrLb(boundsBuffer.indices(lCells2UpdateLb)) = newLb;
            boundsBufferCurrUb(boundsBuffer.indices(lCells2UpdateUb)) = newUb;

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

% convert the bufferBit to a vector
vBoundsBufferBit = reshape(dataTypeFlags.boundsBuffer, nCellsTotal, 1);

tempLb = paintedModel3D.lb;
tempUb = paintedModel3D.ub;

% Find which cells are used in the buffers
iHasBuffer = find(vBoundsBufferBit > 0);

% Paint the weighted properties for all the buffer cells
tempLb(iHasBuffer) = boundsBufferCurrLb(iHasBuffer);
tempUb(iHasBuffer) = boundsBufferCurrUb(iHasBuffer);
clear boundsBufferCurrLb boundsBufferCurrUb

if ~isempty(paintedModel3D.ref)
    % Ensure that reference property is within or equal to bounds
    % Paint the lower bounds for all the buffer cells
    paintedModel3D.lb(:) = min(tempLb(:), paintedModel3D.ref(:));
    % Paint the upper bounds for all the buffer cells
    paintedModel3D.ub(:) = max(tempUb(:), paintedModel3D.ref(:));
else
    % Paint the lower bounds for all the buffer cells
    paintedModel3D.lb(:) = tempLb(:);
    % Paint the upper bounds for all the buffer cells
    paintedModel3D.ub(:) = tempUb(:);
end