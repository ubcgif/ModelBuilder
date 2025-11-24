function [buffer, data] = findBufferCellsEllipsoid(geologyID, completeSeismicUnits, mesh, dataBit, currCellIV, nBufferCells, bufferDist, ellipsoids, currentDataType)
% FINDBUFFERCELLS Fund buffer cells surrounding a data cell.
% 
% This function extracts the indices, coordinates, and distances to buffer cells in a sphere surrounding
% a central data-bearing cell. It also extracts the indices, coordinates and distances to
% any other data cells lying within the buffer zone. The bDoMap argument is either 0 (data cell is
% not a map) or 1 (data cell is a map); if the cell contains map
% properties, then it can only be extrapolated down and outwards, not
% upwards, as a map is taken to represent the cells below the map. This is
% to prevent basement maps impinging on outcrop maps.
% Cells are identified as being inside a buffer by solving the standard
% equation for an ellipsoid.
% NOTE: The buffer will never overprint cells that contain data
% observations. They only overprint other buffer cells or cells with no
% information. Also, if a geology model was supplied then the buffer can't
% pass from one geological unit into another.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Get coordinates of the data cell center
dataCellCoords = [mesh.centersZ(currCellIV(1)), mesh.centersX(currCellIV(2)), mesh.centersY(currCellIV(3))];

% Get current ellipsoid definition
currentEllipsoidID = ellipsoids.id(currCellIV(1), currCellIV(2), currCellIV(3));

% Need to identify if the buffer is for a map or seismic.
% If it is for a map then the buffer can't extend above the data cell.
doMap = currentDataType == 4 || currentDataType == 5;
% If it is seismic data then there are extra limits on how buffers are applied
doSeismic = currentDataType == 6;

% Extract the starting indices of the cells in the
% buffer block.
ivBufferBlockStart = currCellIV - nBufferCells;
% Bound the starting indices to guard against the boundaries of the
% mesh, or in the case of a map, the boundaries of the mesh and the
% vertical level of the data cell
if doMap
    % If painting a map, then can't paint cells above the map level
    minCellIndexV = [currCellIV(1), 1, 1];
else
    % Can't paint cells beyond the edge of the mesh.
    minCellIndexV = 1;
end
ivBufferBlockStart = max(ivBufferBlockStart,minCellIndexV);
ivBufferBlockEndI = currCellIV + nBufferCells;
% Can't paint cells beyond the edge of the mesh.
ivBufferBlockEndI = min(ivBufferBlockEndI,[mesh.numZ, mesh.numX, mesh.numY]);

ivBufferBlockZ = (ivBufferBlockStart(1):1:ivBufferBlockEndI(1))';
ivBufferBlockX = (ivBufferBlockStart(2):1:ivBufferBlockEndI(2))';
ivBufferBlockY = (ivBufferBlockStart(3):1:ivBufferBlockEndI(3))';

nZ = numel(ivBufferBlockZ);
nY = numel(ivBufferBlockY);
nX = numel(ivBufferBlockX);

