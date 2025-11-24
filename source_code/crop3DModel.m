function [model, alphas] = crop3DModel(model, alphas, mesh, doProperty, crop)
% CROP3DMODEL Crops a 3D model according to the selected cropping method.
%
% Takes as input a 3D model, and replaces cell values in outer regions with
% the appropriate default values. Only maintains non-default values in the
% core volume.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

if ~crop.flags.none
    if crop.flags.withData
        disp('Cropping domains to mesh...');
        % Find invalid cells in each dimension
        iToCropX = mesh.centersX < crop.minX | mesh.centersX > crop.maxX;
        iToCropY = mesh.centersY < crop.minY | mesh.centersY > crop.maxY;
        iToCropZ = mesh.centersZ > crop.maxZ | mesh.centersZ < crop.minZ;
        % Reset all invalid cells in each direction
        if doProperty.modelTypes.ref
            model.ref(iToCropZ,:,:) = doProperty.default.ref;
            model.ref(:,iToCropX,:) = doProperty.default.ref;
            model.ref(:,:,iToCropY) = doProperty.default.ref;
            model.ws(iToCropZ,:,:) = doProperty.default.ws;
            model.ws(:,iToCropX,:) = doProperty.default.ws;
            model.ws(:,:,iToCropY) = doProperty.default.ws;
        end
        if doProperty.modelTypes.weights && ~isempty(alphas)
            alphas.x(iToCropZ,:,:) = 1;
            alphas.y(iToCropZ,:,:) = 1;
            alphas.z(iToCropZ,:,:) = 1;
            alphas.x(:,iToCropX,:) = 1;
            alphas.y(:,iToCropX,:) = 1;
            alphas.z(:,iToCropX,:) = 1;
            alphas.x(:,:,iToCropY) = 1;
            alphas.y(:,:,iToCropY) = 1;
            alphas.z(:,:,iToCropY) = 1;
        end
        if doProperty.modelTypes.bounds
            model.lb(iToCropZ,:,:) = doProperty.default.lb;
            model.lb(:,iToCropX,:) = doProperty.default.lb;
            model.lb(:,:,iToCropY) = doProperty.default.lb;
            model.ub(iToCropZ,:,:) = doProperty.default.ub;
            model.ub(:,iToCropX,:) = doProperty.default.ub;
            model.ub(:,:,iToCropY) = doProperty.default.ub;
        end
        model.geologyID(iToCropZ,:,:) = -1;
        model.geologyID(:,iToCropX,:) = -1;
        model.geologyID(:,:,iToCropY) = -1;
    else
        % To bowl region
        disp('Cropping domains to bowl region...');
        
        % Find all layers outside the bowl...
        iToCropZ = mesh.centersZ < crop.minZ | mesh.centersZ > crop.maxZ;
        % and Reset their properties
        if doProperty.modelTypes.ref
            model.ref(iToCropZ,:,:) = doProperty.default.ref;
            model.ws(iToCropZ,:,:) = doProperty.default.ws;
        end
        if doProperty.modelTypes.bounds
            model.lb(iToCropZ,:,:) = doProperty.default.lb;
            model.ub(iToCropZ,:,:) = doProperty.default.ub;
        end
        geologyModel3D.geologyID(iToCropZ,:,:) = -1;

        % Find all valid layers
        iValidZ = setdiff(1:mesh.numZ, iToCropZ);
        % Loop through each valid layer...
        for i = 1:length(iValidZ),
            % ...Find all X and Y indices outside the bowl on this layer
            iToCropX = mesh.centersX < crop.minX(iValidZ(i)) | mesh.centersX > crop.maxX(iValidZ(i));
            iToCropY = mesh.centersY < crop.minY(iValidZ(i)) | mesh.centersY > crop.maxY(iValidZ(i));
            % ...Reset their properties
            if doProperty.modelTypes.ref
                model.ref(iValidZ(i),iToCropX,:) = doProperty.default.ref;
                model.ref(iValidZ(i),:,iToCropY) = doProperty.default.ref;
                model.ws(iValidZ(i),iToCropX,:) = doProperty.default.ws;
                model.ws(iValidZ(i),:,iToCropY) = doProperty.default.ws;
            end
            if doProperty.modelTypes.weights && ~isempty(alphas)
                alphas.x(iValidZ(i),iToCropX,:) = 1;
                alphas.y(iValidZ(i),iToCropX,:) = 1;
                alphas.z(iValidZ(i),iToCropX,:) = 1;
                alphas.x(iValidZ(i),:,iToCropY) = 1;
                alphas.y(iValidZ(i),:,iToCropY) = 1;
                alphas.z(iValidZ(i),:,iToCropY) = 1;
            end
            if doProperty.modelTypes.bounds
                model.lb(iValidZ(i),iToCropX,:) = doProperty.default.lb;
                model.lb(iValidZ(i),:,iToCropY) = doProperty.default.lb;
                model.ub(iValidZ(i),iToCropX,:) = doProperty.default.ub;
                model.ub(iValidZ(i),:,iToCropY) = doProperty.default.ub;
            end
            geologyModel3D.geologyID(iValidZ(i),iToCropX,:) = -1;
            geologyModel3D.geologyID(iValidZ(i),:,iToCropY) = -1;
        end
    end
end
