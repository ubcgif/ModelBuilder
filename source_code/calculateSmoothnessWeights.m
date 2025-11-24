function [weights] = calculateSmoothnessWeights(refModel, mesh, dataTypeFlags, bufferTypeFlags, geologyID, smoothness)
% CALCULATESMOOTHNESSWEIGHTS Calculate directional weights based on the reference model.
% 
% Includes three options:
%    * Property gradient-based smoothness weights to reproduce "roughness"
%        in the model
%    * Geological boundary constraints which allow sharp changes in
%        properties across geological boundaries
%    * Smooth extrapolation of properties beyond the edge of constraints 
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% GRADIENT_MAGNITUDE_THRESHOLD = 1e-3;
GRADIENT_MAGNITUDE_THRESHOLD = 1e-12;

% Create vectors of distances between cell centers. This is composed of
% half the width of one cell + half the width of the adjacent cell. ALso
% transform the vectors into the appropriate orientation
dzV = (mesh.widthsZ(1:(end-1)) ./ 2) + (mesh.widthsZ(2:end) ./ 2);
dxV = ((mesh.widthsX(1:(end-1)) ./ 2) + (mesh.widthsX(2:end) ./ 2))';
dyV = permute(((mesh.widthsY(1:(end-1)) ./ 2) + (mesh.widthsY(2:end) ./ 2)), [3,2,1]);

% Reproduce the cell-center distance vectors into amatrix representation.
% Equivalent of repmat commands
dzM = dzV(:,ones(1,mesh.numX),ones(1,mesh.numY));
dxM = dxV(ones(1,mesh.numZ),:,ones(1,mesh.numY));
dyM = dyV(ones(1,mesh.numZ),ones(1,mesh.numX),:);
% Clear the vectors which are no longer required
clear dzV dxV dyV

% Weights < 1 indicate breaks, and should only be applied if there the
% reference model has data-based constraints in all relevant cells. Otherwise a
% gradient will be enforced at the edges of constraints. The dataTypeFlags
% are set to '-1' if no data was available. All cells in the model than
% do not have data are replaced with NaNs. These will be ignored in all
% gradient calculations, so only those faces which have gradients fully
% defined by data-bearing cells will be assigned non-default smoothness
% weights.
if ~smoothness.includePrior
    lHasNoData = dataTypeFlags < 0.0 | geologyID == 0;
    refModel(lHasNoData) = NaN;
end

% Calculate differences in each direction across each face. These matrices
% have the same size as the require Wx, Wy, Wz matrices.
diffZ = abs(diff(refModel,1,1));
diffX = abs(diff(refModel,1,2));
diffY = abs(diff(refModel,1,3));

% Pre-allocate memory for storing the property and distance differences
sumDiffZ = zeros(mesh.numZ, mesh.numX, mesh.numY);
sumDiffX = zeros(mesh.numZ, mesh.numX, mesh.numY);
sumDiffY = zeros(mesh.numZ, mesh.numX, mesh.numY);
sumDZ = zeros(mesh.numZ, mesh.numX, mesh.numY);
sumDX = zeros(mesh.numZ, mesh.numX, mesh.numY);
sumDY = zeros(mesh.numZ, mesh.numX, mesh.numY);

% Calculate the long difference in properties across each cell. This
% consists of the sum of the absolute difference across opposite faces
sumDiffZ(1:(end-1),:,:) = diffZ;
sumDiffZ(2:end,:,:) = sumDiffZ(2:end,:,:) + diffZ;
sumDiffX(:,1:(end-1),:) = diffX;
sumDiffX(:,2:end,:) = sumDiffX(:,2:end,:) + diffX;
sumDiffY(:,:,1:(end-1)) = diffY;
sumDiffY(:,:,2:end) = sumDiffY(:,:,2:end) + diffY;

% Calculate the distances between adjacent cells. This is the distance to
% one cell centre plus the distance to the next
sumDZ(1:(end-1),:,:) = dzM;
sumDZ(2:end,:,:) = sumDZ(2:end,:,:) + dzM;
sumDX(:,1:(end-1),:) = dxM;
sumDX(:,2:end,:) = sumDX(:,2:end,:) + dxM;
sumDY(:,:,1:(end-1)) = dyM;
sumDY(:,:,2:end) = sumDY(:,:,2:end) + dyM;

