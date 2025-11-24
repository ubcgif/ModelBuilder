function [drillingSampleCoordsValid, drillingSampleValuesValid] = getDrillingSampleProperties(drillholes, drillingData, interval, datatype)
% GETDRILLINGSAMPLEPROPERTIES Extract property or geology observations.
% 
% Extracts property or geology observations from input structures by
% resampling the drill holes at a user specified interval.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

delete(statusbar);

% =========================================================================
% CHECK INPUTS
% -------------------------
nIn = nargin;

% if nIn < 3,
%     error('MATLAB:GETDRILLINGSAMPLEPROPERTIES:TooFewArguments', 'Requires at least 3 arguments.');
% elseif nIn > 4,
%     error('MATLAB:GETDRILLINGSAMPLEPROPERTIES:TooManyArguments', 'Requires at most 4 arguments.');
% elseif isempty(drillingData) || isempty(interval)
%     error('MATLAB:GETDRILLINGSAMPLEPROPERTIES:DataUndefined', 'Drilling data is not available or was not fully defined.');
% end

if (nIn == 4 && strcmpi(datatype, 'geology'))
    doGeology = 1;
else
    doGeology = 0;
end

% =========================================================================
% GET DENSITY SAMPLE LOCATIONS
% -------------------------
NDV = -1e6;

% Get list of available drill hole data IDs
drillholeList = [drillholes.holeId]';
% Get list of sampled drill hole IDs
sampledHoles = unique(drillingData.holeId);

% For preallocation, estimate the maximum number of sample locations required 
totalLength = sum([drillholes.length]);
maxNumSamps = ceil(totalLength / (0.9 * interval));
drillingSampleCoords = NDV .* ones(maxNumSamps,3);
if doGeology
    drillingSampleValues = cell(maxNumSamps,1);
else
    drillingSampleValues = zeros(maxNumSamps,1);
end
currDrillingSampleI = 1;
ignoredHoles = 0;

Nholes = length(sampledHoles);
if doGeology
    writeLog('Extracting geology codes from %d logged drill holes...\n', Nholes);
    currStatusBar = statusbar('Extracting geology...');
else
    writeLog('Extracting property measurements from %d sampled drill holes...\n', Nholes);
    currStatusBar = statusbar('Extracting properties...');
end

% Loop for each sampled hole
for i = 1:length(sampledHoles)
    currStatusBar = statusbar(i/Nholes,currStatusBar);

    % Find the drillhole trace for the current sampled hole
    currHoleI = find(strcmp(drillholeList, sampledHoles(i)));
    if isempty(currHoleI)
        ignoredHoles = ignoredHoles + 1;
    else        
        % Find all sample intervals on the current hole
        currHoleZonesI = find(strcmp(drillingData.holeId, sampledHoles(i)));
        
        % Fix any problems with this hole's data. This includes: Duplicate
        % intervals, overlapping intervals
        if doGeology
            currHoleData = fixHole(drillingData.depthFrom(currHoleZonesI), drillingData.depthTo(currHoleZonesI), drillingData.geologyCodes(currHoleZonesI));
            currHoleValues = currHoleData.geology;
        else
            currHoleData = fixHole(drillingData.depthFrom(currHoleZonesI), drillingData.depthTo(currHoleZonesI), drillingData.property(currHoleZonesI));
            currHoleValues = currHoleData.property;
        end

        for j = 1:length(currHoleValues)
            % For each sample interval, find the resample points within that
            % interval.
            if(currHoleData.depthTo(j) < drillholes(currHoleI).length)
                % General case
                currSamplesI = drillholes(currHoleI).sampDepths >= currHoleData.depthFrom(j) & drillholes(currHoleI).sampDepths < currHoleData.depthTo(j);
            else
                % Handle the special case where the end of the sample interval
                % is the end of the hole.
                currSamplesI = drillholes(currHoleI).sampDepths >= currHoleData.depthFrom(j) & drillholes(currHoleI).sampDepths <= currHoleData.depthTo(j);
            end

            % If any samples lie on the interval, extract their coordinates and
            % properties
            if any(currSamplesI)
                % Extract coordinates
                currSamplesCoords = drillholes(currHoleI).sampCoords(currSamplesI,:);
                % Calculate last index for storage
                endSampleI = currDrillingSampleI + length(currSamplesCoords(:,1)) - 1;
                % Store the coordinates
                drillingSampleCoords(currDrillingSampleI:endSampleI,:) = currSamplesCoords;
                % Store the property
                drillingSampleValues(currDrillingSampleI:endSampleI) = currHoleValues(j);
                % Increment the storage counter
                currDrillingSampleI = endSampleI + 1;
            end
        end
    end
end
delete(statusbar);

if doGeology
    writeLog('  %d logged holes had no collar and/or survey information, or were outside the mesh, and were skipped.\n', ignoredHoles);
else
    writeLog('  %d sampled holes had no collar and/or survey information, or were outside the mesh, and were skipped.\n', ignoredHoles);
end

% Remove unused entries
valid = logical(drillingSampleCoords(:,1) > NDV);
drillingSampleCoordsValid = drillingSampleCoords(valid,:);
drillingSampleValuesValid = drillingSampleValues(valid);

