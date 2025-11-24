function [paintedModel3D, weights, dataTypeFlags] = paintModel(paintedModel3D, mesh, doPaint, doProperty, wsValues, topo, crop, basementMap, outcropMap, drillingData, sampleData, seismic, bufferDistances, bufferMethod, ellipsoids, smoothness)
% PAINTMODEL Main routine for populating physical property models.
% 
% Crops the data to the appropriate volume, paints all data into cells,
% and calls buffer routines if required.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global LINE 

% This is the minimum size, in m3, of a block within a cell that should have
% a property sample in it to warrant calculating bounds. So a 100000 m3
% cell should have >= 100000 / doProperty.sampling.blockSize = 100 samples in it before
% bounds will be created.
% doProperty.sampling.blockSize = [10 10 10]; % 1 sample per 10 x 10 x 10 m
% doProperty.sampling.blockSize = [2 2 2]; % 1 sample per 2 x 2 x 2 m
% doProperty.sampling.blockThresh = 0.75;

% load allMeasurements.mat

% NEAR_ZERO_VALUE = 1E-7;

% Threshold identifying extreme property variance. Equates to a standard
% deviation of log10 values greater than 0.5 decade.
% VARIANCE_THRESHOLD = (0.5 * log(10)) ^ 2;

% =========================================================================
% CALCULATE CROPPING RANGES & CROP DATA
% --------------------------
% Find all layers within the valid region
% Extract only those drilling and surface sample data within the minimum
% required area. This is purely to save memory and to try to speed the
% process by removing extraneous data. This is not necassary for maps
% because the map data is calculated only on the supplied mesh. If no data
% need to be kept then turn off the paint routine for that data.
[sampleDataCrop, drillingMeasurementsCrop, drillingLogsCrop, validCells, doPaint] = paintModelUtil_cropData(mesh, doPaint, doProperty, crop, drillingData, sampleData);
clear sampleData drillingData

cellsPerLayer = mesh.numX * mesh.numY;
nCells = cellsPerLayer * validCells.nZ;
nCellsTotal = mesh.numX * mesh.numY * mesh.numZ;
% Identify is the propability density function is likely to be normal. This
% only applies for densities. ALl other properties are lognormal.
isNormalPDF = strcmpi(doProperty.definition.nameAbbrev, 'den');

% =========================================================================
% ASSIGN STORAGE
% -------------------------
if doProperty.modelTypes.ref
    % The dataTypeFlags store which data type was stored as data or buffers in each cell
    dataTypeFlags.refData = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);
    dataTypeFlags.refBuffer = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);
    lGeologyUnits = paintedModel3D.geologyID >= 0;
    dataTypeFlags.refData(lGeologyUnits) = 0;

    % If domains or a geological model have not been defined, then paintedModel3D is empty and uniform
    % models need to be created
    if isempty(paintedModel3D.ref)
        paintedModel3D.ref = doProperty.default.ref .* ones(mesh.numZ,mesh.numX,mesh.numY);
    end
    if isempty(paintedModel3D.ws)
        paintedModel3D.ws = doProperty.default.ws .* ones(mesh.numZ,mesh.numX,mesh.numY);
    end

    refModelStorage.subscripts = zeros(nCells,3);
    refModelStorage.count = 1;
    refModelStorage.ref = zeros(nCells,1);
    refModelStorage.ws = zeros(nCells,1);
end

if doProperty.modelTypes.bounds
    % The dataTypeFlags store which data type was stored as data or buffers in each cell
    dataTypeFlags.boundsData = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);
    dataTypeFlags.boundsBuffer = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);
    lGeologyUnits = paintedModel3D.geologyID >= 0;
    dataTypeFlags.boundsData(lGeologyUnits) = 0;

    % If domains or a geological model have not been defined, then paintedModel3D is empty and uniform
    % models need to be created
    if isempty(paintedModel3D.lb)
        paintedModel3D.lb = doProperty.default.lb .* ones(mesh.numZ,mesh.numX,mesh.numY);
    end
    if isempty(paintedModel3D.ub)
        paintedModel3D.ub = doProperty.default.ub .* ones(mesh.numZ,mesh.numX,mesh.numY);
    end
    
    boundsModelStorage.subscripts = zeros(nCells,3);
    boundsModelStorage.count = 1;
    boundsModelStorage.lb = zeros(nCells,1);
    boundsModelStorage.ub = zeros(nCells,1);
    boundsModelStorage.ws = zeros(nCells,1);
end

% =========================================================================
% SEISMIC DATA
% --------------------------
% if doPaint.seismic
%     lHasSeismic = seismicModel3D.index(:) > 0;
%     if doProperty.modelTypes.ref
%         dataTypeFlags.refData(lHasSeismic) = 6;
%         paintedModel3D.ref(lHasSeismic) = seismicModel3D.ref(lHasSeismic);
%         paintedModel3D.ws(lHasSeismic) = 2;
%     end
%     if doProperty.modelTypes.bounds
%         dataTypeFlags.boundsData(lHasSeismic) = 6;
%         paintedModel3D.lb(lHasSeismic) = seismicModel3D.lb(lHasSeismic);
%         paintedModel3D.ub(lHasSeismic) = seismicModel3D.ub(lHasSeismic);
%     end
%     clear seismicModel3D lHasSeismic
% end
    

% =========================================================================
% PAINT MODEL
% --------------------------
% Prior to entering each for loop, check if there are any samples to
% process. This should cut time substantially.
currStatusBar = statusbar('Assigning data to mesh cells...');

% fprintf('  Layer (of %d): ', validCells.nZ);  
cellsDone = 0;
% errCount = 0;
% goodCount = 0;
for i = 1:validCells.nZ
    % Update progress bar
    currStatusBar = statusbar(cellsDone/nCells,currStatusBar);
    % Find the actual cell layer index within the model
    zi = validCells.iZ(i);
    % Print current layer number to screen