% Calculate the 3D gradient at each cell. This is actually the gradient at the
% cell, not the cell faces. This could be extrapolated using the buffer
% orientation for each cell
cellGradientZ = sumDiffZ ./ sumDZ;
cellGradientX = sumDiffX ./ sumDX;
cellGradientY = sumDiffY ./ sumDY;

% Save cell gradient components file
% fid = fopen('gradientZ.w','wt');
% fprintf(fid,'%g\n', cellGradientZ(:));
% fclose(fid);
% fid = fopen('gradientX.w','wt');
% fprintf(fid,'%g\n', cellGradientX(:));
% fclose(fid);
% fid = fopen('gradientY.w','wt');
% fprintf(fid,'%g\n', cellGradientY(:));
% fclose(fid);

% if smoothness.doBuffers
%     [bufferedCellGradientZ, bufferedCellGradientX, bufferedCellGradientY] = bufferCellGradients(cellGradientZ, cellGradientX, cellGradientY, mesh, dataTypeFlags);
% end

% Now that we have the 3D gradient in each cell, we can calculate the 3D gradient
% at each face. We add the two gradient vectors for the cells on either side
% of a face and normalise the result. However, we mainly care about the
% actual difference across the face. So instead of using the long
% difference across the cell face, we use the exact difference. In
% otherwords we use the exact gradient across the face and an average
% approximate gradient in the two orthogonal directions. Also note that we
% only want to normalise the vector if it has non-zero length. Currently we
% do this using a logical comparison, but it could be done just as easily
% by adding some small epsilon to the vector and its magnitude.

% Calculate the gradient at each face in the z direction
zFaceGradientZ = diffZ ./ dzM;
zFaceGradientX = 0.5 * (cellGradientX(1:(end-1),:,:) + cellGradientX(2:end,:,:));
zFaceGradientY = 0.5 * (cellGradientY(1:(end-1),:,:) + cellGradientY(2:end,:,:));
zFaceGradientMagnitude = sqrt((zFaceGradientZ .* zFaceGradientZ) + (zFaceGradientX .* zFaceGradientX) + (zFaceGradientY .* zFaceGradientY));
% Find valid smoothness weights: eliminates faces with small gradients or
% without fully defined gradients.
% m = mean(zFaceGradientMagnitude(zFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD));
% lApplyWeightsZ = zFaceGradientMagnitude >= m;
% Also watch for the rare case that all gradients are below the threshold.
nonZeroGrad = zFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD;
if nnz(nonZeroGrad) > 0
    m = mean(zFaceGradientMagnitude(nonZeroGrad));
else
    m = 1e20;
end
lApplyWeightsZ = zFaceGradientMagnitude >= m;

% Calculate the gradient at each face in the x direction
xFaceGradientZ = 0.5 * (cellGradientZ(:,1:(end-1),:) + cellGradientZ(:,2:end,:));
xFaceGradientX = diffX ./ dxM;
xFaceGradientY = 0.5 * (cellGradientY(:,1:(end-1),:) + cellGradientY(:,2:end,:));
xFaceGradientMagnitude = sqrt((xFaceGradientZ .* xFaceGradientZ) + (xFaceGradientX .* xFaceGradientX) + (xFaceGradientY .* xFaceGradientY));
% Find valid smoothness weights: eliminates faces with small gradients or
% without fully defined gradients
% m = mean(xFaceGradientMagnitude(xFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD));
% lApplyWeightsX = xFaceGradientMagnitude >= m;
% Also watch for the rare case that all gradients are below the threshold.
nonZeroGrad = xFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD;
if nnz(nonZeroGrad) > 0
    m = mean(xFaceGradientMagnitude(nonZeroGrad));
else
    m = 1e20;
end
lApplyWeightsX = xFaceGradientMagnitude >= m;
            