% This code is a vectorised form of the following for-loop which builds
% the subscripts to access the buffer cells within the model matrix. It
% takes about 7% of the time of the for-loop.
% Z indices
% Inline repmat: reproduces column vector N times
ZI = ivBufferBlockZ((1:nZ)' * ones(1,nX * nY), :);

% X indices
% Run-length decoding: reproduces runs of length ivBufferBlockZ of each element
% of the vector ivBufferBlockX
len = nZ * ones(nX,1);
i = cumsum(len); 
j = zeros(1, i(end));
j(i(1:end-1)+1) = 1; 
j(1) = 1;
x = ivBufferBlockX(cumsum(j));
% Inline repmat: reproduces column vector N times
XI = x((1:numel(x))' * ones(1,nY), :);

% Y indices
% Run-length decoding: reproduces runs of length ivBufferBlockZ  * nX
% of each element of the vector ivBufferBlockY
len = nZ * nX * ones(nY,1);
i = cumsum(len); 
j = zeros(1, i(end));
j(i(1:end-1)+1) = 1; 
j(1) = 1;
YI = ivBufferBlockY(cumsum(j));

% Create matrix of indices
% ivBufferBlock = [ZI, XI, YI];

% All-in-one loop replaced by the above code
% count = 1;
% ivBufferBlock = zeros(nZ * nX * nY,3);
% for j = 1:nY,
%     for i = 1:nX,
%         for k = 1:nZ,
%             ZI = ivBufferBlockZ(k);
%             
%             ivBufferBlock(count,:) = [ivBufferBlockZ(k), ivBufferBlockX(i), ivBufferBlockY(j)];
%             count = count + 1;
%         end
%     end
% end

sz = size(dataBit);
% % Inline sub2ind: calculates the vector of indices into the data matrix
% % from the 3D subscripts
matrixIndices = 1 + (ZI-1) + (XI-1)*sz(1) + (YI-1)*sz(1)*sz(2);
% matrixIndices = sub2ind(sz,ivBufferBlock(:,1),ivBufferBlock(:,2),ivBufferBlock(:,3));

bufferBlockCellCoords = [mesh.centersZ(ZI), mesh.centersX(XI), mesh.centersY(YI)];

% Remove the data-bearing cell to avoid divide-by-zero distances
lDataCells = matrixIndices == sub2ind(sz, currCellIV(1), currCellIV(2), currCellIV(3));
matrixIndices(lDataCells) = [];
bufferBlockCellCoords(lDataCells,:) = [];
nBufferBlockCells = numel(matrixIndices);

l = ZI == currCellIV(1) & XI == currCellIV(2) & YI == currCellIV(3);
ZI(l) = [];
XI(l) = [];
YI(l) = [];

% Calculate vectors from each potential buffer cell to the to data cell
bufferBlockCellCoordsOffset = bufferBlockCellCoords - dataCellCoords(ones(nBufferBlockCells,1),:);

% Calculate distances from each buffer cell to the current data cell 
% Uses inline version of repmat. Equivalent to:
% d = sqrt(sum(abs(X - repmat(y, [m 1])).^2, 2));
bufferBlockDistances = sqrt(sum(bufferBlockCellCoordsOffset .* bufferBlockCellCoordsOffset, 2));


% Shortcut: find only those cells within the maximum radius (=
% ellipsoid A axis)
% maximumRadius = bufferDist .* ellipsoids.aLengthMajorAxis;
% lWithinRadius = bufferBlockDistances < maximumRadius;
% bufferBlockCellCoordsOffset = bufferBlockCellCoordsOffset(lWithinRadius,:);
% nCells2Process = nnz(lWithinRadius);

% SUPERCEEDED: 11 Feb 2008 -----------------------
% Not clear why this doesn't work. I guess the rotation matrix must be
% numerically imprecise? As a result, some cells were being included in the
% ellipsoid even though they lay at a distance greater than the radius of
% the ellipsoid at that angle. The difference was only < 5 m, but it was
% enough that ~10 cells were added per buffer. These clearly distorted the
% shape of the buffer and resulted in negative reliability weights
% {(distanceFromCell ./ radius) .^ 2}. These in turn could lead to wildly
% erratic properties in cells at the buffer edge.
% Rotate cell coordinates into ellipsoid axes
% bufferBlockCellCoordsRotated2EllipsoideFrame = (ellipsoids.rotationMatrix(:,:,currentEllipsoidID) * bufferBlockCellCoordsOffset')';

% Calculate the ellipsoid. Values less than 1 are inside the ellipsoid
% ellipsoidPositions = (bufferBlockCellCoordsRotated2EllipsoideFrame(:,1) ./ (bufferDist .* ellipsoids.bLengthInterAxis(currentEllipsoidID))) .^ 2 + ...
%                     (bufferBlockCellCoordsRotated2EllipsoideFrame(:,2) ./ (bufferDist .* ellipsoids.cLengthMinorAxis(currentEllipsoidID))) .^ 2 + ...
%                     (bufferBlockCellCoordsRotated2EllipsoideFrame(:,3) ./ (bufferDist .* ellipsoids.aLengthMajorAxis(currentEllipsoidID))) .^ 2;
                
% Find all cells in the buffer block that lie within the ellipsoid
% lInBufferZone = ellipsoidPositions < 1.0;
% ---------------------------

% Alternative method
bufferBlockCellCoordsOffsetNorm = bufferBlockCellCoordsOffset ./ bufferBlockDistances(:,ones(1,3));
% To calculate the radius of the ellipsoid in any direction, we use
% a spherical coordinate parameterisation as descibed by 
% http://mathworld.wolfram.com/Ellipsoid.html, where the phi is latitude
% (degrees from C axis), and theta is longitude (degrees from A
% axis), and radius is the distance to the ellipsoid along each buffer
% cell's vector
aAxisNorm = ellipsoids.ellipsoidAxes_in_cartesianSpace(:,3,currentEllipsoidID)' ./ sqrt(sum(ellipsoids.ellipsoidAxes_in_cartesianSpace(:,3,currentEllipsoidID) .^ 2, 1)); 
cAxisNorm = ellipsoids.ellipsoidAxes_in_cartesianSpace(:,2,currentEllipsoidID)' ./ sqrt(sum(ellipsoids.ellipsoidAxes_in_cartesianSpace(:,2,currentEllipsoidID) .^ 2, 1));
% Inline version of the following dot product command
cosPhi = sum(cAxisNorm(ones(nBufferBlockCells,1),:) .* bufferBlockCellCoordsOffsetNorm, 2);
% cosPhi = dot(cAxisNorm(ones(nBufferBlockCells,1),:), bufferBlockCellCoordsOffsetNorm, 2);
phi = acos(cosPhi);
% Find projection of vector onto C axis using the projection equation:
% projection of P on C = C * (1 / C . C) * (C . P)
% Except we can drop the (1 / C . C) term since we have already normalised
% C. We also need to watch out for vectors that are parallel to the C-axis.
% These have cosPhi = ±1, colatitudes (phi) = 0 or pi.
lNotParallel2Caxis = abs(abs(cosPhi) - 1) > 1e-12;
nNotParallel = nnz(lNotParallel2Caxis);
projPointOnPlane = bufferBlockCellCoordsOffsetNorm(lNotParallel2Caxis,:) - (cosPhi(lNotParallel2Caxis,ones(1,3)) .* cAxisNorm(ones(nNotParallel,1),:));
projPointOnPlaneLengths = sqrt(sum(projPointOnPlane .* projPointOnPlane, 2));
projPointOnPlaneNorm = projPointOnPlane ./ projPointOnPlaneLengths(:,ones(1,3));
% thetaOld = acos(dot(aAxisNorm(ones(nBufferBlockCells,1),:), bufferBlockCellCoordsOffsetNorm, 2));
cosTheta = zeros(numel(phi),1);
% Inline version of the following dot product command
cosTheta(lNotParallel2Caxis) = sum(aAxisNorm(ones(nNotParallel,1),:) .* projPointOnPlaneNorm, 2);
% cosTheta(lNotParallel2Caxis) = dot(aAxisNorm(ones(nNotParallel,1),:), projPointOnPlaneNorm, 2);
theta = acos(cosTheta);
% radiusOld = 1 ./ sqrt( ...
%     ((cos(thetaOld) .* sin(phi) ./ (bufferDist .* ellipsoids.aLengthMajorAxis(currentEllipsoidID))) .^ 2) + ...
%     ((sin(thetaOld) .* sin(phi) ./ (bufferDist .* ellipsoids.bLengthInterAxis(currentEllipsoidID))) .^ 2) + ...
%     ((cos(phi) ./ (bufferDist .* ellipsoids.cLengthMinorAxis(currentEllipsoidID))) .^ 2));
sinPhi = sin(phi);
radius = 1 ./ sqrt( ...
    ((cosTheta .* sinPhi ./ (bufferDist .* ellipsoids.aLengthMajorAxis(currentEllipsoidID))) .^ 2) + ...
    ((sin(theta) .* sinPhi ./ (bufferDist .* ellipsoids.bLengthInterAxis(currentEllipsoidID))) .^ 2) + ...
    ((cosPhi ./ (bufferDist .* ellipsoids.cLengthMinorAxis(currentEllipsoidID))) .^ 2));
% Original form, but this has now been simplified to reduce the number of
% operations in the calculation
% radius = 1 ./ sqrt( ...
%     ((((cosTheta .^ 2) .* (sin(phi) .^ 2)) ./ ((bufferDist .* ellipsoids.aLengthMajorAxis(currentEllipsoidID)) .^ 2)) + ...
%     (((sin(theta) .^ 2) .* (sin(phi) .^ 2)) ./ ((bufferDist .* ellipsoids.bLengthInterAxis(currentEllipsoidID)) .^ 2)) + ...
%     ((cosPhi .^ 2) ./ ((bufferDist .* ellipsoids.cLengthMinorAxis(currentEllipsoidID)) .^ 2))));

% Find all cells in the buffer block that lie within the ellipsoid
% This comparison is the same as bufferBlockDistances < radius, but allows
% for tolerance in the result due to numerical imprecision in the ellipsoid radius
% formula
lInBufferZone = (bufferBlockDistances - radius) < 1e-12 * ones(nBufferBlockCells,1);

% figure
% plot3(bufferBlockCellCoords(lInBufferZone,2), bufferBlockCellCoords(lInBufferZone,3), bufferBlockCellCoords(lInBufferZone,1), 'k.')
% grid on; axis vis3d equal; xlabel('x'); ylabel('y'); zlabel('z')

% Find all buffer cells that lie withinin the same geological unit. Buffer
% cells that lie in a different unit will be ignored as we don't want to
% smooth properties across geological unit boundaries.
lSameGeologyID = geologyID(matrixIndices) == geologyID(currCellIV(1), currCellIV(2), currCellIV(3));
% lSameGeologyID = geologyID(matrixIndices) == -1 | geologyID(matrixIndices) == geologyID(currCellIV(1), currCellIV(2), currCellIV(3));

% Identify all valid buffer cells (this includes only those cells that have
% not had data stored in them).
lInBufferAndSameGeol = lInBufferZone & lSameGeologyID;
bufferBlockValidI = lInBufferAndSameGeol & dataBit(matrixIndices) <= 0 & (~doSeismic | (completeSeismicUnits(matrixIndices) < 0 | completeSeismicUnits(matrixIndices) == completeSeismicUnits(currCellIV(1), currCellIV(2), currCellIV(3))));
% lValidSeismicBuffer = (completeSeismicUnits(matrixIndices) <= 0 & ~(XI == currCellIV(2) & YI == currCellIV(3))) | completeSeismicUnits(matrixIndices) == completeSeismicUnits(currCellIV(1), currCellIV(2), currCellIV(3));
% bufferBlockValidI = lInBufferAndSameGeol & dataBit(matrixIndices) <= 0 & lValidSeismicBuffer;
% bufferBlockValidI = lInBufferAndSameGeol & dataBit(matrixIndices) <= 0;

% figure
% plot3(bufferBlockCellCoords(bufferBlockValidI,2), bufferBlockCellCoords(bufferBlockValidI,3), bufferBlockCellCoords(bufferBlockValidI,1), 'k.')
% grid on; axis vis3d equal; xlabel('x'); ylabel('y'); zlabel('z')

% Store all the required infor for those buffer cells
buffer.indices = matrixIndices(bufferBlockValidI);
buffer.subscripts = [ZI(bufferBlockValidI), XI(bufferBlockValidI), YI(bufferBlockValidI)];
buffer.coords = bufferBlockCellCoords(bufferBlockValidI,:);
buffer.distanceFromCell = bufferBlockDistances(bufferBlockValidI);
buffer.radius = radius(bufferBlockValidI);
buffer.colatitude = phi(bufferBlockValidI);
buffer.longitude = theta(bufferBlockValidI);

% Find any other data cells that lie within the buffer (excluding the
% central data cell)
lOtherDataCells = lInBufferAndSameGeol & dataBit(matrixIndices) > 0 & bufferBlockDistances > 0;
% If there are any, store there locations and distances also.
if nnz(lOtherDataCells) == 0
    data = [];
else
    data.subscripts = [ZI(lOtherDataCells) XI(lOtherDataCells) YI(lOtherDataCells)];
    data.coords = bufferBlockCellCoords(lOtherDataCells,:);
    data.distances = bufferBlockDistances(lOtherDataCells);
    data.radius = radius(lOtherDataCells);
    data.colatitude = phi(lOtherDataCells);
    data.longitude = theta(lOtherDataCells);
end