%     if i < validCells.nZ
%         if mod(i, 15) > 0
%             fprintf('%d, ', i);
%         else
%             fprintf('\n    %d, ', i);
%         end        
%     else
%         fprintf('%d.\n', i);
%     end

    % If cropping to bowl, then the valid X and Y cells need to be
    % determine for the current layer
    if crop.flags.withBowl
        validCells.iY = find(mesh.centersY >= crop.minY(zi) & mesh.centersY <= crop.maxY(zi));
        validCells.nY = numel(validCells.iY);
        validCells.iX = find(mesh.centersX >= crop.minX(zi) & mesh.centersX <= crop.maxX(zi));
        validCells.nX = numel(validCells.iX);
        validCells.xRange = [crop.minX(zi) crop.maxX(zi)];
        validCells.yRange = [crop.minY(zi) crop.maxY(zi)];
    end

    % Look for drilling measurements in the current layer
    if doPaint.drillingSamples
        [ivDDinCurrLayer, DDcontinueZ] = findDataInLayer(drillingMeasurementsCrop.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        DDcontinueZ = 0;
    end

    % Look for surface measurements in the current layer
    if doPaint.surfaceSamples
        [ivSSinCurrLayer, SScontinueZ] = findDataInLayer(sampleDataCrop.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        SScontinueZ = 0;
    end

    % Look for drilling geology logs in the current layer
    if doPaint.drillingLogs
        [ivDGinCurrLayer, DGcontinueZ] = findDataInLayer(drillingLogsCrop.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        DGcontinueZ = 0;
    end

    % Look for outcrop geology map points in the current layer
    if doPaint.outcropMap
        [ivOMinCurrLayer, OMcontinueZ] = findDataInLayer(outcropMap.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        OMcontinueZ = 0;
    end

    % Look for basement geology map points in the current layer
    if doPaint.basementMap
        [ivBMinCurrLayer, BMcontinueZ] = findDataInLayer(basementMap.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        BMcontinueZ = 0;
    end

    % Look for seismic interp points in the current layer
    if doPaint.seismic
        [ivSPinCurrLayer, SPcontinueZ] = findDataInLayer(seismic.coords, mesh.edgesZ, zi, validCells.xRange, validCells.yRange);
    else
        SPcontinueZ = 0;
    end

    if (BMcontinueZ || OMcontinueZ || DDcontinueZ || DGcontinueZ || SScontinueZ || SPcontinueZ)
        % =========================================================================
        % FIND ANY COORDINATES IN THE CURRENT ROW OF CONSTANT X
        % --------------------------
        for j = 1:validCells.nX
            xi = validCells.iX(j);
            cellsDoneX = cellsDone + ((xi - 1) * validCells.nY);
            currStatusBar = statusbar(cellsDoneX/nCells,currStatusBar);

            if DDcontinueZ && doPaint.drillingSamples
                [ivDDinCurrCellX, DDcontinueX] = findDataInCellsX(drillingMeasurementsCrop.coords(ivDDinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                DDcontinueX = 0;
            end

            if SScontinueZ && doPaint.surfaceSamples
                [ivSSinCurrCellX, SScontinueX] = findDataInCellsX(sampleDataCrop.coords(ivSSinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                SScontinueX = 0;
            end

            if DGcontinueZ && doPaint.drillingLogs
                [ivDGinCurrCellX, DGcontinueX] = findDataInCellsX(drillingLogsCrop.coords(ivDGinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                DGcontinueX = 0;
            end

            if OMcontinueZ && doPaint.outcropMap
                [ivOMinCurrCellX, OMcontinueX] = findDataInCellsX(outcropMap.coords(ivOMinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                OMcontinueX = 0;
            end

            if BMcontinueZ && doPaint.basementMap
                [ivBMinCurrCellX, BMcontinueX] = findDataInCellsX(basementMap.coords(ivBMinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                BMcontinueX = 0;
            end

            if SPcontinueZ && doPaint.seismic
                [ivSPinCurrCellX, SPcontinueX] = findDataInCellsX(seismic.coords(ivSPinCurrLayer,:), mesh.edgesX, xi, validCells.yRange);
            else
                SPcontinueX = 0;
            end

            if (BMcontinueX || OMcontinueX || DDcontinueX || DGcontinueX || SScontinueX || SPcontinueX)
                % =========================================================================
                % FIND ANY COORDINATES IN THE CURRENT CELL AND PAINT THEM
                % --------------------------
                for k = 1:validCells.nY
                    yi = validCells.iY(k);
                    % Update progress bar
                    cellsDoneY = cellsDoneX + (yi - 1);
%                     fprintf('%d\n', cellsDoneY);
                    currStatusBar = statusbar(cellsDoneY/nCells,currStatusBar);
                    
                    % Minimum number of data points needed to assign bounds
                    % is 1 / block in the cell (each block has volume
                    % doProperty.sampling.blockSize). 
                    nBlocks = max(round([mesh.widthsX(xi), mesh.widthsY(yi), mesh.widthsZ(zi)] ./ doProperty.sampling.blockSize), 1);
%                     nBlocks = floor([mesh.widthsX(xi), mesh.widthsY(yi), mesh.widthsZ(zi)] ./ doProperty.sampling.blockSize);
                    % The minumin number of blocks that must be sampled is
                    % defined as a % of the number of blocks
                    minNumberOfSampledBlocks = ceil(doProperty.sampling.blockThresh * prod(nBlocks));
                    
                    % This calculates the shortest dimension of blocks
                    % within the cell and identifies the longest two. This
                    % is used to speed the calculation of the spatial
                    % distribution within each cell.
                    [~, smallestDimension] = min(nBlocks);
                    otherDimensions = find(1:3 ~= smallestDimension);
                    
                    refDataType = 0;
                    boundsDataType = 0;
                    
                    % =========================================================================
                    % ACCUMULATE ALL POINTS AND LOG MEASUREMENTS
                    % --------------------------
                    % All measurements and property estimates from geology
                    % logs should count towards the value of a cell.
                    % Accumulate all the measurements and then calculate
                    % the property based on all the measurements.
                    % Only if we can't paint point/log data will we try to
                    % paint map data.
                    
                    % =========================================================================
                    % SURFACE SAMPLE PROPERTY MEASUREMENTS
                    % --------------------------
                    surfaceSampleProps = [];
                    surfaceSampleCoords = ones(0,3);
%                     surfaceSamplesWs = 1;
                    if SScontinueX && doPaint.surfaceSamples
                        [ivSSinCurrCellY, SScontinueY] = findDataInCellsY(sampleDataCrop.coords(ivSSinCurrLayer(ivSSinCurrCellX),2), mesh.edgesY, yi);
                        
                        if SScontinueY % Cell contains surface sample data.
                            indices = ivSSinCurrLayer(ivSSinCurrCellX(ivSSinCurrCellY));
                            surfaceSampleProps = sampleDataCrop.property(indices);
                            surfaceSampleCoords = sampleDataCrop.coords(indices,:);
%                             surfaceSamplesWs = wsValues(1);
                        end
                    end

                    % =========================================================================
                    % DRILLING SAMPLE PROPERTY MEASUREMENTS
                    % --------------------------
                    drillingSampleProps = [];
                    drillingSampleCoords = ones(0,3);
%                     drillingSamplesWs = 1;
                    if DDcontinueX && doPaint.drillingSamples
                        [ivDDinCurrCellY, DDcontinueY] = findDataInCellsY(drillingMeasurementsCrop.coords(ivDDinCurrLayer(ivDDinCurrCellX),2), mesh.edgesY, yi);

                        if DDcontinueY % Cell contains drilling data.
                            indices = ivDDinCurrLayer(ivDDinCurrCellX(ivDDinCurrCellY));
                            drillingSampleProps = drillingMeasurementsCrop.property(indices);
                            drillingSampleCoords = drillingMeasurementsCrop.coords(indices,:);
%                             drillingSamplesWs = wsValues(2);
                        end
                    end
                    
                    % =========================================================================
                    % DRILLING GEOLOGY PROPERTY ESTIMATES
                    % --------------------------
                    drilling.geologyRef = [];
                    drilling.geologyLb = [];
                    drilling.geologyUb = [];
                    drilling.geologyCoords = ones(0,3);
%                     drilling.geologyWs = 1;
%                     lValidBounds = [];
%                     lValidRef = [];
                    % Note that if the current
                    % cell is in the weathered domain (if used) and
                    % 'enforceWeatheredDomain' is selected, then we skip
                    % painting the geology logs because they have been
                    % deemed to be unreliable in the weathered domain. Ie.,
                    % the geologists logged the protolith rather than the
                    % actual rock type.
                    if DGcontinueX && doPaint.drillingLogs && (paintedModel3D.geologyID(zi,xi,yi) ~= 0 || doPaint.geologyLogsInCoverDomain)
                        [ivDGinCurrCellY, DGcontinueY] = findDataInCellsY(drillingLogsCrop.coords(ivDGinCurrLayer(ivDGinCurrCellX),2), mesh.edgesY, yi);

                        if DGcontinueY % Cell contains drilling logs.
                            indices = ivDGinCurrLayer(ivDGinCurrCellX(ivDGinCurrCellY));
                            drilling.geologyRef = drillingLogsCrop.ref(indices);
                            drilling.geologyCoords = drillingLogsCrop.coords(indices,:);
                            drilling.geologyLb = drillingLogsCrop.lb(indices);
                            drilling.geologyUb = drillingLogsCrop.ub(indices);
%                             drilling.geologyWs = wsValues(3);
                        end
                    end
                    
                    % =========================================================================
                    % CALCULATE PROPERTIES
                    % --------------------------
                    % Check if there are any values
                    nPoints = numel(surfaceSampleProps) + numel(drillingSampleProps);
                    nLogs = numel(drilling.geologyRef);
                    
                    % Calculate mean properties for point and log data,
                    % these will be used later depending on which
                    % assignment method is used.
                    % No need to continue if there is no data
                    if nPoints > 0 || nLogs > 0
                        % Calculate means, avoiding 'mean([])' and its
                        % associated divide by zero errors.
                        if nPoints > 0
                            pointsProps = [surfaceSampleProps; drillingSampleProps];
                            if isNormalPDF
                                pointsPropsMean = mean(pointsProps);
                            else
                                % calculate the estimate of the population
                                % mean using the standard lognormal
                                % estimate
                                pointsPropsMean = coxMean(pointsProps);
                            end
                        else
                            pointsProps = [];
                            pointsPropsMean = [];
                        end
                        if nLogs > 0
                            % No need to use lognormal estimate here,
                            % because the ref props will already have been
                            % calculated using the lognormal mean estimate
                            % for mag sus data, and the mean of sample
                            % means tends towards the populations mean.
                            drilling.geologyRefMean = mean(drilling.geologyRef);
                        else
                            drilling.geologyRefMean = [];
                        end

                        % CALCULATE SPATIAL SAMPLING OF CELL
                        % --------------------------
                        % The spatial distribution of the samples
                        % is determined by taking a series of 3D
                        % histograms of different slices through
                        % the cell. This is quickest if we orient
                        % the slices perpendicular to the shortest
                        % dimension.
                        propCoords = [surfaceSampleCoords; drillingSampleCoords];
                        nGeolSampledBlocks = 0;
                        nPropSampledBlocks = 0;
                        nAllSampledBlocks = 0;
                        % Loops through the slices and sum the
                        % number of blocks sampled on each slice
                        for b = 1:nBlocks(smallestDimension)
                            geolBlockCounts = hist3(drilling.geologyCoords(:,otherDimensions), nBlocks(otherDimensions));
                            nGeolSampledBlocks = nGeolSampledBlocks + nnz(geolBlockCounts);
                            propBlockCounts = hist3(propCoords(:,otherDimensions), nBlocks(otherDimensions));
                            nPropSampledBlocks = nPropSampledBlocks + nnz(propBlockCounts);
                            nAllSampledBlocks = nAllSampledBlocks + nnz(geolBlockCounts + propBlockCounts);
                        end

                        % CALCULATE REFERENCE PROPERTY
                        % --------------------------
                        % Also assigns dataType based on max number of
                        % observations, or on the property assignment method
%                         if doProperty.modelTypes.ref
                        if doProperty.sampling.mergePointsMethod == 1
                            % Trust the data type with most
                            % observations more
                            vals = [pointsProps; drilling.geologyRef];
                            if isNormalPDF
                                newRef = mean(vals);
                            else
                                % calculate the estimate of the population
                                % mean using the standard lognormal
                                % estimate
                                newRef = coxMean(vals);
                            end
%                                 newRef = mean([pointsProps; drilling.geologyRef]);
                            % Pick the data type that has the most elements
                            [~, dataType] = max([numel(surfaceSampleProps); numel(drillingSampleProps); numel(drilling.geologyRef)]);
%                                 pointAssignmentMethod = 0;
                        else
                            if doProperty.sampling.mergePointsMethod == 2
                                % Automatically decide the balance between
                                % point measurements and geology
                                % observations based on the spatial
                                % distribution of measurements. Favour
                                % the data type with the greatest
                                % sampling of the cell.
                                if nPoints > 0 && nLogs == 0
                                    % Trust measurements more
                                    pointAssignmentMethod = 1;
                                elseif nPoints == 0 && nLogs > 0
                                    % Trust geology more
                                    pointAssignmentMethod = 3;
                                else
                                    % Determine the ratio between the
                                    % numbers of observations.
                                    percentDifference = (nGeolSampledBlocks - nPropSampledBlocks) / max(nGeolSampledBlocks, nPropSampledBlocks);
                                    % If there is more than double one
                                    % type of observation than the
                                    % other, then use the dominant
                                    % observation.
                                    if percentDifference > 0.5
                                        % Trust geology more
                                        pointAssignmentMethod = 3;
                                    elseif percentDifference < -0.5
                                        % Trust measurements more 
                                        pointAssignmentMethod = 1;
                                    else
                                        % Otherwise trust measurements and geology equally 
                                        pointAssignmentMethod = 2;
                                    end
                                end
                            else
                                % Use the user defined method
                                % Convert user option 3-5 to method index
                                % 1-3:
                                pointAssignmentMethod = doProperty.sampling.mergePointsMethod - 2;
                            end

                            switch pointAssignmentMethod
                                case 1 % Trust measurements more
                                    % Discard previous mean estimates
                                    % and recalculate once the geology
                                    % mean is included as a
                                    % "measurement"
                                    vals = [pointsProps; drilling.geologyRefMean];
                                    if isNormalPDF
                                        newRef = mean(vals);
                                    else
                                        % calculate the estimate of the population
                                        % mean using the standard lognormal
                                        % estimate
                                        newRef = coxMean(vals);
                                    end
%                                         newRef = mean([pointsProps; drilling.geologyRefMean]);
                                    % Pick the data type that has the most elements
                                    [~, dataType] = max([numel(surfaceSampleProps); numel(drillingSampleProps)]);
                                    % Check case where there are no
                                    % surface samples or drilling
                                    % measurements, but there are
                                    % geology logs
                                    if nPoints == 0
                                        dataType = 3;
                                    end
                                case 2 % Trust measurements and geology equally
                                    % Pick half-way point between the
                                    % two estimates
                                    newRef = mean([pointsPropsMean; drilling.geologyRefMean]);
                                    % Pick the data type that has the most elements
                                    [~, dataType] = max([numel(surfaceSampleProps); numel(drillingSampleProps); numel(drilling.geologyRef)]);
                                case 3 % Trust geology more
                                    % This is a mean of sample means 
                                    newRef = mean([pointsPropsMean; drilling.geologyRef]);
                                    if nLogs == 0 && nPoints > 0 
                                        [~, dataType] = max([numel(surfaceSampleProps); numel(drillingSampleProps)]);
                                    else
                                        dataType = 3;
                                    end
                                otherwise
                                    newRef = NaN;
                            end
                        end
%                         else
%                             newRef = NaN;
%                             % Pick the data type that has the most elements
%                             [~, dataType] = max([numel(surfaceSampleProps); numel(drillingSampleProps); numel(drilling.geologyRef)]);
%                         end

                        % CALCULATE BOUNDS
                        % --------------------------
                        if doProperty.modelTypes.bounds
                            pointsStd = std(pointsProps);
                            % Only calculate the points confidence interval
                            % if it will be valid
                            if nPoints > 1 && abs(pointsStd) > 1e-12
                                % Assign statistic score based on sample number. 
                                % If there are >= 30 samples then we can use the integer Z-scores
                                % to indicate the number of standard deviations of accuracy we
                                % want. Otherwise we need to use the wider t-score approximation.
                                if nPoints >= 30
                                    statScores = doProperty.sampling.boundsConf.sigma;
                                else
                                    statScores = tinv(doProperty.sampling.boundsConf.Pval, nPoints - 1);
                                end

                                % Choose confidence interval formula based on expected distribution:
                                % normal (density) or lognormal (susceptibility)
                                if isNormalPDF
                                    valsMean = mean(pointsProps);
                                    std_num = pointsStd / sqrt(nPoints);

                                    % Calculate confidence intervals using standard Z score or
                                    % modified t-score approach, depending on the number of
                                    % samples (defined in statScores).
                                    pointsLb = valsMean - (statScores .* std_num);
                                    pointsUb = valsMean + (statScores .* std_num);
                                else
                                    % Use Cox's method to determine the confidence intervals for a
                                    % lognormal distribution. 
                                    [~, pointsLb, pointsUb] = coxMean(pointsProps, statScores);
                                end
                                
                                % If the calculated confidence intervals
                                % are too extreme, then don't bother
                                % keeping them because the cell was not
                                % sufficiently sampled
                                if pointsLb < doProperty.definition.minCutoff
                                    pointsLb = NaN;
                                end
                                if pointsUb > doProperty.definition.maxCutoff
                                    pointsUb = NaN;
                                end
                            else
                                % Can't calculate confidence intervals
                                pointsLb = NaN;
                                pointsUb = NaN;
                            end
                            
                            % Only extract the confidence intervals from
                            % geology if there are any logs
                            if nLogs > 0
                                % Compute the mean of each bound, ignoring NaNs. 
                                logsLb = nanmean(drilling.geologyLb);
                                logsUb = nanmean(drilling.geologyUb);
%                                 logsLb = min(drilling.geologyLb);
%                                 logsUb = max(drilling.geologyUb);
                            else
                                % Can't calculate confidence intervals
                                logsLb = NaN;
                                logsUb = NaN;
                            end

                            % Find the widest possible bounds based on logs
                            % or points
%                             bestLb = mean([pointsLb,logsLb,newRef]);
%                             bestUb = mean([pointsUb,logsUb,newRef]);
                            % Here we want to calculate the middle bound
                            % from points and logs.
                            bestLb = nanmean([pointsLb, logsLb]);
                            bestUb = nanmean([pointsUb, logsUb]);
                            % bestLb = min([pointsLb,logsLb,newRef]);
%                             bestUb = max([pointsUb,logsUb,newRef]);
                            % Ensure that those bounds lie within the range
                            % of valid properties. Because of the
                            % way that min and max handle NaNs, newLb and
                            % newUb will always be assigned a real number.
                            newLb = max(bestLb, doProperty.definition.minCutoff);
                            newUb = min(bestUb, doProperty.definition.maxCutoff);
                        end

%                         if i >= 21 && nPoints > 1 && nLogs > 1 && nLogs > (10 * nPoints)
%                         if nPoints > 1 && nLogs > 1 && nPoints > (3 * nLogs)
%                             nCodes = length(unique(drillingLogsCrop.geology(indices)));
%                             if nCodes >= 2 && nCodes <= 5
%                                 plotCellPointContents(pointsProps, drilling.geologyRef, drillingLogsCrop.geology(indices), nLogs, bestLb, bestUb, allMeasurements, allMeasurementsCodes, pointAssignmentMethod);
%                             end
%                         end
                        
                        % Take the highest smallness weight. These were already set
                        % to default 1 if there was no data.
                        bestWs = wsValues(dataType);
                        scaledWs = bestWs + ((1 - bestWs) .* ((1 - (nAllSampledBlocks ./ prod(nBlocks))) .^ 2));
                        
                        % Store the new reference properties
                        if (doProperty.modelTypes.ref && ~isnan(newRef))
                            refModelStorage.subscripts(refModelStorage.count,:) = [zi,xi,yi];
                            refModelStorage.ref(refModelStorage.count) = newRef;
                            % Save the smallness weight to the data cell.
                            refModelStorage.ws(refModelStorage.count) = scaledWs;
                            refDataType = dataType;
                        end
                        
                        % Store the new bounds. This is only necassary if
                        % there is at least 1 valid bound
                        if doProperty.modelTypes.bounds && newLb < newUb && newLb < newRef && newUb > newRef
                            % If the number of sampled blocks is above
                            % the threshold then we're good!
                            if nAllSampledBlocks >= minNumberOfSampledBlocks
                                % Use the same data type as was
                                % determined for the reference props
                                boundsDataType = dataType;
                                dataTypeFlags.boundsData(zi,xi,yi) = boundsDataType;
                                boundsModelStorage.subscripts(boundsModelStorage.count,:) = [zi,xi,yi];
                                % The values of newLb and newUb at this point
                                % should always be a real number even
                                % though NaN's are allowed above,
                                % because of the max(bestLB,...) and
                                % min(bestUb,...) commands above.
                                boundsModelStorage.lb(boundsModelStorage.count) = newLb;
                                boundsModelStorage.ub(boundsModelStorage.count) = newUb;
                                % Store the smallness value for the
                                % associated datatype. If a reference model
                                % has not been defined then these will have
                                % been set to the datatype with the most observations. This is only used in some
                                % of the buffer calculation methods.
                                boundsModelStorage.ws(boundsModelStorage.count) = scaledWs;
                            end
                        end
                    end

                    % =========================================================================
                    % OUTCROP MAPS
                    % --------------------------
                    if (((doProperty.modelTypes.ref && refDataType == 0) || (doProperty.modelTypes.bounds && boundsDataType == 0)) && ...
                            OMcontinueX && doPaint.outcropMap)
                        [ivOMinCurrCellY, OMcontinueY] = findDataInCellsY(outcropMap.coords(ivOMinCurrLayer(ivOMinCurrCellX),2), mesh.edgesY, yi);

                        if OMcontinueY % Cell contains outcrop map
                            indices = ivOMinCurrLayer(ivOMinCurrCellX(ivOMinCurrCellY));
                            % Get reference and smallnes params -----------
                            if refDataType == 0 % If the reference properties have not already been painted
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                refDataType = 4;
                                dataTypeFlags.refData(zi,xi,yi) = refDataType;
                                % Save the data to the data cell.
                                refModelStorage.subscripts(refModelStorage.count,:) = [zi,xi,yi];
                                refModelStorage.ref(refModelStorage.count) = outcropMap.ref(indices);
                                % Save the smallness weight to the data cell.
                                refModelStorage.ws(refModelStorage.count) = wsValues(refDataType);
                            end

                            % Get bounds params --------------------------
                            if (doProperty.modelTypes.bounds && ~isnan(outcropMap.lb(indices)) && ~isnan(outcropMap.ub(indices)))
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                boundsDataType = 4;
                                dataTypeFlags.boundsData(zi,xi,yi) = boundsDataType;
                                boundsModelStorage.subscripts(boundsModelStorage.count,:) = [zi,xi,yi];
                                % NOTE: these could use volume correction?
                                if isnan(outcropMap.lb(indices))
                                    boundsModelStorage.lb(boundsModelStorage.count) = doProperty.default.lb;
                                else
                                    boundsModelStorage.lb(boundsModelStorage.count) = outcropMap.lb(indices);
                                end
                                if isnan(outcropMap.ub(indices))
                                    boundsModelStorage.ub(boundsModelStorage.count) = doProperty.default.ub;
                                else
                                    boundsModelStorage.ub(boundsModelStorage.count) = outcropMap.ub(indices);
                                end
                                % Store the smallness value for the
                                % associated datatype
                                boundsModelStorage.ws(boundsModelStorage.count) = wsValues(boundsDataType);
                            end
                        end
                    end

                    % =========================================================================
                    % BASEMENT MAPS
                    % --------------------------
                    if (((doProperty.modelTypes.ref && refDataType == 0) || (doProperty.modelTypes.bounds && boundsDataType == 0)) && ...
                            BMcontinueX && doPaint.basementMap)
                        [ivBMinCurrCellY, BMcontinueY] = findDataInCellsY(basementMap.coords(ivBMinCurrLayer(ivBMinCurrCellX),2), mesh.edgesY, yi);

                        if BMcontinueY % Cell contains outcrop map
                            indices = ivBMinCurrLayer(ivBMinCurrCellX(ivBMinCurrCellY));
                            % Get reference and smallnes params -----------
                            if refDataType == 0 % If the reference properties have not already been painted
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                refDataType = 5;
                                dataTypeFlags.refData(zi,xi,yi) = refDataType;
                                refModelStorage.subscripts(refModelStorage.count,:) = [zi,xi,yi];
                                % Save the data to the data cell.
                                refModelStorage.ref(refModelStorage.count) = basementMap.ref(indices);
                                % Save the smallness weight to the data cell.
                                refModelStorage.ws(refModelStorage.count) = wsValues(refDataType);
                            end

                            % Get bounds params --------------------------
                            if (doProperty.modelTypes.bounds && ~isnan(basementMap.lb(indices)) && ~isnan(basementMap.ub(indices)))
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                boundsDataType = 5;
                                dataTypeFlags.boundsData(zi,xi,yi) = boundsDataType;
                                boundsModelStorage.subscripts(boundsModelStorage.count,:) = [zi,xi,yi];
                                % NOTE: these could use volume correction?
                                if isnan(basementMap.lb(indices))
                                    boundsModelStorage.lb(boundsModelStorage.count) = doProperty.default.lb;
                                else
                                    boundsModelStorage.lb(boundsModelStorage.count) = basementMap.lb(indices);
                                end
                                if isnan(basementMap.ub(indices))
                                    boundsModelStorage.ub(boundsModelStorage.count) = doProperty.default.ub;
                                else
                                    boundsModelStorage.ub(boundsModelStorage.count) = basementMap.ub(indices);
                                end
                                % Store the smallness value for the
                                % associated datatype
                                boundsModelStorage.ws(boundsModelStorage.count) = wsValues(boundsDataType);
                            end
                        end
                    end

                    % =========================================================================
                    % SEISMIC INTERPS
                    % --------------------------
                    if (((doProperty.modelTypes.ref && refDataType == 0) || (doProperty.modelTypes.bounds && boundsDataType == 0)) && ...
                            SPcontinueX && doPaint.seismic)
                        [ivSPinCurrCellY, SPcontinueY] = findDataInCellsY(seismic.coords(ivSPinCurrLayer(ivSPinCurrCellX),2), mesh.edgesY, yi);

                        if SPcontinueY % Cell contains outcrop map
                            indices = ivSPinCurrLayer(ivSPinCurrCellX(ivSPinCurrCellY));
                            % Get reference and smallnes params -----------
                            if refDataType == 0 % If the reference properties have not already been painted
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                refDataType = 6;
                                dataTypeFlags.refData(zi,xi,yi) = refDataType;
                                refModelStorage.subscripts(refModelStorage.count,:) = [zi,xi,yi];
                                % Save the data to the data cell.
                                refModelStorage.ref(refModelStorage.count) = seismic.ref(indices);
                                % Save the smallness weight to the data cell.
                                refModelStorage.ws(refModelStorage.count) = wsValues(refDataType);
                            end

                            % Get bounds params --------------------------
                            if (doProperty.modelTypes.bounds && ~isnan(seismic.lb(indices)))
                                % Save as a data-bearing cell and erase as a
                                % buffer cell. Once a data cell, always a data
                                % cell!
                                boundsDataType = 6;
                                dataTypeFlags.boundsData(zi,xi,yi) = boundsDataType;
                                boundsModelStorage.subscripts(boundsModelStorage.count,:) = [zi,xi,yi];
                                % NOTE: these could use volume correction?
                                boundsModelStorage.lb(boundsModelStorage.count) = seismic.lb(indices);
                                boundsModelStorage.ub(boundsModelStorage.count) = seismic.ub(indices);
                                % Store the smallness value for the
                                % associated datatype
                                if doProperty.modelTypes.ref
                                    boundsModelStorage.ws(boundsModelStorage.count) = wsValues(boundsDataType);
                                else
                                    boundsModelStorage.ws(boundsModelStorage.count)  = 1;
                                end
                            end
                        end
                    end
                    
%                     if isnan(refModelStorage.ref(refModelStorage.count)) || isnan(boundsModelStorage.lb(boundsModelStorage.count)) || isnan(boundsModelStorage.ub(boundsModelStorage.count))
%                         a=1;
%                     end
                    
                    if refDataType > 0
                        refModelStorage.count = refModelStorage.count + 1;
                        dataTypeFlags.refData(zi,xi,yi) = refDataType;
                    end
                    
                    if boundsDataType > 0
                        boundsModelStorage.count = boundsModelStorage.count + 1;
                        dataTypeFlags.boundsData(zi,xi,yi) = boundsDataType;
                    end
                end
            end
        end
    end
    cellsDone = i * cellsPerLayer;
end
delete(statusbar);
% errCount
% goodCount

clear outcropMap basementMap seismic drillingMeasurementsCrop drillingLogsCrop sampleDataCrop
% if exist('drillingMeasurementsCrop', 'var') == 1
%     clear drillingMeasurementsCrop
% end
% if exist('drillingLogsCrop', 'var') == 1
%     clear drillingLogsCrop
% end
% if exist('sampleDataCrop', 'var') == 1
%     clear sampleDataCrop
% end

% =========================================================================
% PAINTING MODEL
% --------------------------
refDataCount = zeros(7,1);
refBufferCount = zeros(7,1);
boundsDataCount = zeros(7,1);
boundsBufferCount = zeros(7,1);

if doProperty.modelTypes.ref && refModelStorage.count > 1

    % =========================================================================
    % PAINTING REFERENCE PROPERTY DATA
    % --------------------------
    validData = (1:(refModelStorage.count - 1))';
    validIndices = sub2ind(size(paintedModel3D.ref), refModelStorage.subscripts(validData,1), refModelStorage.subscripts(validData,2), refModelStorage.subscripts(validData,3));
    paintedModel3D.ref(validIndices) = refModelStorage.ref(validData);
    paintedModel3D.refRaw = paintedModel3D.ref;
    paintedModel3D.ws(validIndices) = refModelStorage.ws(validData);
    paintedModel3D.wsRaw = paintedModel3D.ws;

    % =========================================================================
    % PAINTING REFERENCE PROPERTY BUFFERS
    % --------------------------
    if any(bufferDistances > 0.0)
        writeLog('\n%s\nAPPLYING BUFFERS to REFERENCE MODEL CONSTRAINTS\n', LINE);
        switch bufferMethod.ref
            case 1
                [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_distanceSmallnessWeightedAverageDotProductEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF);
            case 2
                [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_distanceWeightedAverageDotProductEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF);
            case 3
                [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_meanMostReliableEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids);
            otherwise
                [paintedModel3D, dataTypeFlags, extremeRefProp] = buffer_ref_meanNearestEllipsoid(paintedModel3D, refModelStorage, mesh, dataTypeFlags, bufferDistances, ellipsoids);
        end
        clear refModelStorage;
        
        % If 
        if bufferMethod.useDefaultWs
            paintedModel3D.ws = paintedModel3D.wsRaw;
        end
        doBuffers = true;
    else
        doBuffers = false;
    end

    % =========================================================================
    % REFERENCE MODEL STATS
    % --------------------------
    writeLog('\n%s\nREFERENCE MODEL CONSTRAINT STATISTICS\n', LINE);
    for i = [2:7 1]
        flag = i - 1;
        refDataCount(i) = nnz(dataTypeFlags.refData == flag);
        if doBuffers
            refBufferCount(i) = nnz(dataTypeFlags.refBuffer == flag);
        end
        switch flag
            case 0
                base = '3D GEOLOGICAL MODEL AND/OR COVER DOMAIN:';
            case 1
                base = 'SURFACE SAMPLES:';
            case 2
                base = 'DRILLING PROPERTIES:';
            case 3
                base = 'DRILLING GEOLOGY:';
            case 4
                base = 'OUTCROP MAP:';
            case 5
                base = 'BASEMENT MAPS:';
            case 6
                base = 'CROSS SECTIONS:';
        end
        if flag > 0
            writeLog('%s\n  Data:      %10d cells (%8.4f%%)\n', base, refDataCount(i), 100 * refDataCount(i) / nCellsTotal);
            if doBuffers
                writeLog('  Buffers:   %10d cells (%8.4f%%)\n', refBufferCount(i), 100 * refBufferCount(i) / nCellsTotal);
                writeLog('  Total:     %10d cells (%8.4f%%)\n', refDataCount(i) + refBufferCount(i), 100 * (refDataCount(i) + refBufferCount(i)) / nCellsTotal);
            end
        else
            writeLog('%s\n  Model:     %10d cells (%8.4f%%)\n', base, refDataCount(i), 100 * refDataCount(i) / nCellsTotal);
        end            
    end
    refDataCount(i) = nnz(dataTypeFlags.refData > 0);
    writeLog('\nALL DATA:    %10d cells (%8.4f%%)\n', refDataCount(i), 100 * refDataCount(i) / nCellsTotal);
    if doBuffers
        refBufferCount(i) = nnz(dataTypeFlags.refBuffer > 0);
        writeLog('ALL BUFFERS: %10d cells (%8.4f%%)\n', refBufferCount(i), 100 * refBufferCount(i) / nCellsTotal);
        writeLog('TOTAL:       %10d cells (%8.4f%%)\n', refDataCount(i) + refBufferCount(i), 100 * (refDataCount(i) + refBufferCount(i)) / nCellsTotal);
    end
else
    extremeRefProp.forLb = paintedModel3D.lb;
    extremeRefProp.forUb = paintedModel3D.ub;
    paintedModel3D.refRaw = paintedModel3D.ref;
    paintedModel3D.wsRaw = paintedModel3D.ws;
end

if doProperty.modelTypes.bounds
    writeLog('\n%s\nAPPLYING BUFFERS TO BOUNDS CONSTRAINTS\n', LINE);
    if boundsModelStorage.count > 1
        % =========================================================================
        % PAINTING BOUNDS DATA
        % --------------------------
        validData = (1:(boundsModelStorage.count - 1))';
        validIndices = sub2ind(size(paintedModel3D.lb), boundsModelStorage.subscripts(validData,1), boundsModelStorage.subscripts(validData,2), boundsModelStorage.subscripts(validData,3));
        % Make sure that lb < ref < ub
    %     if doProperty.modelTypes.ref && refModelStorage.count > 1 
    %         lValidBounds = boundsModelStorage.lb(validData) < boundsModelStorage.ub(validData) & ...
    %             boundsModelStorage.ref(validData) <= boundsModelStorage.ub(validData) & ...
    %             boundsModelStorage.ref(validData) >= boundsModelStorage.lb(validData);
    %     else
    %         lValidBounds = boundsModelStorage.lb(validData) < boundsModelStorage.ub(validData);
    %     end
    %     paintedModel3D.lb(validIndices(lValidBounds)) = boundsModelStorage.lb(validData(lValidBounds));
    %     paintedModel3D.ub(validIndices(lValidBounds)) = boundsModelStorage.ub(validData(lValidBounds));
        paintedModel3D.lb(validIndices) = boundsModelStorage.lb(validData);
        paintedModel3D.ub(validIndices) = boundsModelStorage.ub(validData);
        paintedModel3D.lbRaw = paintedModel3D.lb;
        paintedModel3D.ubRaw = paintedModel3D.ub;

        % =========================================================================
        % PAINTING BOUNDS BUFFERS
        % --------------------------
        if any(bufferDistances > 0.0)
            switch bufferMethod.bounds
                case 1
                    if doProperty.modelTypes.ref
                        [paintedModel3D, dataTypeFlags] = buffer_bounds_distanceSmallnessWeightedAverageDotProdEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF);
    %                     [paintedModel3D, dataTypeFlags] = buffer_bounds_distanceSmallnessWeightedAverage1(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances);
                    else
                        [paintedModel3D, dataTypeFlags] = buffer_bounds_distanceWeightedAverageDotProdEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF);
                    end
                case 2
                    [paintedModel3D, dataTypeFlags] = buffer_bounds_distanceWeightedAverageDotProdEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids, isNormalPDF);
                case 3
                    [paintedModel3D, dataTypeFlags] = buffer_bounds_nearestExtremeBoundsEllipsoid(paintedModel3D, boundsModelStorage, extremeRefProp, mesh, dataTypeFlags, bufferDistances, ellipsoids);
                otherwise
                    % Only use default bounds in buffers, so do nothing
            end
            clear boundsModelStorage;
        end

        % =========================================================================
        % BOUNDS STATS
        % --------------------------
        writeLog('\n%s\nBOUNDS CONSTRAINT STATISTICS\n', LINE);
        for i = [2:7 1]
            flag = i - 1;
            boundsDataCount(i) = nnz(dataTypeFlags.boundsData == flag);
            if doBuffers
                boundsBufferCount(i) = nnz(dataTypeFlags.boundsBuffer == flag);
            else
                boundsBufferCount(i) = 0;
            end
            switch flag
                case 0
                    base = '3D GEOLOGICAL MODEL AND/OR COVER DOMAIN:';
                case 1
                    base = 'SURFACE SAMPLES:';
                case 2
                    base = 'DRILLING PROPERTIES:';
                case 3
                    base = 'DRILLING GEOLOGY:';
                case 4
                    base = 'OUTCROP MAP:';
                case 5
                    base = 'BASEMENT MAPS:';
                case 6
                    base = 'CROSS SECTIONS:';
            end
            if flag > 0
                writeLog('%s\n  Data:      %10d cells (%8.4f%%)\n', base, boundsDataCount(i), 100 * boundsDataCount(i) / nCellsTotal);
                if doBuffers
                    writeLog('  Buffers:   %10d cells (%8.4f%%)\n', boundsBufferCount(i), 100 * boundsBufferCount(i) / nCellsTotal);
                    writeLog('  Total:     %10d cells (%8.4f%%)\n', boundsDataCount(i) + boundsBufferCount(i), 100 * (boundsDataCount(i) + boundsBufferCount(i)) / nCellsTotal);
                end
            else
                writeLog('%s\n  Model:     %10d cells (%8.4f%%)\n', base, boundsDataCount(i), 100 * boundsDataCount(i) / nCellsTotal);
            end            
        end
        boundsDataCount(i) = nnz(dataTypeFlags.boundsData > 0);
        writeLog('\nALL DATA:    %10d cells (%8.4f%%)\n', boundsDataCount(i), 100 * boundsDataCount(i) / nCellsTotal);
        if doBuffers
            boundsBufferCount(i) = nnz(dataTypeFlags.boundsBuffer > 0);
            writeLog('ALL BUFFERS: %10d cells (%8.4f%%)\n', boundsBufferCount(i), 100 * boundsBufferCount(i) / nCellsTotal);
            writeLog('TOTAL:       %10d cells (%8.4f%%)\n', boundsDataCount(i) + boundsBufferCount(i), 100 * (boundsDataCount(i) + boundsBufferCount(i)) / nCellsTotal);
        end
    else
        writeLog('Insufficient data to apply any bounds.\n');
        paintedModel3D.lbRaw = paintedModel3D.lb;
        paintedModel3D.ubRaw = paintedModel3D.ub;
    end
else
    paintedModel3D.lbRaw = paintedModel3D.lb;
    paintedModel3D.ubRaw = paintedModel3D.ub;
end

lHasData = dataTypeFlags.refBuffer > 0;
dataTypeFlags.combined = dataTypeFlags.refData;
dataTypeFlags.combined(lHasData) = dataTypeFlags.refBuffer(lHasData);

% =========================================================================
% CALCULATE SMOOTHNESS WEIGHTS (IF REQUIRED)
% --------------------------
weights.raw.wx = ones(mesh.numZ, mesh.numX - 1, mesh.numY);
weights.raw.wy = ones(mesh.numZ, mesh.numX, mesh.numY - 1);
weights.raw.wz = ones(mesh.numZ - 1, mesh.numX, mesh.numY);
weights.buf.wx = ones(mesh.numZ, mesh.numX - 1, mesh.numY);
weights.buf.wy = ones(mesh.numZ, mesh.numX, mesh.numY - 1);
weights.buf.wz = ones(mesh.numZ - 1, mesh.numX, mesh.numY);
if doProperty.modelTypes.weights
    if (any(doPaint.mask) || doPaint.geologyModel || doPaint.cover)
        writeLog('\n%s\nCALCULATING SMOOTHNESS WEIGHTS\n', LINE);
        writeLog('  For unbuffered (raw) data...\n');
        % Calculate the smoothness weights based only on property gradients
        % in the raw data model.
        weights.raw = calculateSmoothnessWeights(paintedModel3D.refRaw, mesh, dataTypeFlags.refData, [], paintedModel3D.geologyID, smoothness);

        if doPaint.doBuffers && any(bufferDistances > 0.0)
            writeLog('  For buffered data...\n');
            if smoothness.onBuffers
                % Calculate the smoothness weights based on propertry gradients in
                % the buffer-extrapolated model.
                weights.buf = calculateSmoothnessWeights(paintedModel3D.ref, mesh, dataTypeFlags.combined, [], paintedModel3D.geologyID, smoothness);
            else
                % Ignore buffer extrapolated properties, and only use the smoothness weights calculated for actual data.
    %                 weights.actualBuf = weights.actualRaw;
                weights.buf = calculateSmoothnessWeights(paintedModel3D.refRaw, mesh, dataTypeFlags.refData, dataTypeFlags.combined, paintedModel3D.geologyID, smoothness);
            end
        end
    end    
    
    if strcmp(doProperty.definition.name, 'Chargeability') && smoothness.charge.doWeights && ~isempty(smoothness.charge.layerWeights) && smoothness.charge.layerWeights(1) > 1
        writeLog('\nAssigning chargeability layer weights...\n');
        if isfield(topo,'model') && numel(topo.model) >= smoothness.charge.topo.index
            str = 'already ';
        else
            [ok, topo.model(smoothness.charge.topo.index)] = readUbcTopoModelFile(smoothness.charge.topo.filename, mesh, nCellsTotal, smoothness.charge.topo.NDV);
            if ~ok
                return;
            end
            str = '';
        end
        currentTopo = topo.model(smoothness.charge.topo.index);
        writeLog('  With topography %sloaded from: %s\n', str, currentTopo.filename);

        nLayers = numel(smoothness.charge.layerWeights);
        for i = 1:mesh.numX
            for j = 1:mesh.numY
                zi = find(currentTopo.isGround3D(:,i,j), 1, 'first');
                if ~isempty(zi)
                    for k = 1:nLayers
                        newZi = zi + k - 1;
                        if newZi > mesh.numZ
                            break;
                        end

                        if i > 1
                            weights.raw.wx(newZi, i-1, j) = max(smoothness.charge.layerWeights(k), weights.raw.wx(newZi, i-1, j));
                        end
                        if i < mesh.numX
                            weights.raw.wx(newZi, i, j) = max(smoothness.charge.layerWeights(k), weights.raw.wx(newZi, i, j));
                        end
                        if j > 1
                            weights.raw.wy(newZi, i, j-1) = max(smoothness.charge.layerWeights(k), weights.raw.wy(newZi, i, j-1));
                        end
                        if j < mesh.numY
                            weights.raw.wy(newZi, i, j) = max(smoothness.charge.layerWeights(k), weights.raw.wy(newZi, i, j));
                        end
                    end
                end
            end
        end
    end
end

% =========================================================================
% FIND INDICES TO COORDINATES WITHIN A ROW OR CELL IN THE X DIRECTIONS
% --------------------------
function [inCurrCellI, isAny] = findDataInCellsY(coordsV, edges, index)
% SUPERCEEDED 21 Oct 2007: If data lay on a mesh cell boundary I used to
% apply the data constraint to only 1 cell. But really it applied just as
% well to both cells adjacent to the boundary, so lets apply it to both.
%     if(index < (length(edges) - 1))
%         inCurrCellI = find(coordsV >= edges(index) & coordsV < edges(index + 1));
%     else
%         inCurrCellI = find(coordsV >= edges(index) & coordsV <= edges(index + 1));
%     end
    inCurrCellI = find(coordsV >= edges(index) & coordsV <= edges(index + 1));
    isAny = ~isempty(inCurrCellI);

% =========================================================================
% FIND INDICES TO COORDINATES WITHIN A ROW OR CELL IN THE Y DIRECTIONS
% --------------------------
function [inCurrCellI, isAny] = findDataInCellsX(coords, edges, index, yRange)
% SUPERCEEDED 21 Oct 2007: If data lay on a mesh cell boundary I used to
% apply the data constraint to only 1 cell. But really it applied just as
% well to both cells adjacent to the boundary, so lets apply it to both.
%     if(index < (length(edges) - 1))
%         inCurrCellI = find(coords(:,1) >= edges(index) & coords(:,1) < edges(index + 1) & ...
%             coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
%     else
%         inCurrCellI = find(coords(:,1) >= edges(index) & coords(:,1) <= edges(index + 1) & ...
%             coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
%     end
    inCurrCellI = find(coords(:,1) >= edges(index) & coords(:,1) <= edges(index + 1) & ...
        coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
    isAny = ~isempty(inCurrCellI);

% =========================================================================
% FIND INDICES TO COORDINATES WITHIN A LAYER IN THE Z DIRECTION
% --------------------------
function [inCurrLayerI, isAny] = findDataInLayer(coords, edges, index, xRange, yRange)
% SUPERCEEDED 21 Oct 2007: If data lay on a mesh cell boundary I used to
% apply the data constraint to only 1 cell. But really it applied just as
% well to both cells adjacent to the boundary, so lets apply it to both.
%     if(index < (length(edges) - 1))
%         inCurrLayerI = find(coords(:,3) > edges(index + 1) & coords(:,3) <= edges(index) & ...
%             coords(:,1) >= xRange(1) & coords(:,1) <= xRange(2) & ...
%             coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
%     else
%         inCurrLayerI = find(coords(:,3) >= edges(index + 1) & coords(:,3) <= edges(index) & ...
%             coords(:,1) >= xRange(1) & coords(:,1) <= xRange(2) & ...
%             coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
%     end
    inCurrLayerI = find(coords(:,3) >= edges(index + 1) & coords(:,3) <= edges(index) & ...
        coords(:,1) >= xRange(1) & coords(:,1) <= xRange(2) & ...
        coords(:,2) >= yRange(1) & coords(:,2) <= yRange(2));
    isAny = ~isempty(inCurrLayerI);

% function [ellipsoidBuffer] = defineEllipsoid()
%     % Define default dialog box options
%     dlgOptions.Resize='on';
%     dlgOptions.WindowStyle='normal';
%     dlgOptions.Interpreter='tex';
% 
%     if(exist('bmEllipsoid.mat','file') == 2)
%         load bmEllipsoid.mat
%     else
%         orientation_defaults = {'0';'0';'0'};
%         axes_defaults = {'0.5';'0.2'};
%     end
% 
%     % -------------
%     % NOTE ON CONVENTIONS
%     % Dip of plane is degrees below horizon
%     % Strike of plane is degrees from north defined such that the diplane dips to
%     %   the right when viewed along strike. For example: 010/45E = 010/45 but
%     %   010/45W = 190/45
%     % Pitch (= rake) is the degrees below horizontal, lying within the dip
%     %   plane, measured from the strike azimuth, of the primary ellipsoid
%     %   axis. This is the same as a lineation within the plane.
%     % Trend is the azimuth of the pitch lineation, as degrees from north.
%     % Plunge is the degrees below horizontal, lying within the lineation trend
%     %   plane of the primary ellipsoid axis
% 
%     inputdlg_title = 'Get orientations';
%     inputdlg_prompts = {'Strike (0-360 degrees from North):';...
%         'Dip (0-90 degrees):';...
%         'Pitch (0-180 degrees below strike vector):'};
%     values = inputdlg(inputdlg_prompts,inputdlg_title,1,orientation_defaults,dlgOptions);
%     if isempty(values)
%         error('User cancelled.')
%     end
% 
%     orientation_defaults = values;
%     save bmEllipsoid.mat orientation_defaults axes_defaults
%     
%     strike = str2double(values{1});
%     dip = str2double(values{2});
%     pitch = str2double(values{3});
%     str = sprintf('Strike = %.2f\tDip = %.2f\tPitch = %.2f', strike, dip, pitch);
%     disp(str)
% 
%     % Calculate dip direction (0-360 deg) of the plane
%     if strike < 270.0
%         dipDir = strike + 90.0;
%     else
%         dipDir = strike - 270.0;
%     end    
% 
%     % Calculate plunge (0-90 deg) of the primary ellipsoid axis
%     plunge = asind(sind(dip) .* sind(pitch));
%     % Calculate trend (0-360 deg) of the primary ellipsoid axis and adjust
%     % for high angle wrap-around
%     trend = strike + acosd(cosd(pitch) ./ cosd(plunge));
%     if trend > 360
%         trend = trend - 360.0;
%     end
%     str = sprintf('Trend = %.2f\tPlunge = %.2f\tDipDir = %.2f', trend, plunge, dipDir);
%     disp(str)
% 
%     % -------------
%     % Axes lengths are defined as proportions (0-1) of the primary axis length.
%     % The primary axis length is defined by the buffer distance for the
%     % appropriate data type. A sphere would have proportions of 1 for all
%     % axes.
%     inputdlg_title = 'Get axis lengths';
%     inputdlg_prompts = {'Intermediate axis (in dip plane) (as proportion of major axis length: 0-1):';...
%         'Minor axis (perpendicular to dip plane) (as proportion of major axis length: 0-1):'};
%     values = inputdlg(inputdlg_prompts,inputdlg_title,1,axes_defaults,dlgOptions);
%     if isempty(values)
%         error('User cancelled.')
%     end
% 
%     axes_defaults = values;
%     save bmEllipsoid.mat axes_defaults -append
% 
%     ellipsoidBuffer.aLengthMajorAxis = 1.0;
%     ellipsoidBuffer.bLengthInterAxis = str2double(values{1});
%     ellipsoidBuffer.cLengthMinorAxis = str2double(values{2});
% 
%     % Formula from de Kemp, Schetselaar, and Sprague (Computers & Geosciences
%     % 32, 2006, p. 52–63):
%     % The ‘surfboard’ symbol is defined by a major A,
%     % intermediate B and minor axis C. 
%     % Axes A and B lie within the strike and dip plane. Subordinate axis C
%     % is perpendicular to the strike-dip plane. Axis A is defined as the
%     % lineation defined by the pitch within the plane. Axis B is
%     % perpendicular to the pitch, lying within the plane.
%     % The orientation and
%     % length of these vectors are computed from the structural
%     % measurements as follows.
%     % NOTE: the matrix access notation used throughout this code is in the
%     % form (Z,X,Y), so to be consistent here, the ordering of the
%     % components has been changed from (X,Y,Z) to (Z,X,Y).
%     A = [-sind(plunge);
%          cosd(plunge) .* sind(trend);
%          cosd(plunge) .* cosd(trend)];
%     C = [cosd(dip);
%          sind(dip) .* sind(dipDir);
%          sind(dip) .* cosd(dipDir)];
% 
%     % Calculate the scaled components, and calculate the B axis which lies
%     % orthogonal to the A-C plane
%     aMajorAxis = ellipsoidBuffer.aLengthMajorAxis .* A;
%     bInterAxis = ellipsoidBuffer.bLengthInterAxis .* cross(A, C);
%     cMinorAxis = ellipsoidBuffer.cLengthMinorAxis .* C;
% 
%     % To determine whether a cell is within the ellipsoidal buffer the
%     % vector from the data cell to the buffer cell (Z-X-Y axes) has to be rotated into
%     % the ellipsoid frame of reference defined by the A-B-C axes. This
%     % transformation is done by calculating the rotation matrix from the
%     % two known coordinate system axes. The mapping rotates a vector from
%     % cartesian Z-X-Y space to the ellipsoid reference frame (B-C-A). The ellipsoid's main 
%     % A axis is rotated to Y'; ellipsoid axis B rotates to the Z' axis;
%     % ellipsoid axis C rotates to the X' axis.
%     
%     % Define the axes of the ellipsoid frame of reference, and scale them
%     % as defined by the axes lengths
%     ellipsoidAxes_in_ellipsoidSpace = [ellipsoidBuffer.bLengthInterAxis 0 0;
%                                        0 ellipsoidBuffer.cLengthMinorAxis 0;
%                                        0 0 ellipsoidBuffer.aLengthMajorAxis];
%     % Define the axes of the ellipsoid in cartesian space
%     ellipsoidBuffer.ellipsoidAxes_in_cartesianSpace = [bInterAxis, cMinorAxis, aMajorAxis];
% 
%     % Calculate the rotation matrix. X = B / A solves for X in XA = B and
%     % is equivalent to X = B * inv(A)
%     ellipsoidBuffer.rotationMatrix = ellipsoidAxes_in_ellipsoidSpace / ellipsoidBuffer.ellipsoidAxes_in_cartesianSpace;

% function [] = plotCellPointContents(pointsProps, drilling.geologyRef, drillingLogsCropGeology, nLogs, bestLb, bestUb, allMeasurements, allMeasurementsCodes, pointAssignmentMethod)
%     codes = unique(drillingLogsCropGeology);
%     nCodes = length(codes);
% 
%     pointsPropsMean = mean(pointsProps);
% 
%     figure
%     % Summary plot
%     vals = pointsProps;
%     dx = 2 * iqr(vals) * (length(vals) ^ (-1/3));
%     centres = min(vals):dx:max(vals);
%     if numel(centres) < 10
%         centres = linspace(2.15, 4.85, 20);
%     end
%     [np, x] = hist(vals,centres);
%     [ng, x] = hist(drilling.geologyRef,centres);
%     counts = sum([np; ng]);
%     v = [2, 5, 0, 1.05 .* max(counts)];
% 
%     subplot(nCodes + 2, 1, 1)
%     fill([bestLb; bestLb; bestUb; bestUb], [v(3); v(4); v(4); v(3)],rgb('grey'),'edgecolor','none','facealpha',0.2)
%     hold on;
%     colormap([rgb('black'); [0.6 0.6 0.6]]);
%     bar(x, [np; ng]', 1, 'stack','edgecolor','k');
%     axis(v)
% 
%     newRef = mean([pointsProps; mean(drilling.geologyRef)]);
%     plot([newRef; newRef], [v(3); v(4)],'k-','linewidth',2)
% 
%     newRef = mean([pointsProps; drilling.geologyRef]);
%     plot([newRef; newRef], [v(3); v(4)],'k--','linewidth',2)
% 
%     newRef = mean([pointsPropsMean; mean(drilling.geologyRef)]);
%     plot([newRef; newRef], [v(3); v(4)],'k-.','linewidth',2)
% 
%     newRef = mean([pointsPropsMean; drilling.geologyRef]);
%     plot([newRef; newRef], [v(3); v(4)],'k-','linewidth',2)
% %     plot([newRef; newRef], [v(3); v(4)],'color',rgb('blue'),'linestyle','-','marker','none','linewidth',2)
% 
%     set(gca,'xminortick','on','yminortick','on')
%     set(gca,'xticklabel',[])
%     box on;
%     set(gca,'layer','top');
%     disp(sprintf('%d measurements & %d geology observations on %d different units; Method %d', length(vals), nLogs, nCodes, pointAssignmentMethod));
% %     title(str);
% 
%     % Measurements plot
%     subplot(nCodes + 2, 1, 2)
%     [n, x] = hist(vals,centres);
%     v = [2, 5, 0, 1.05 .* max(n)];
%     fill([bestLb; bestLb; bestUb; bestUb], [v(3); v(4); v(4); v(3)],rgb('grey'),'edgecolor','none','facealpha',0.2)
%     hold on;
%     h = bar(x, n, 1);
%     set(h,'facecolor','k');
%     axis(v)
% 
%     currMean = mean(vals);
%     plot([currMean; currMean], [v(3); v(4)],'k-','linewidth',2);
%     
%     set(gca,'xminortick','on','yminortick','on')
%     set(gca,'xticklabel',[])
%     disp(sprintf('%d property measurements', length(vals)));
% %     text(0.99 * v(2), 0.93 * v(4), str, 'horizontalalignment','right','verticalalignment','top');
%     box on;
%     set(gca,'layer','top');
%     
%     % Sort geology codes
%     obsCount = zeros(nCodes,1);
%     for i = 1:nCodes
%         obsCount(i) = nnz(strcmp(drillingLogsCropGeology, codes(i)));
%     end
%     [obsCountSorted, sortIndexes] = sort(obsCount,'descend');
%     codesSorted = codes(sortIndexes);
%     
%     % geology plots
%     for i = 1:nCodes,
%         subplot(nCodes + 2, 1, i + 2)
%         vals = allMeasurements(strcmp(allMeasurementsCodes,codesSorted{i})).vals;
%         dx = 2 * iqr(vals) * (length(vals) ^ (-1/3));
%         centres = min(vals):dx:max(vals);
%         if numel(centres) < 10
%             centres = linspace(2.15, 4.85, 20);
%         end
%         [n, x] = hist(vals,centres);
%         v = [2, 5, 0, 1.05 .* max(n)];
%         fill([bestLb; bestLb; bestUb; bestUb], [v(3); v(4); v(4); v(3)],rgb('grey'),'edgecolor','none','facealpha',0.2);
%         hold on;
%         h = bar(x, n, 1);
%         set(h,'facecolor',[0.6 0.6 0.6]);
%         axis(v);
% 
%         currMean = mean(vals);
%         plot([currMean; currMean], [v(3); v(4)],'k-','linewidth',2);
% 
%         set(gca,'xminortick','on','yminortick','on')
%         if i < nCodes,
%             set(gca,'xticklabel',[])
%         else
%             xlabel('Densities (g/cm^3)');
%         end
%         disp(sprintf('%d observations of %s', obsCountSorted(i), codesSorted{i}));
%         disp(sprintf('(properties for %s estimated from %d measurements elsewhere)', codesSorted{i}, length(vals)));
% %         text(0.99 * v(2), 0.93 * v(4), {str1;str2}, 'horizontalalignment','right','verticalalignment','top');
%         box on;
%         set(gca,'layer','top');
%     end
%     disp(' ');
%     subplotspace('vertical',-15);