% Calculate the gradient at each face in the y direction
yFaceGradientZ = 0.5 * (cellGradientZ(:,:,1:(end-1)) + cellGradientZ(:,:,2:end));
yFaceGradientX = 0.5 * (cellGradientX(:,:,1:(end-1)) + cellGradientX(:,:,2:end));
yFaceGradientY = diffY ./ dyM;
yFaceGradientMagnitude = sqrt((yFaceGradientZ .* yFaceGradientZ) + (yFaceGradientX .* yFaceGradientX) + (yFaceGradientY .* yFaceGradientY));
% Find valid smoothness weights: eliminates faces with small gradients or
% without fully defined gradients
% m = mean(yFaceGradientMagnitude(yFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD));
% lApplyWeightsY = yFaceGradientMagnitude >= m;
nonZeroGrad = yFaceGradientMagnitude > GRADIENT_MAGNITUDE_THRESHOLD;
if nnz(nonZeroGrad) > 0
    m = mean(yFaceGradientMagnitude(nonZeroGrad));
else
    m = 1e20;
end
lApplyWeightsY = yFaceGradientMagnitude >= m;

% Pre-allocate storage for the normalised gradients. We only calculate the
% unit vector component in the face direction, and ignore the other two
% components. Also, we use an initial component length of sqrt(1/3) which
% is what would be obtained for any gradient oriented at 45 to the mesh.
% This is our definition of default smoothness on the orthogonal mesh.
zFaceGradientZNorm = sqrt(1/3) * ones(size(diffZ));
xFaceGradientXNorm = sqrt(1/3) * ones(size(diffX));
yFaceGradientYNorm = sqrt(1/3) * ones(size(diffY));

% Assign the calculated smoothness weights where valid
zFaceGradientZNorm(lApplyWeightsZ) = zFaceGradientZ(lApplyWeightsZ) ./ zFaceGradientMagnitude(lApplyWeightsZ);
xFaceGradientXNorm(lApplyWeightsX) = xFaceGradientX(lApplyWeightsX) ./ xFaceGradientMagnitude(lApplyWeightsX);
yFaceGradientYNorm(lApplyWeightsY) = yFaceGradientY(lApplyWeightsY) ./ yFaceGradientMagnitude(lApplyWeightsY);

% gamma is the ± order of magnitude spread for the smoothness weights. The
% smoothness weights will range from 10^(-gamma) to 10^(+gamma)
gamma = smoothness.magnitude;
% Calculate the polynomial (ax^2 + bx + c = y) mapping function to map the component lengths
% [0, sqrt(1/3), 1] to the log10 smoothness weights [-gamma, 0, +gamma)
% by solving a system of 3 equations.
alpha = [1, 1, 1; 1/3, sqrt(1/3), 1; 0, 0, 1] \ [-gamma; 0; gamma];
% Map the component lengths to smoothness weights
weights.wz = 10 .^ ((alpha(1) .* (zFaceGradientZNorm .* zFaceGradientZNorm)) + (alpha(2) .* zFaceGradientZNorm) + alpha(3));
weights.wx = 10 .^ ((alpha(1) .* (xFaceGradientXNorm .* xFaceGradientXNorm)) + (alpha(2) .* xFaceGradientXNorm) + alpha(3));
weights.wy = 10 .^ ((alpha(1) .* (yFaceGradientYNorm .* yFaceGradientYNorm)) + (alpha(2) .* yFaceGradientYNorm) + alpha(3));

% % Apply depth weighting to all smoothness weights for all faces that do not
% % separate two data-bearing cells
% lApplyDepthWeightingZ = dataTypeFlags(1:(end-1),:,:) <= 0 | dataTypeFlags(2:end,:,:) <= 0;
% lApplyDepthWeightingX = dataTypeFlags(:,1:(end-1),:) <= 0 | dataTypeFlags(:,2:end,:) <= 0;
% lApplyDepthWeightingY = dataTypeFlags(:,:,1:(end-1)) <= 0 | dataTypeFlags(:,:,2:end) <= 0;
% centerDepths = abs(abs(mesh.centersZ) - abs(mesh.edgesZ(1)));
% edgeDepths = abs(abs(mesh.edgesZ(2:(end-1))) - abs(mesh.edgesZ(1)));
% wsV = (4.67 + centerDepths) .^ (-3/2);
% maxWs = wsV(1);
% wzV = (4.67 + edgeDepths) .^ (-3/2);
% wx = repmat(wsV / maxWs,[1,mesh.numX - 1, mesh.numY]);
% wy = repmat(wsV / maxWs,[1,mesh.numX, mesh.numY - 1]);
% wz = repmat(wzV / maxWs,[1,mesh.numX, mesh.numY]);
% weights.wz(lApplyDepthWeightingZ) = wz(lApplyDepthWeightingZ);
% weights.wx(lApplyDepthWeightingX) = wx(lApplyDepthWeightingX);
% weights.wy(lApplyDepthWeightingY) = wy(lApplyDepthWeightingY);
% clear wx wy wz

