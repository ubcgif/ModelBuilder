function [newSmallnessWeights, newSmoothnessWeights] = inverseDistanceAndDepthWeights(oldSmallnessWeights, oldSmoothnessWeights, dataTypeFlags, bufferTypeFlags, mesh, depthWeight)

% Find cells with constraints
lHasData = dataTypeFlags > 0; 
if isempty(bufferTypeFlags)
    lHasBuffer = false(size(lHasData));
else
    lHasBuffer = bufferTypeFlags > 0; 
end

% Find cells that are below ground that lack constraints
if depthWeight.options.method == 2 || depthWeight.options.method == 3
    % Find cells that are below ground that lack constraints
    lBelowGround = reshape(depthWeight.depth.depthWtz > 2e-20, [mesh.numZ, mesh.numX, mesh.numY]);
else
    % Find cells that are below ground that lack constraints
    lBelowGround = reshape(depthWeight.distance.distWtz > 2e-20, [mesh.numZ, mesh.numX, mesh.numY]);
end
lBelowGroundWithData = lBelowGround & lHasData;
lBelowGroundNoData = lBelowGround & ~lHasData;
lBelowGroundWithBuffer = lBelowGround & lHasBuffer;
lBelowGroundNoBuffer = lBelowGround & ~lHasBuffer;

scalingWeights3D = ones(mesh.numZ, mesh.numX, mesh.numY);
switch depthWeight.options.method
    case 1
        % Distance weights only
        oldDistWeights3D = reshape(depthWeight.distance.distWtz, [mesh.numZ, mesh.numX, mesh.numY]);
        scalingWeights3D(lBelowGround) = oldDistWeights3D(lBelowGround) .^ (-2);
        % No need to normalise as the new version of GZSEN/MAGSEN outputs
        % normalised values
%         scalingWeights3D(lBelowGround) = (oldDistWeights3D(lBelowGround) ./ max(depthWeight.distance.distWtz)) .^ (-2);
    case 2
        % Depth weights only
        oldDepthWeights3D = reshape(depthWeight.depth.depthWtz, [mesh.numZ, mesh.numX, mesh.numY]);
        scalingWeights3D(lBelowGround) = oldDepthWeights3D(lBelowGround) .^ (-2);
        % No need to normalise as the new version of GZSEN/MAGSEN outputs
        % normalised values
%         scalingWeights3D(lBelowGround) = (oldDepthWeights3D(lBelowGround) ./ max(depthWeight.depth.depthWtz)) .^ (-2);
    otherwise
        % Hybrid weights: Distance for smallness, depth for smoothness
        oldDepthWeights3D = reshape(depthWeight.depth.depthWtz, [mesh.numZ, mesh.numX, mesh.numY]);
        newDistWeights3D = reshape(depthWeight.distance.distWtz, [mesh.numZ, mesh.numX, mesh.numY]);
        scalingWeights3D(lBelowGround) = oldDepthWeights3D(lBelowGround) .^ (-2);
        newDistWeights3D(lBelowGround) = newDistWeights3D(lBelowGround) .^ (+2);
        % No need to normalise as the new version of GZSEN/MAGSEN outputs
        % normalised values
%         scalingWeights3D(lBelowGround) = (oldDepthWeights3D(lBelowGround) ./ max(depthWeight.depth.depthWtz)) .^ (-2);
%         newDistWeights3D(lBelowGround) = (newDistWeights3D(lBelowGround) ./ max(depthWeight.distance.distWtz)) .^ (+2);
end    

newSmallnessWeights = oldSmallnessWeights;

%NOTE: As of Sept 2011 and the new GUI we no longer allow just smoothness weights (old whichWeights = 2) to be scaled.
% whichWeights is now either 1 (smallness only) or 2 (smallness and
% smoothness). Smallness is now always done.
% if depthWeight.options.whichWeights == 1 || depthWeight.options.whichWeights == 3

