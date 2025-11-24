function [sampleDataCrop, drillingMeasurementsCrop, drillingLogsCrop, validCells, doPaint] = paintModelUtil_cropData(mesh, doPaint, doProperty, crop, drillingData, sampleData)
% PAINTMODELUTIL_CROPDATA Low-level routine for cropping data to desired volume.
% 
% Uses information stored in the crop structure to calculate required cell
% ranges that have to be populated in the PaintModel routine.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global LINE

% =========================================================================
% CALCULATE CROPPING RANGES
% --------------------------
% Find all layers within the valid region
validCells.iZ = find(mesh.centersZ >= crop.minZ & mesh.centersZ <= crop.maxZ);
validCells.nZ = length(validCells.iZ);
if ~crop.flags.withBowl
    % If not using the bowl, then find all the valid cells in the X and Y
    % directions too. Otherwise this is done for each layer within the
    % loops
    validCells.iY = find(mesh.centersY >= crop.minY & mesh.centersY <= crop.maxY);
    validCells.nY = length(validCells.iY);
    validCells.iX = find(mesh.centersX >= crop.minX & mesh.centersX <= crop.maxX);
    validCells.nX = length(validCells.iX);
    validCells.xRange = [crop.minX crop.maxX];
    validCells.yRange = [crop.minY crop.maxY];
    zRange = [crop.minZ crop.maxZ];
else
    % This section is repeated in the loops for each layer, but are done
    % here first to enable cropping of the data
    validCells.iY = find(mesh.centersY >= crop.minY(validCells.iZ(1)) & mesh.centersY <= crop.maxY(validCells.iZ(1)));
    validCells.nY = length(validCells.iY);
    validCells.iX = find(mesh.centersX >= crop.minX(validCells.iZ(1)) & mesh.centersX <= crop.maxX(validCells.iZ(1)));
    validCells.nX = length(validCells.iX);
    validCells.xRange = [min(crop.minX) max(crop.maxX)];
    validCells.yRange = [min(crop.minY) max(crop.maxY)];
    zRange = [min(crop.minZ) max(crop.maxZ)];
end

% =========================================================================
% CROP DATA
% -------------------------
% Extract only those drilling and surface sample data within the minimum
% required area. This is purely to save memory and to try to speed the
% process by removing extraneous data. This is not necassary for maps
% because the map data is calculated only on the supplied mesh. If no data
% need to be kept then turn off the paint routine for that data.
writeLog('\n%s\nIDENTIFYING DATA WITHIN THE MESH\n', LINE);

if doPaint.surfaceSamples
    lToKeep = sampleData.coords(:,1) >= validCells.xRange(1) & sampleData.coords(:,1) <= validCells.xRange(2) & ...
        sampleData.coords(:,2) >= validCells.yRange(1) & sampleData.coords(:,2) <= validCells.yRange(2) & ...
        sampleData.coords(:,3) >= zRange(1) & sampleData.coords(:,3) <= zRange(2);
    sampleDataCrop.coords = sampleData.coords(lToKeep,1:3);
    sampleDataCrop.property = sampleData.property(lToKeep);
    nToKeep = nnz(lToKeep);
    if nToKeep > 0
        writeLog('%d (%.2f%%) of surface sample measurement resample points kept.', nToKeep, 100 * nToKeep / length(sampleData.property));
    else
        writeLog('No surface sample measurement resample points kept.');
        doPaint.surfaceSamples = 0;
    end
else
    sampleDataCrop = [];
end

if doPaint.drillingSamples
    lToKeep = drillingData.props.coords(:,1) >= validCells.xRange(1) & drillingData.props.coords(:,1) <= validCells.xRange(2) & ...
        drillingData.props.coords(:,2) >= validCells.yRange(1) & drillingData.props.coords(:,2) <= validCells.yRange(2) & ...
        drillingData.props.coords(:,3) >= zRange(1) & drillingData.props.coords(:,3) <= zRange(2);
    drillingMeasurementsCrop.coords = drillingData.props.coords(lToKeep,1:3);
    drillingMeasurementsCrop.property = drillingData.props.property(lToKeep);
    nToKeep = nnz(lToKeep);
    if nToKeep > 0
        writeLog('%d (%.2f%%) of drilling sample measurement resample points kept.', nToKeep, 100 * nToKeep / length(drillingData.props.property));
    else
        writeLog('No drilling sample measurement resample points kept.');
        doPaint.drillingSamples = 0;
    end
else
    drillingMeasurementsCrop = [];
end

if doPaint.drillingLogs
    lToKeep = drillingData.geology.coords(:,1) >= validCells.xRange(1) & drillingData.geology.coords(:,1) <= validCells.xRange(2) & ...
        drillingData.geology.coords(:,2) >= validCells.yRange(1) & drillingData.geology.coords(:,2) <= validCells.yRange(2) & ...
        drillingData.geology.coords(:,3) >= zRange(1) & drillingData.geology.coords(:,3) <= zRange(2);
    drillingLogsCrop.coords = drillingData.geology.coords(lToKeep,1:3);
    drillingLogsCrop.geology = drillingData.geology.codes(lToKeep);
    if doProperty.modelTypes.ref
        drillingLogsCrop.ref = drillingData.geology.ref(lToKeep);
    else
        drillingLogsCrop.ref = nan(nnz(lToKeep),1);
    end
    if doProperty.modelTypes.bounds
        drillingLogsCrop.lb = drillingData.geology.lb(lToKeep);
        drillingLogsCrop.ub = drillingData.geology.ub(lToKeep);
    else
        drillingLogsCrop.lb = nan(nnz(lToKeep),1);
        drillingLogsCrop.ub = nan(nnz(lToKeep),1);
    end
    nToKeep = nnz(lToKeep);
    if nToKeep > 0
        writeLog('%d (%.2f%%) of drilling log resample points kept.\n', nToKeep, 100 * nToKeep / length(drillingData.geology.coords(:,1)));
    else
        writeLog('No drilling log resample points kept.\n');
        doPaint.drillingLogs = 0;
    end
else
    drillingLogsCrop = [];
end