% Geology boundaries -------------------------
% We may need to paint breaks
% along the edges of geological units even if they have no data. We check
% if the geologyID changes over the face. If a geology model was not
% included these will be false everywhere. 
SHARP_BOUNDARY_ON_EDGES_OF_GEOMODEL = true;
if SHARP_BOUNDARY_ON_EDGES_OF_GEOMODEL
    lGeologyContactZ = geologyID(1:(end-1),:,:) ~= geologyID(2:end,:,:);
    lGeologyContactX = geologyID(:,1:(end-1),:) ~= geologyID(:,2:end,:);
    lGeologyContactY = geologyID(:,:,1:(end-1)) ~= geologyID(:,:,2:end);
else
    % Old code - but doesn't apply if the geology model is not assigned in
    % everycell. Unset cells are given a value of -1 so are invisible
    lGeologyContactZ = geologyID(1:(end-1),:,:) ~= geologyID(2:end,:,:) & geologyID(1:(end-1),:,:) > 0 & geologyID(2:end,:,:) > 0;
    lGeologyContactX = geologyID(:,1:(end-1),:) ~= geologyID(:,2:end,:) & geologyID(:,1:(end-1),:) > 0 & geologyID(:,2:end,:) > 0;
    lGeologyContactY = geologyID(:,:,1:(end-1)) ~= geologyID(:,:,2:end) & geologyID(:,:,1:(end-1)) > 0 & geologyID(:,:,2:end) > 0;
end
% Do the same for outcrop maps, if "outcrop" actually represents a cover map of probably 1 cell thickness.
% OM = dataTypeFlags == 4;
% lOutcropContactZ = xor(OM(1:(end-1),:,:), OM(2:end,:,:));
% lOutcropContactX = xor(OM(:,1:(end-1),:), OM(:,2:end,:));
% lOutcropContactY = xor(OM(:,:,1:(end-1)), OM(:,:,2:end));

% Apply maximum smoothness weight to geological contacts. The stored
% smoothness weight will be the minimum of what is already stored, and the
% maximum smoothness weight defined by the user
weights.wz(lGeologyContactZ) = min(weights.wz(lGeologyContactZ), smoothness.geolContactW);
weights.wx(lGeologyContactX) = min(weights.wx(lGeologyContactX), smoothness.geolContactW);
weights.wy(lGeologyContactY) = min(weights.wy(lGeologyContactY), smoothness.geolContactW);

% Cover boundary -------------------------
% We may need to paint breaks
% across the cover/weathering boundary (geolID = 0). The cover/weathering domain
% boundary will be located between cells in which one cell has a geologyID
% = 0 and one doesn't. 
lGeologyContactZ = xor(geologyID(1:(end-1),:,:) == 0, geologyID(2:end,:,:) == 0);
lGeologyContactX = xor(geologyID(:,1:(end-1),:) == 0, geologyID(:,2:end,:) == 0);
lGeologyContactY = xor(geologyID(:,:,1:(end-1)) == 0, geologyID(:,:,2:end) == 0);

% Apply maximum smoothness weight to geological contacts. The stored
% smoothness weight will be the minimum of what is already stored, and the
% maximum smoothness weight defined by the user
weights.wz(lGeologyContactZ) = min(weights.wz(lGeologyContactZ), smoothness.coverContactW);
weights.wx(lGeologyContactX) = min(weights.wx(lGeologyContactX), smoothness.coverContactW);
weights.wy(lGeologyContactY) = min(weights.wy(lGeologyContactY), smoothness.coverContactW);

% Assign smoothness weight at edge of constraints, but not if the edge of
% the constraints is also a geological boundary. Also make sure that
% smoothness is only applied downward from maps.