% =========================================================================
% SMALLNESS WEIGHTS
% --------------------------
if depthWeight.options.method == 3
    % Convert smallness weights from depth-weights to distance-weights
    % where no constraints are present
    if depthWeight.options.inBuffers == 3
        % No scaling in buffers so do conversion in buffer cells too (if present).
        newSmallnessWeights(lBelowGroundNoData) = oldSmallnessWeights(lBelowGroundNoData) .* scalingWeights3D(lBelowGroundNoData) .* newDistWeights3D(lBelowGroundNoData);
    else
        % Scaling is being aplied in buffers, so only apply conversion
        % where there is no data and no buffers
        l = lBelowGroundNoData & lBelowGroundNoBuffer;
        newSmallnessWeights(l) = oldSmallnessWeights(l) .* scalingWeights3D(l) .* newDistWeights3D(l);
    end            
end

% Remove depth-weighting from cells with constraints
newSmallnessWeights(lBelowGroundWithData) = oldSmallnessWeights(lBelowGroundWithData) .* scalingWeights3D(lBelowGroundWithData);
if depthWeight.options.inBuffers == 1
    % Remove depth-weighting in buffers too
    newSmallnessWeights(lBelowGroundWithBuffer) = oldSmallnessWeights(lBelowGroundWithBuffer) .* scalingWeights3D(lBelowGroundWithBuffer);
elseif depthWeight.options.inBuffers == 2
    % Remove half of the depth-weighting in buffers too
    newSmallnessWeights(lBelowGroundWithBuffer) = oldSmallnessWeights(lBelowGroundWithBuffer) .* sqrt(scalingWeights3D(lBelowGroundWithBuffer));
end

% =========================================================================
% SMOOTHNESS WEIGHTS
% --------------------------
newSmoothnessWeights = oldSmoothnessWeights;
% if depthWeight.options.whichWeights == 2 || depthWeight.options.whichWeights == 3
if depthWeight.options.whichWeights == 2
    % Wx weights
    wtz3D_xFaces = (scalingWeights3D(:,1:(end-1),:) + scalingWeights3D(:,2:end,:)) ./ 2;
    L = oldSmoothnessWeights.wx > 1.0 & (lHasData(:,1:(end-1),:) > 0 | lHasData(:,2:end,:) > 0);
%     L = lHasData(:,1:(end-1),:) > 0 & lHasData(:,2:end,:) > 0;
    newSmoothnessWeights.wx(L) = oldSmoothnessWeights.wx(L) .* wtz3D_xFaces(L);

    % Wy weights
    wtz3D_yFaces = (scalingWeights3D(:,:,1:(end-1)) + scalingWeights3D(:,:,2:end)) ./ 2;
    L = oldSmoothnessWeights.wy > 1.0 & (lHasData(:,:,1:(end-1)) > 0 | lHasData(:,:,2:end) > 0);
%     L = lHasData(:,:,1:(end-1)) > 0 & lHasData(:,:,2:end) > 0;
    newSmoothnessWeights.wy(L) = oldSmoothnessWeights.wy(L) .* wtz3D_yFaces(L);

    % Wz weights
    wtz3D_zFaces = (scalingWeights3D(1:(end-1),:,:) + scalingWeights3D(2:end,:,:)) ./ 2;
    L = oldSmoothnessWeights.wz > 1.0 & (lHasData(1:(end-1),:,:) > 0 | lHasData(2:end,:,:) > 0);
%     L = xor(lHasData(1:(end-1),:,:) > 0, lHasData(2:end,:,:) > 0);
%     newWeights.wz(L) = (oldWeights.wz(L) + (oldWeights.wz(L) .* wDistWeightFaces3D(L))) / 2;
%     L = lHasData(1:(end-1),:,:) > 0 & lHasData(2:end,:,:) > 0;
    newSmoothnessWeights.wz(L) = oldSmoothnessWeights.wz(L) .* wtz3D_zFaces(L);
end