% HACK 20180202: To allow smoothness to go up and down in maps set the
% following to be greater than 5 (Outcrop map is 4, Basement map is 5)
MAP_LIMIT = 4; % Map smoothness only goes down.
% MAP_LIMIT = 10; % Map smoothness goes up and down. .
MAP_LIMIT_BUFFERS = 4; % Map smoothness only goes down.
% MAP_LIMIT_BUFFERS = 10; % Map smoothness goes up and down. .
BUFFER_SMOOTHNESS_OVERWRITES_DATA_SMOOTHNESS = false; % This is usually false.

if ~smoothness.includePrior
    lEdgeOfConstraintsZ = ((dataTypeFlags(1:(end-1),:,:) > 0 & dataTypeFlags(2:end,:,:) <= 0) | (dataTypeFlags(1:(end-1),:,:) <= 0 & dataTypeFlags(2:end,:,:) > 0 & dataTypeFlags(2:end,:,:) < MAP_LIMIT)) & ~lGeologyContactZ;
    lEdgeOfConstraintsX = ((dataTypeFlags(:,1:(end-1),:) > 0 & dataTypeFlags(:,2:end,:) <= 0) | (dataTypeFlags(:,1:(end-1),:) <= 0 & dataTypeFlags(:,2:end,:) > 0)) & ~lGeologyContactX;
    lEdgeOfConstraintsY = ((dataTypeFlags(:,:,1:(end-1)) > 0 & dataTypeFlags(:,:,2:end) <= 0) | (dataTypeFlags(:,:,1:(end-1)) <= 0 & dataTypeFlags(:,:,2:end) > 0)) & ~lGeologyContactY;
    weights.wz(lEdgeOfConstraintsZ) = smoothness.weightAtEdges;
    weights.wx(lEdgeOfConstraintsX) = smoothness.weightAtEdges;
    weights.wy(lEdgeOfConstraintsY) = smoothness.weightAtEdges;

    if ~isempty(bufferTypeFlags)
        if BUFFER_SMOOTHNESS_OVERWRITES_DATA_SMOOTHNESS
            lEdgeOfConstraintsZ = false(size(lEdgeOfConstraintsZ));
            lEdgeOfConstraintsX = false(size(lEdgeOfConstraintsX));
            lEdgeOfConstraintsY = false(size(lEdgeOfConstraintsY));
        end            
        lEdgeOfConstraintsZ = ~lEdgeOfConstraintsZ & ((bufferTypeFlags(1:(end-1),:,:) > 0 & bufferTypeFlags(2:end,:,:) <= 0) | (bufferTypeFlags(1:(end-1),:,:) <= 0 & bufferTypeFlags(2:end,:,:) > 0 & bufferTypeFlags(2:end,:,:) < MAP_LIMIT_BUFFERS)) & ~lGeologyContactZ;
        lEdgeOfConstraintsX = ~lEdgeOfConstraintsX & ((bufferTypeFlags(:,1:(end-1),:) > 0 & bufferTypeFlags(:,2:end,:) <= 0) | (bufferTypeFlags(:,1:(end-1),:) <= 0 & bufferTypeFlags(:,2:end,:) > 0)) & ~lGeologyContactX;
        lEdgeOfConstraintsY = ~lEdgeOfConstraintsY & ((bufferTypeFlags(:,:,1:(end-1)) > 0 & bufferTypeFlags(:,:,2:end) <= 0) | (bufferTypeFlags(:,:,1:(end-1)) <= 0 & bufferTypeFlags(:,:,2:end) > 0)) & ~lGeologyContactY;
        weights.wz(lEdgeOfConstraintsZ) = smoothness.weightAtBufferEdges;
        weights.wx(lEdgeOfConstraintsX) = smoothness.weightAtBufferEdges;
        weights.wy(lEdgeOfConstraintsY) = smoothness.weightAtBufferEdges;
    end
end

% Save weights file
% ws = ones(mesh.numX * mesh.numY * mesh.numZ, 1);
% fid = fopen('logarithmic_smoothness_weights.w','wt');
% fprintf(fid,'%g\n', [ws; log10([weights.wx(:); weights.wy(:); weights.wz(:)])]);
% fclose(fid);

% fid = fopen('weights_logical.w','wt');
% fprintf(fid,'%g\n', [ws; lApplyWeightsX(:); lApplyWeightsY(:); lApplyWeightsZ(:)]);
% fclose(fid)