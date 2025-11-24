function [ok, MB_state, rawAggregateProperties, drilling] = calculateAggregateProperties(doProperty, MB_state, drilling)
% CALCULATEAGGREGATEPROPERTIES Create the physical property database.
%
% Cycles through the available physical property information (drilling,
% surfaces samples, and translation table), to assigned properties to all
% recorded geology labels by matching the measurement positions to the geology observations.
% Then calculates property estimates for all
% codes. All estimates for each label are stored in a MATLAB file for
% future use.
% 
% Since the function has to load the drilling geology logs and property
% measurements (if used), it stores them for future use in populating the
% model. If they aren't loaded here, then they are loaded the same way
% later.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Track position in log file
global LINE
ok = true;

% =========================================================================
% GET OPTIONS
% -------------------------
% Hardwire confidence interval percentages for 1, 2, 3, and 4 sigma. This
% is used for calculating bounds from physical property measurements
P_VALS_TWO_TAIL = [0.682689492137086; 0.954499736103642; 0.997300203936740; 0.999936657516334];

% Used to avoid log(0)
NEAR_ZERO_VALUE = 1E-7;

% Threshold identifying extreme property variance. Equates to a standard
% deviation of log10 values greater than 1 decade.
% VARIANCE_THRESHOLD = (log(10)) ^ 2;

% No data value for property estimates
rawAggregateProperties.NDV = -1000;

% Clear any existing statusbars (usually from a crash)
delete(statusbar);

% =========================================================================
% DEFINE WHICH PROPERTY ESTIMATE TYPES TO USE
% -------------------------
% Identify data sources for property estimates.
% VARIABLES:
%   Flags
%       estimateDataTypes.flags.doSamples - use surface sample data
%       estimateDataTypes.flags.doDrilling - use drilling data
%       estimateDataTypes.flags.doTranslation - use translation table to link different property labels/names/codes
%   Files
%       estimateDataTypes.files.samplefile - source surface sample data file name
%       estimateDataTypes.files.drilling.geologyfile - source drilling geology data file name
%       estimateDataTypes.files.drilling.propertyfile - source drilling property data file name
%       estimateDataTypes.files.translationfile - translation table filename

% =========================================================================
% LOAD TRANSLATION TABLE (BUT DO NOT PARSE IT YET)
% -------------------------
if doProperty.estimates.dataTypeFlags.doTranslation,
    writeLog('\n%s\nCALCULATED PROPERTIES: GEOLOGY LABEL TRANSLATION TABLE:\n', LINE);
    fid = fopen(doProperty.estimates.dataTypeFiles.translationfile,'r');
    C = textscan(fid, '%s%s','delimiter','\t\n','headerlines',1,'multipleDelimsAsOne',1);
    fclose(fid);
    
    % Target property labels
    targetLabels = C{1};
    % Lists of property labels that should be linked to each target label
    rawGeologyCodes = C{2};
    
    if ~isempty(rawGeologyCodes) && any(~cellfun(@isempty, strfind(rawGeologyCodes,'"')))
        button = questdlg('It appears that the translation file was exported from Microsoft Excel and contains quotation marks ("") around the text entries. Remove all " symbols?', 'File format warning', 'Yes', 'No', 'Cancel','Yes');
    else
        button = 'No';
    end
    
    if strcmp(button, 'Cancel')
        writeLog('Geology label translation CANCELLED.\n');
        targetLabels = [];
    else
        % Write stats to screen & logfile:
        writeLog('%d labels read from: %s\n', length(targetLabels), doProperty.estimates.dataTypeFiles.translationfile);

        if strcmp(button, 'Yes')
            rawGeologyCodes = strrep(rawGeologyCodes,'"','');
            writeLog('  Microsoft Excel formatting removed.\n');
        end
    end
else
    targetLabels = [];
end    

% =========================================================================
% READ GEOLOGY AND PROPERTY LOGS
% -------------------------
% Get drilling data
% VARIABLES:
%   Drilling general info
%       drilling.interval - distance (in m) between resample points down drill holes
%   Drilling geology data
%       drilling.geology.holeId - vector of drill hole identifiers
%       drilling.geology.depthFrom - vector of down hole depths of the top of each interval
%       drilling.geology.depthTo - vector of down hole depths of the bottom of each interval
%       drilling.geology.geologyCodes - vector of geology labels encountered in each interval (1 per interval).
%   Drilling property data
%       drilling.props.holeId - vector of drill hole identifiers
%       drilling.props.depthFrom - vector of down hole depths of the top of each interval
%       drilling.props.depthTo - vector of down hole depths of the bottom of each interval
%       drilling.props.property - vector of property measurements (converted into appropriate units)
% drilling.interval = str2double(MB_state.propEstimates.sources.drillingInterval);
if doProperty.estimates.dataTypeFlags.doDrilling
    writeLog('\n%s\nCALCULATED PROPERTIES: DRILLING GEOLOGY LOGS:\n', LINE);
    [ok, MB_state, drilling.geology] = readDrillingGeologyLogs1(MB_state, doProperty.estimates.dataTypeFiles.drilling.geologyfile, drilling.interval);
    if ~ok
        return;
    end
    
    writeLog('\n%s\nCALCULATED PROPERTIES: DRILLING PROPERTY LOGS:\n', LINE);
    [ok, MB_state, drilling.props] = readDrillingProperties1(MB_state, doProperty.estimates.dataTypeFiles.drilling.propertyfile, drilling.interval, doProperty);
    if ~ok
        return
    end
    %     drilling.interval = MB_state.propEstimates.sources.drillingInterval;
else
    % No drilling, so store empty matrices. Note that drilling.geology.geologyCodes is set
    % to empty because it is used later to obtain a list of all unique
    % geology codes. drilling.geology is set to empty just before the end of the
    % function if necassary.
    drilling.geology.geologyCodes = [];
    drilling.props = [];
%     drilling.interval = [];
end

% =========================================================================
% READ SURFACE SAMPLE DATA
% -------------------------
% Get sample data
% VARIABLES:
%   Surface sample data
%       samples.geologyCodes - vector of drill hole identifiers
%       samples.properties - vector of down hole depths of the top of each interval
if doProperty.estimates.dataTypeFlags.doSamples
    writeLog('\n%s\nCALCULATED PROPERTIES: SURFACE SAMPLE PROPERTY MEASUREMENTS:\n', LINE);

    % Check file exists
    if(~exist(doProperty.estimates.dataTypeFiles.samplefile, 'file') == 2),
        [samplefilename,samplepathname] = uigetfile({'*.txt','*.csv'},'Select geology log file');
        if(isequal(samplefilename,0))
            error('  Cancelled by user.');
        end
        doProperty.estimates.dataTypeFiles.samplefile = fullfile(samplepathname, samplefilename);
    else
        [samplepathname, samplefilename, ext] = fileparts(doProperty.estimates.dataTypeFiles.samplefile);
        samplefilename = [samplefilename ext];
    end

%     writeLog('Read surface samples property file...');
    fid = fopen(doProperty.estimates.dataTypeFiles.samplefile,'rt');
    C = textscan(fid, '%s%f','delimiter','\t\b','headerlines',1);
    fclose(fid);
    
    samples.geologyCodes = C{1};
    % Convert properties if required
    samples.properties = C{2} .* doProperty.definition.conversionFactor;

    % Write stats to screen & logfile:
    writeLog('%d surface sample measurements read from: %s\n', length(samples.geologyCodes), fullfile(samplepathname,samplefilename));
else
    samples.geologyCodes = [];
    samples.properties = [];
end
    
% =========================================================================
% PREALLOCATING MEMORY
% -------------------------
writeLog('\n%s\nCREATING PROPERTY ESTIMATE DATABASE:\n', LINE);
uniqueGeologyCodes = unique([drilling.geology.geologyCodes; samples.geologyCodes; targetLabels]);
nCodes = length(uniqueGeologyCodes);
% Write stats to screen & logfile:
writeLog('%d unique geology codes identified.', nCodes);

% Estimate the maximum amount of storage needed and preallocate
if isempty(drilling.props)
    numDrillProps = 0;
else
    numDrillProps = length(drilling.props.property);
end
if isempty(samples.properties)
    numSampProps = 0;
else
    numSampProps = length(samples.properties);
end
N_PROPS_MAX = 30 * ceil(numDrillProps + numSampProps + length(targetLabels));
iGeologyPropertiesCodeIndex = zeros(N_PROPS_MAX,1);
xGeologyPropertiesProp = zeros(N_PROPS_MAX,1);
xGeologyPropertiesCodes = cell(N_PROPS_MAX,1);
iCurrPosition = 0;
iEndPosition = 0;

% =========================================================================
% MATCH DRILLING PROPERTIES TO GEOLOGY LOGS
% -------------------------
if doProperty.estimates.dataTypeFlags.doDrilling
    writeLog('\nMatching drilling property measurements to geology codes...');
    % Find all hole IDs with property measurements
    uniquePropertyHoleIds = unique(drilling.props.holeId);
    writeLog('  %d holes have property measurements.', length(uniquePropertyHoleIds));

    % Find all hole IDs with geology logs
    uniqueGeologyHoleIds = unique(drilling.geology.holeId);
    writeLog('  %d holes have geology observations.', length(uniqueGeologyHoleIds));

    % Find all hole IDs with BOTH property measurements AND geology logs
    holeList = intersect(uniquePropertyHoleIds, uniqueGeologyHoleIds);
    nHoles = length(holeList);
    writeLog('  %d holes have both geology and properties.', nHoles);
    
    % Find all hole IDs with property measurements but no geology logs -
    % these are wasted measurements
    unknownHoleList = setdiff(uniquePropertyHoleIds, uniqueGeologyHoleIds);
    writeLog('  %d holes with properties have no geology information and will be skipped.', length(unknownHoleList));

    currStatusBar = statusbar('Extracting drilling properties...');
    % Loop through each hole
    for i = 1:nHoles,
        currStatusBar = statusbar((i-1)/nHoles,currStatusBar);
        
        % Get the current hole's geology logs
        lGeolHole = strcmp(holeList(i), drilling.geology.holeId);
        % Get the current hole's property measurements
        lPropHole = strcmp(holeList(i), drilling.props.holeId);

        % Fix any problems with this hole's data. This includes: Duplicate
        % intervals, overlapping intervals
        currHoleGeology = fixHole(drilling.geology.depthFrom(lGeolHole), drilling.geology.depthTo(lGeolHole), drilling.geology.geologyCodes(lGeolHole));
        currHoleProperty = fixHole(drilling.props.depthFrom(lPropHole), drilling.props.depthTo(lPropHole), drilling.props.property(lPropHole));

        % Since geology intervals and property intervals are unlikely to
        % match, we need to break the intervals into their smallest common
        % intervals. This is the same process used in fixHoles to remove
        % overlapping entries.
        [currHoleGeologyAndPropertyMatchedIntervals] = matchIntervals(currHoleGeology, currHoleProperty);
        
        % Find all the geology codes for the current hole
        tempUniqueGeology = unique(currHoleGeologyAndPropertyMatchedIntervals.geology);
        lHasGeology = ~cellfun(@isempty,tempUniqueGeology);
        currHoleUniqueGeology = tempUniqueGeology(lHasGeology);
        
        % Loop through all unique geology codes in the current drill hole
        for j = 1:length(currHoleUniqueGeology)
            % Find the storage index associated with the current geology
            % code
            iCodeIndex = find(strcmp(currHoleUniqueGeology(j), uniqueGeologyCodes));
            % Find all intervals in the current hole with the current geology code
            lCurrCodeProps = strcmp(currHoleUniqueGeology(j), currHoleGeologyAndPropertyMatchedIntervals.geology);
            % Find number of matching intervals
            nCurr = nnz(lCurrCodeProps);
            
            % Calculate start and end storage positions
            iStartPosition = iCurrPosition + 1;
            iEndPosition = iCurrPosition + nCurr;
            
            % Store the index associated with the current geology code
            iGeologyPropertiesCodeIndex(iStartPosition:iEndPosition) = iCodeIndex;
            % Get the property measurements for the current hole
            currProperties = currHoleGeologyAndPropertyMatchedIntervals.property(lCurrCodeProps);
            % Replace any zero susceptibilities with a near-zero
            % susceptibility. Not needed now that we are just using the
            % mean properties and confidence intervals. This was only used
            % to prevent bad logs.
%             currProperties = max(currProperties, doProperty.definition.minCutoff);
            % Store the properties
            xGeologyPropertiesProp(iStartPosition:iEndPosition) = currProperties;
            xGeologyPropertiesCodes(iStartPosition:iEndPosition) = currHoleUniqueGeology(j);
            
            % Increment storage position index
            iCurrPosition = iEndPosition;
        end
    end
    delete(statusbar);
    withProps = intersect(1:nCodes, iGeologyPropertiesCodeIndex(1:iCurrPosition));
    nWithProps = length(withProps);
    writeLog('After processing drilling data, properties have been found for %d/%d geology codes.', nWithProps, nCodes);
end

% Now that we are finished with drilling.geology, we can set it to empty
if isempty(drilling.geology.geologyCodes)
    drilling.geology = [];
end

% =========================================================================
% MATCH SURFACE SAMPLE PROPERTIES TO GEOLOGY CODES
% -------------------------
if doProperty.estimates.dataTypeFlags.doSamples
    writeLog('\nMatching surface sample property measurements to geology codes...');
    currStatusBar = statusbar('Extracting surface properties...');
    % Get list of surface sample geology codes
    uniqueSampleCodes = unique(samples.geologyCodes);
    nSampCodes = length(uniqueSampleCodes);

    % Loop through all the unique surface sample geology codes
    for i = 1:nSampCodes,
        currStatusBar = statusbar((i-1)/nSampCodes,currStatusBar);
        
        % Find the current geology code
        iCodeIndex = find(strcmp(uniqueSampleCodes(i), uniqueGeologyCodes));
        % Find which sample codes match the current code
        lCurrCodeProps = strcmp(uniqueSampleCodes(i), samples.geologyCodes);
        nCurr = nnz(lCurrCodeProps);

        % Update the start and end storage positions
        iStartPosition = iCurrPosition + 1;
        iEndPosition = iCurrPosition + nCurr;

        % Store the index associated with the current code
        iGeologyPropertiesCodeIndex(iStartPosition:iEndPosition) = iCodeIndex;
        % Extract the property measurements for the current code
        currProperties = samples.properties(lCurrCodeProps);
        % Replace any zero susceptibilities with a near-zero
        % susceptibility. Not needed now that we are just using the
        % mean properties and confidence intervals. This was only used
        % to prevent bad logs.
%         if doProperty.sus
%             lZeros = currProperties <= 0.0;
%             currProperties(lZeros) = NON_ZERO_SUS;
%         end
        % Store the properties
        xGeologyPropertiesProp(iStartPosition:iEndPosition) = currProperties;
        xGeologyPropertiesCodes(iStartPosition:iEndPosition) = uniqueSampleCodes(i);

        % Increment storage position index
        iCurrPosition = iEndPosition;
    end
    delete(statusbar);
    withProps = intersect(1:nCodes, iGeologyPropertiesCodeIndex(1:iCurrPosition));
    nWithProps = length(withProps);
    writeLog('After processing surface sample data, properties have been found for %d/%d geology codes.', nWithProps, nCodes);
end
lastMeasurementIndex = iEndPosition;
    
% =========================================================================
% CALCULATE AGGREGATE STATISTICS FOR CODES WITH PROPERTY DATA
% -------------------------
% If a map is used which uses different rock codes or labels from the
% available drilling and sample data, then the map codes (targetLabels) must
% be translated into the same codes used for samples and drilling. This is
% done via a manually-defined lookup table that lists the map codes (which
% will be listed in 'Unknown units' when the map is populated with
% properties) and the associated sample/drilling codes for each. This table
% allows for wildcards using the % symbol after a smaple/drilling code. For
% instance FP% includes all of FPQ, FPFQ, FPQF, FP-. The routine looks
% through all available property data and extracts all those measurements
% associated with the current mapLabel and stores them. This allows
% aggregated properties to be calculated for each mapLabel.
if doProperty.estimates.dataTypeFlags.doTranslation
    writeLog('\nAssigning available property measurements to map labels based on translation table...');
    % Find all the geologyCodes that have some property data assigned to
    % them
    currIndices = (1:iCurrPosition)';
    iHasProps = unique(iGeologyPropertiesCodeIndex(1:iCurrPosition));
    useableGeologyCodes = uniqueGeologyCodes(iHasProps);
    
    currStatusBar = statusbar('Translating properties...');
    % Get the number of map labels that need to be linked to geology codes
    nLabels = length(targetLabels);

    % Loop through each map geology label
    for i = 1:nLabels
        currStatusBar = statusbar((i-1)/nLabels,currStatusBar);
        
        % Find the index of the current map label in the geologyCodes table
        iCodeIndex = find(strcmp(targetLabels(i), uniqueGeologyCodes));
        % Find all the listed codes that correspond to the current maplabel
        D = textscan(rawGeologyCodes{i},'%s','delimiter',',');
        currGeolCodes = D{1};

        % For each listed code...
        for j = 1:length(currGeolCodes),
            % See if the wildcard character is included
            iWildcard = strfind(currGeolCodes{j},'%');
            if isempty(iWildcard),
                % If the wildcard is not present, find the index of the
                % matching code
                iValidCodes = find(strcmp(currGeolCodes(j), useableGeologyCodes));
            else
                % If the wildcard is present, find all indices of all
                % matching codes
                iValidCodes = find(strncmp(currGeolCodes(j), useableGeologyCodes, iWildcard - 1));
            end

            % Loop through all the codes in the current translation list
            for k = 1:length(iValidCodes)
                % Find the indices for all geology codes that have properties
                % and match the current translation list
                lValidProps = iGeologyPropertiesCodeIndex(currIndices) == iHasProps(iValidCodes(k));
                nCurr = nnz(lValidProps);

                % Update storage positions
                iStartPosition = iCurrPosition + 1;
                iEndPosition = iCurrPosition + nCurr;

                % Check if storage is about to exceed limits and double the
                % storage space if necassary
                if iEndPosition > length(xGeologyPropertiesProp)
                    writeLog('  Expanding memory allocation...');
                    iGeologyPropertiesCodeIndex(2 .* iEndPosition) = 0;
                    xGeologyPropertiesProp(2 .* iEndPosition) = 0;
                    xGeologyPropertiesCodes(2 .* iEndPosition) = '';
                end

                % For the current map label, store all the associated
                % properties found using the translation table
                iGeologyPropertiesCodeIndex(iStartPosition:iEndPosition) = iCodeIndex;
                xGeologyPropertiesProp(iStartPosition:iEndPosition) = xGeologyPropertiesProp(currIndices(lValidProps));
                xGeologyPropertiesCodes(iStartPosition:iEndPosition) = targetLabels(i);
                
                % Update storage position
                iCurrPosition = iEndPosition;
            end
        end
    end
    delete(statusbar);
    withProps = intersect(1:nCodes, iGeologyPropertiesCodeIndex(1:iCurrPosition));
    nWithProps = length(withProps);
    writeLog('After processing the map label translation table, properties have been found for %d/%d geology codes.', nWithProps, nCodes);
end    

lastTranslationIndex = iEndPosition;

% =========================================================================
% CUSTOM CODE FOR TESTING AND FOR GEOSTATISTICAL ANALYSIS
% -------------------------
% Save matched geology codes and properties for histogram analysis
L = (1:iEndPosition)';
xGeologyPropertiesProp = xGeologyPropertiesProp(L);
xGeologyPropertiesCodes = xGeologyPropertiesCodes(L);
save geologyCodesSuscept.mat xGeologyPropertiesProp xGeologyPropertiesCodes

% =========================================================================
% CALCULATE PHYSICAL PROPERTY ESTIMATES FOR CODES WITH PROPERTY DATA
% -------------------------
% Find the indices for all codes that have properties
currIndices = (1:iCurrPosition)';
iHasProps = unique(iGeologyPropertiesCodeIndex(1:iCurrPosition));
nHasProps = length(iHasProps);

writeLog('\nCalculating aggregate property statistics for %d geology codes...\n', nHasProps);
currStatusBar = statusbar('Calculating aggregate statistics...');

% Assign field names. These operations are used to link readable text (95%
% Confidence Intervals) with actual fieldnames (CI_2sigma_LowerBound
% and CI_2sigma_UpperBound)
% Fieldnames for properties associated with reference properties
rawAggregateProperties.refProps = {'Mean';'Median'};
% Fieldnames for properties associated with bounds
rawAggregateProperties.lbProps = {'CI_1sigma_LowerBound';'CI_2sigma_LowerBound';'CI_3sigma_LowerBound';'Central_1sigma_lowerBound';'Central_2sigma_lowerBound';'Central_3sigma_lowerBound'};
rawAggregateProperties.ubProps = {'CI_1sigma_UpperBound';'CI_2sigma_UpperBound';'CI_3sigma_UpperBound';'Central_1sigma_upperBound';'Central_2sigma_upperBound';'Central_3sigma_upperBound'};
% Nice names for user display
rawAggregateProperties.boundsPropGroups = {'68% confidence interval of mean (-> 1 sigma)';
    '95% confidence interval of mean (-> 2 sigma)';
    '99.7% confidence interval of mean (-> 3 sigma)';
    'Central 68% of data (-> 1 sigma)';
    'Central 95% of data (-> 2 sigma)';
    'Central 99.7% of data (-> 3 sigma)'};
% Compute percentiles for 1, 2, 3, and 4 standard deviations
prctileList = 100 .* [(1 - P_VALS_TWO_TAIL)./2, P_VALS_TWO_TAIL + (1 - P_VALS_TWO_TAIL)./2]';

% generalStats are statistics that are not directly used by the Model
% Builder, but could be of interest to the user and are output in the
% property statistical summary.
generalStats.list = {'Minimum';'Maximum';'StandardDeviation';'LogMean';'LogStandardDeviation';'Skewness'};

% Assign memory.
% rawAggregateProperties are the values that will actually be available for
% assigning properties in the model
rawAggregateProperties.geologyCodes = uniqueGeologyCodes(iHasProps);
allMeasurementsCodes = uniqueGeologyCodes(iHasProps);
% Reference property value: only the mean is used because the linear
% superposition of potential fields means that the potential field response
% is due to the mean of all values in a cell (the sum of each volume
% element normalised by the volume of each element = the arithmatic mean). This is
% true for ANY probability distribution function (normal, skewed, bimodal,
% lognormal, etc.)
rawAggregateProperties.('Mean') = NaN(1,nHasProps);
rawAggregateProperties.('Median') = NaN(1,nHasProps);
rawAggregateProperties.('Stdev') = NaN(1,nHasProps);
% Bounds values: confidence intervals give the best estimate of the
% reliability of the mean
rawAggregateProperties.('CI_1sigma_LowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('CI_1sigma_UpperBound') = NaN(1,nHasProps);
rawAggregateProperties.('CI_2sigma_LowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('CI_2sigma_UpperBound') = NaN(1,nHasProps);
rawAggregateProperties.('CI_3sigma_LowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('CI_3sigma_UpperBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_1sigma_lowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_1sigma_upperBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_2sigma_lowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_2sigma_upperBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_3sigma_lowerBound') = NaN(1,nHasProps);
rawAggregateProperties.('Central_3sigma_upperBound') = NaN(1,nHasProps);

generalStats.('Minimum') = NaN(1,nHasProps);
generalStats.('Maximum') = NaN(1,nHasProps);
generalStats.('StandardDeviation') = NaN(1,nHasProps);
generalStats.('LogMean') = NaN(1,nHasProps);
generalStats.('LogStandardDeviation') = NaN(1,nHasProps);
generalStats.('Skewness') = NaN(1,nHasProps);

% Although we are aiming for integer sigma (1:4), these integer Z scores
% are only achieved for large (> 30) numbers of samples. To accomodate
% smaller numbers of samples (< 30), we use the probability values (Pvals) 
% to calculate t scores. As the number of samples increases towards 30, the t
% scores approach the desired interger Z scores. Matlab's tinv
% assumes one-tailed distributions, so we need to convert our
% two-tailed distribution P values to one-tailed P values.
% Extract exact p values
%         p = normcdf([-(1:4)' (1:4)']); 
%         PvalsTwoTail = p(:,2) - p(:,1);
% gives the same result, but we've hard-wired the result into P_VALS_TWO_TAIL
% for speed.
% Convert to one-tailed P values for Matlab
PvalsOneTail = P_VALS_TWO_TAIL + ((1 - P_VALS_TWO_TAIL) ./ 2);

nBounds = 0;
isNormalPDF = strcmpi(doProperty.definition.nameAbbrev, 'den');
extremeValues = NaN(2,1);
for i = 1:nHasProps,
    currStatusBar = statusbar((i-1)/nHasProps,currStatusBar);
    % Find all entries that match the valid codes
    lCurrProps = iGeologyPropertiesCodeIndex(currIndices) == iHasProps(i);
    vals = xGeologyPropertiesProp(lCurrProps);
    
    % Optional: prepare a separate database of values for each geology label for external histogram analysis
    allMeasurements(i,1).vals = vals;
    
    % =========================================================================
    % CUSTOM CODE FOR HANDLING REMANENT MAGNETISATION AS APPARENT SUSCEPTIBILITY
    % -------------------------
    % Fudge remanent magnetisation in UM based on VRM & Koenigsberger ratios
    % Currently a custom code, this has potential to be expanded into a
    % full function. The only actions required are:
    %  1 - devise a system of regular expressions for defining any set of
    %  geologicy codes
    %  2 - specify what susceptibility multiplicative factor is require for each set of
    %  geology codes. This factor is used to approximate the effective
    %  susceptibility (Mr + Mi).
%     if length({i}) >= 1 && length({i}) <= 4 && rawAggregateProperties.geologyCodes{i}(1) == 'U'
% ATTEMPT 1
%         if length({i}) == 4 && rawAggregateProperties.geologyCodes{i}(4) == 'L'
%             fact = 3.9;
%         else
%             fact = 2.6;
%         end
%         vals = vals .* fact;
% ATTEMPT 2
%         fact = 7;
%         vals = vals .* fact;
% ATTEMPT 3
%         if strncmp(rawAggregateProperties.geologyCodes{i}, 'UA', 2)
%             fact = 7.5;
%         elseif strncmp(rawAggregateProperties.geologyCodes{i}, 'UM', 2)
%             fact = 5.2;
%         else
%             fact = 2.0;
%         end
%         vals = vals .* fact;
% ATTEMPT 4 - BEST for PERSE
%         fact = 3.6;
%         vals = vals .* fact;
% ATTEMPT 5
%         fact = 8;
%         vals = vals .* fact;
%     end
    
    % Some working values for stats that will be used more than once 
    valsMean = mean(vals);
    valsStd = std(vals);
    valsN = length(vals);
    % For calculating the log property, we need to replace negative and
    % zero values with a near-zero value to avoid log(0)
    valsLog = log10(max(vals, NEAR_ZERO_VALUE));
    
    rawAggregateProperties.Number(i) = valsN;
    rawAggregateProperties.('Mean')(i) = valsMean; % assumes normal PDF. If lognormal, then this will be updated later
    if isNormalPDF
        rawAggregateProperties.('Stdev')(i) = valsStd; % assumes normal PDF. If lognormal, then this will be updated later
    else
        rawAggregateProperties.('Stdev')(i) = std(valsLog);
    end
    rawAggregateProperties.('Median')(i) = median(vals);
    generalStats.('LogMean')(i) = mean(valsLog);

    % Only need to proceed if there is sufficient samples and variance to
    % allow calculation of confidence intervals
    if valsN > 1 && valsStd > 0.0
        % Assign statistic score based on sample number. 
        % If there are >= 30 samples then we can use the integer Z-scores
        % to indicate the number of standard deviations of accuracy we
        % want. Otherwise we need to use the wider t-score approximation.
        if valsN >= 30
            statScores = (1:3)';
        else
            statScores = tinv(PvalsOneTail, valsN - 1);
        end
        
        % Choose confidence interval formula based on expected distribution:
        % normal (density) or lognormal (susceptibility)
        if isNormalPDF
            std_num = valsStd / sqrt(valsN);

            % Calculate confidence intervals using standard Z score or
            % modified t-score approach, depending on the number of
            % samples (defined in statScores).
            low = valsMean - (statScores .* std_num);
            high = valsMean + (statScores .* std_num);
        else
            % Use Cox's method to determine the confidence intervals for a
            % lognormal distribution.
            [rawAggregateProperties.('Mean')(i), low, high] = coxMean(vals, statScores);
        end
        
        % =================================================================
        % Superseeded, 13 Jan 2009: After evaluating and implementing new confidence
        % interval measures, this scheme has been revised.
        % ----------------------------
        % If there are >= 30 samples then we can use the integer Z-scores
        % to indicate the number of standard deviations of accuracy we
        % want. Otherwise we need to use the t-score approximation.
%         if valsN >= 30
%             statScores = (1:4)';
%             std_num = valsStd / sqrt(valsN);
%         else
%             statScores = tinv(PvalsOneTail, valsN - 1);
%             
%             % If we are dealing with lognormal or skewed data such as magnetic
%             % susceptibilities, chargeability, or conductivity, and we have a
%             % small number of samples, the central limit theorem doesn't
%             % apply and we will use the improved Median t test confidence interval
%             % estimator proposed by Shi & Golam Kibria (2007). This
%             % calculates the sample variability with respect to the sample
%             % median, rather than using the normal standard deviation.
%             if isNormalPDF
%                 std_num = valsStd / sqrt(valsN);
%             else
%                 medianDeviation = sqrt(sum((vals - median(vals)) .^ 2) ./ (valsN - 1));
%                 std_num = medianDeviation / sqrt(valsN);
%             end
%         end
        
        % Calculate confidence intervals
%         low = valsMean - (statScores .* std_num);
%         high = valsMean + (statScores .* std_num);
        % =================================================================

        % The confidence intervals calculated here will be true estimates of the
        % mean. However, an additional level of geological information is
        % available. We can estimate the approximate minimum and maximum property
        % values allowed based on geological principles. No matter how variable the
        % property estimate might be, it is still an estimate of an actual
        % measurement that has physical limits. For densities of most rocks these will be roughly
        % 1-4.5 g/cm3. For susceptibilities of most rocks these will be
        % roughly 0-2 SI. Any estimates beyond these limits contribute nothing so we
        % trash them. If the calculated confidence intervals
        % are too extreme, then don't bother
        % keeping them because the cell was not
        % sufficiently sampled. Also note that
        % this may give rise to one-sided bounds
        % where one bound is valid and the other is NaN. That's okay.
        invalid = low < doProperty.definition.minCutoff;
        low(invalid) = NaN;
        if valsN > 30 && any(invalid)
            extremeValues(1) = min([low(invalid); extremeValues(1)]);
        end
        invalid = high > doProperty.definition.maxCutoff;
        high(invalid) = NaN;
        if valsN > 30 && any(invalid)
            extremeValues(2) = max([high(invalid); extremeValues(1)]);
        end
        
        % Assign upper and lower bounds for each confidence interval
        rawAggregateProperties.('CI_1sigma_LowerBound')(i) = low(1);
        rawAggregateProperties.('CI_1sigma_UpperBound')(i) = high(1);
        rawAggregateProperties.('CI_2sigma_LowerBound')(i) = low(2);
        rawAggregateProperties.('CI_2sigma_UpperBound')(i) = high(2);
        rawAggregateProperties.('CI_3sigma_LowerBound')(i) = low(3);
        rawAggregateProperties.('CI_3sigma_UpperBound')(i) = high(3);

        % Calculate percentiles for central data regions
        prctile_values = prctile(vals, prctileList(1:6));
        % Check the percentiles are valid (as for confidence intervals
        % above)
        invalid = prctile_values < doProperty.definition.minCutoff | prctile_values > doProperty.definition.maxCutoff;
        prctile_values(invalid) = NaN;
        if valsN > 30 && any(invalid)
            extremeValues(1) = min([prctile_values(invalid), extremeValues(1)]);
            extremeValues(2) = max([prctile_values(invalid), extremeValues(2)]);
        end

%         invalid = prctile_values > doProperty.default.ub;
%         high(invalid) = NaN;
%         invalid = false(6,1);
%         invalid(1) = prctile_values(1) < doProperty.default.lb;
%         invalid(3) = prctile_values(3) < doProperty.default.lb;
%         invalid(5) = prctile_values(5) < doProperty.default.lb;
%         invalid(2) = prctile_values(2) > doProperty.default.ub;
%         invalid(4) = prctile_values(4) > doProperty.default.ub;
%         invalid(6) = prctile_values(6) > doProperty.default.ub;
%         prctile_values(invalid) = NaN;
        
        % Store percentile bounds
        rawAggregateProperties.('Central_1sigma_lowerBound')(i) = prctile_values(1);
        rawAggregateProperties.('Central_1sigma_upperBound')(i) = prctile_values(2);
        rawAggregateProperties.('Central_2sigma_lowerBound')(i) = prctile_values(3);
        rawAggregateProperties.('Central_2sigma_upperBound')(i) = prctile_values(4);
        rawAggregateProperties.('Central_3sigma_lowerBound')(i) = prctile_values(5);
        rawAggregateProperties.('Central_3sigma_upperBound')(i) = prctile_values(6);

        % Calculate some general variability statistics
        generalStats.('Minimum')(i) = min(vals);
        generalStats.('Maximum')(i) = max(vals);
        generalStats.('StandardDeviation')(i) = valsStd;
        generalStats.('LogStandardDeviation')(i) = std(valsLog);
        generalStats.('Skewness')(i) = skewness(vals);
        
        nBounds = nBounds + 1;
    end
end
delete(statusbar);

if ~isnan(extremeValues(1)) && ~isnan(extremeValues(2))
    h = warndlg(sprintf('At least one moderately reliable property bounds estimate exceeded the specified minimum and maximum property cut-offs and was discarded. The discarded property estimates had a range of %g to %g. You may wish to widen the cut-off range next time.', extremeValues(1), extremeValues(2)), 'Property estimates warning');
    uiwait(h);
elseif ~isnan(extremeValues(1))
    h = warndlg(sprintf('At least one moderately reliable property bounds estimate exceeded the specified minimum property cut-off and was discarded. The discarded property estimates ranged down to %g. You may wish to widen the cut-off range next time.', extremeValues(1)), 'Property estimates warning');
    uiwait(h);
elseif ~isnan(extremeValues(2))
    h = warndlg(sprintf('At least one moderately reliable property bounds estimate exceeded the specified maximum property cut-off and was discarded. The discarded property estimates ranged up to %g. You may wish to widen the cut-off range next time.', extremeValues(2)), 'Property estimates warning');
    uiwait(h);
end    
% OPTIONAL: Save measurement data in a MATLAB file for external histogram analysis
save allMeasurements.mat allMeasurements allMeasurementsCodes -v7

writeLog('%d/%d geology codes had bounds properties calculated.\n', nBounds, nHasProps);

% =========================================================================
% SAVE RESULTS
% -------------------------
% Define filename based on data sources
dataList = '';
if doProperty.estimates.dataTypeFlags.doDrilling
    dataList = sprintf('%s_drilling', dataList);
end
if doProperty.estimates.dataTypeFlags.doSamples
    dataList = sprintf('%s_samples', dataList);
end
if doProperty.estimates.dataTypeFlags.doTranslation
    dataList = sprintf('%s_translated', dataList);
end
dataList = dataList(2:end);

writeLog('\nSAVING PROPERTY DATA...');
defaultPropertyFilename = sprintf('property_estimates_%s_%s_%s.mat', dataList, doProperty.definition.nameAbbrev, date);
save(defaultPropertyFilename, 'rawAggregateProperties', 'drilling', '-v7.3');
writeLog('  Property estimates saved to: %s', defaultPropertyFilename);

if doProperty.estimates.dataTypeFlags.doDrilling
    unknownHolesFilename = sprintf('listOfHoles_withProperties(%s)_but_noGeology_%s.txt', doProperty.definition.nameAbbrev, date);
    writeLog('  Saving list of holes with properties, but no geology codes to: %s...\n', unknownHolesFilename);
    fid = fopen(unknownHolesFilename,'wt');
    for i = 1:length(unknownHoleList),
        fprintf(fid,'%s\n', char(unknownHoleList(i)));
    end
    fclose(fid);
end

summaryFilename = sprintf('property_summary_%s_%s_%s.txt', dataList, doProperty.definition.nameAbbrev, date);
fid = fopen(summaryFilename,'wt');
if fid < 0
    [summaryFilename,summaryPathname] = uiputfile({'*.txt';'*.*'},'File save error: Select new property summary file name',summaryFilename);
    fid = fopen(fullfile(summaryPathname, summaryFilename),'wt');
end

% Extract values and print header to file
fprintf(fid,'GEOLOGY_CODE\tNUMBER\t');
aggregateNames = [rawAggregateProperties.refProps; rawAggregateProperties.lbProps; rawAggregateProperties.ubProps];
val = zeros(nHasProps, length(aggregateNames) + length(generalStats.list));
% Output aggregate stat labels and extract the property values
for i = 1:length(aggregateNames),
    fprintf(fid,'%s\t', upper(aggregateNames{i}));
    val(:,i) = rawAggregateProperties.(aggregateNames{i});
end
% Output other general stat labels and extract the property values
currIndex = i;
for i = 1:length(generalStats.list),
    fprintf(fid,'%s\t', upper(generalStats.list{i}));
    val(:,currIndex + i) = generalStats.(generalStats.list{i});
end
fprintf(fid,'\n');

for i = 1:nHasProps,
    fprintf(fid,'%s\t%d\t', rawAggregateProperties.geologyCodes{i}, rawAggregateProperties.Number(i));
    fprintf(fid,'%.4g\t', val(i,:));
    fprintf(fid,'\n');
end
fclose(fid);
writeLog('  Summary property statistics saved to: %s', summaryFilename);

% Plot box and whisker plot for Measured properties
figure
% Sort the codes into alphabetical order
x = xGeologyPropertiesProp(1:lastMeasurementIndex,1);
y = xGeologyPropertiesCodes(1:lastMeasurementIndex,1);
[~, ix] = sort(y);
% Reverse the order because boxplot origin is at bottom
ix = flipud(ix);
boxplot(x(ix), y(ix), 'plotstyle', 'compact','orientation','horizontal');
grid on
set(gca,'xminortick','on')
grid minor
set(gca,'layer','top')
xlim([doProperty.definition.minCutoff, doProperty.definition.maxCutoff]);
if strcmp(doProperty.definition.nameAbbrev, 'den')
    xlabel('Density (g/cm^3)');
else
    xlabel('Susceptibility (log_{10} SI)');
end
title('Properties from measurements');
set(gcf,'PaperType','A4','PaperUnits','normalized')
orient tall
print('-djpeg', '-r300', 'propertyMeasurement_summary_box-whisker');
writeLog('  Calculated property box and whisker plot saved to: %s', 'propertyMeasurement_summary_box-whisker.jpg');

% Plot box and whisker plot for Translated properties
if doProperty.estimates.dataTypeFlags.doTranslation && lastTranslationIndex > lastMeasurementIndex
    figure
    % Sort the codes into alphabetical order
    x = xGeologyPropertiesProp((lastMeasurementIndex+1):end,1);
    y = xGeologyPropertiesCodes((lastMeasurementIndex+1):end,1);
    [~, ix] = sort(y);
    % Reverse the order because boxplot origin is at bottom
    ix = flipud(ix);
    boxplot(x(ix), y(ix), 'plotstyle', 'compact','orientation','horizontal');
%     boxplot(xGeologyPropertiesProp((lastMeasurementIndex+1):end,1), xGeologyPropertiesCodes((lastMeasurementIndex+1):end,1), 'plotstyle', 'compact','orientation','horizontal');
    grid on
    xlim([doProperty.definition.minCutoff, doProperty.definition.maxCutoff]);
    set(gca,'xminortick','on')
    grid minor
    set(gca,'layer','top')
    if strcmp(doProperty.definition.nameAbbrev, 'den')
        xlabel('Density (g/cm^3)');
    else
        xlabel('Susceptibility (log_{10} SI)');
    end
    title('Properties from label translation');
    set(gcf,'PaperType','A4','PaperUnits','normalized')
    orient tall
    print('-djpeg', '-r300', 'propertyTranslation_summary_box-whisker');
    writeLog('  Translated property box and whisker plot saved to: %s', 'propertyTranslation_summary_box-whisker.jpg');
end    

% =========================================================================
% MATCH THE GEOLOGY AND PROPERTY LOG INTERVALS
% -------------------------
function [currHoleGeologyAndPropertyMatchedIntervals] = matchIntervals(currHoleGeology, currHoleProperty)
    % Get length of all recorded intervals
    intervalLengthsGeology = currHoleGeology.depthTo - currHoleGeology.depthFrom;
    intervalLengthsProperty = currHoleProperty.depthTo - currHoleProperty.depthFrom;
    % Get all possible unique interval boundaries
    allPoints = unique([currHoleGeology.depthFrom; currHoleProperty.depthFrom; currHoleGeology.depthTo; currHoleProperty.depthTo]);
    % Calculate the midpoints between each possible interval boundary
    intervalMidPoints = (diff(allPoints) ./ 2) + allPoints(1:(end-1));

    % Preallocate storage for the new intervals checking which data
    % type to store (geology codes or property measurements)
    nIntervals = length(intervalMidPoints);
    depthFromFixed = -1 * ones(nIntervals,1);
    depthToFixed = -1 * ones(nIntervals,1);
    geologyFixed = cell(nIntervals,1);
    propertyFixed = -1 * ones(nIntervals,1);
    
    % Loop through each new interval (identified by its midpoint)
    for j = 1:nIntervals,
        % Find all recorded intervals that contain the current candidate midpoint
        possibleIntGeology = (currHoleGeology.depthFrom <= intervalMidPoints(j) & intervalMidPoints(j) <= currHoleGeology.depthTo);
        possibleIntProperty = (currHoleProperty.depthFrom <= intervalMidPoints(j) & intervalMidPoints(j) <= currHoleProperty.depthTo);
        % Store the data for each of these intervals
        tGeology = currHoleGeology.geology(possibleIntGeology);
        tProperty = currHoleProperty.property(possibleIntProperty);
        % Make sure we have data to store
        if(~isempty(tGeology) && ~isempty(tProperty))
            % Find the shortest recorded interval that contains the current midpoint
            [A,iCurrentIntervalGeology] = min(intervalLengthsGeology(possibleIntGeology));
            [A,iCurrentIntervalProperty] = min(intervalLengthsProperty(possibleIntProperty));
            % Store the new interval boundaries
            depthFromFixed(j) = allPoints(j);
            depthToFixed(j) = allPoints(j+1);
            % Store the data for the new interval
            geologyFixed(j) = tGeology(iCurrentIntervalGeology);
            propertyFixed(j) = tProperty(iCurrentIntervalProperty);
        end
    end

    % Only keep valid intervals 
    validData = depthFromFixed >= 0.0;
    currHoleGeologyAndPropertyMatchedIntervals.depthFrom = depthFromFixed(validData);
    currHoleGeologyAndPropertyMatchedIntervals.depthTo = depthToFixed(validData);
    currHoleGeologyAndPropertyMatchedIntervals.geology = geologyFixed(validData);
    currHoleGeologyAndPropertyMatchedIntervals.property = propertyFixed(validData);
        
% function [flags, files, dataOptions] = userInput_getPropertyEstimateOptions()
%     % Define default dialog box options
%     dlgOptions.Resize='on';
%     dlgOptions.WindowStyle='normal';
%     dlgOptions.Interpreter='tex';
% 
%     % Define default dialog box options
%     if(exist(fullfile(pwd,'bmAggregatePropertiesOptions.mat'), 'file') == 2),
%         load(fullfile(pwd,'bmAggregatePropertiesOptions.mat'), 'dataOptions', 'dataSourceOptions')
%     else
%         dataSourceOptions = {'N';'N';'OPTIONAL'};
%         dataOptions = {'surfacesamples.txt';'geologylogs.txt';'propertylogs.txt';'0.1'};
%     end
%     
%     writeLog('Get user options...');
%     inputdlg_title = '3.2.1: Property estimates data sources';
%     inputdlg_prompts = {'{\bfProcess surface sample measurements}. This uses a file of surface-sample property measurements and geology codes (no coordinates required) to derive estimates of the properties associated with each label:';...
%         '{\bfProcess drilling logs & measurements}. This uses a file of drilling property measurements and geology labels (no collar/survey files required) to derive estimates of the properties associated with each label:';...
%         '{\bfOPTIONAL: Path to geology label translation table}. Geology labels used in maps often differ from those used in surface sample descriptions and drilling logs. A translation table file links surface-sample and drilling geology labels to map labels. It can also be used to group geology labels into broader categories:'};
%     dataSourceOptions = inputdlg(inputdlg_prompts,inputdlg_title,1,dataSourceOptions,dlgOptions);
%     if isempty(dataSourceOptions)
%         error('User cancelled, no input options defined.')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts, dataSourceOptions)
% 
%     save bmAggregatePropertiesOptions.mat dataOptions dataSourceOptions
% 
%     % =========================================================================
%     % PROCESS OPTIONS
%     % -------------------------
%     entry = dataSourceOptions{1};
%     if (entry == 'y' || entry == 'Y')
%         flags.doSamples = 1;
%     else
%         flags.doSamples = 0;
%     end
% 
%     entry = dataSourceOptions{2};
%     if (entry == 'y' || entry == 'Y')
%         flags.doDrilling = 1;
%     else
%         flags.doDrilling = 0;
%     end
% 
%     if ~flags.doSamples && ~flags.doDrilling
%         error('MATLAB:CalculateAggregateProperties:InvalidSelections','Either samples or drilling (or both) must be used to calculate properties.');
%     end
% 
%     % Check if user included a translation table file name
%     files.translationfile = dataSourceOptions{3};
%     if(exist(files.translationfile, 'file') == 2),
%         flags.doTranslation = 1;
%     else
%         flags.doTranslation = 0;
%     end        
% 
% function [samplefile, drillingfiles, interval] = userInput_getPropertyEstimateFileNames(flags, dataOptions)
%     % Define default dialog box options
%     dlgOptions.Resize='on';
%     dlgOptions.WindowStyle='normal';
%     dlgOptions.Interpreter='tex';
% 
%     % Mask required options
%     fileMask = false(4,1);
%     if flags.doSamples
%         fileMask(1) = 1;
%     end
%     if flags.doDrilling
%         fileMask(2:4) = 1;
%     end
% 
%     writeLog('Get file locations...');
%     inputdlg_title = '3.2.2: Property estimate source data files';
%     dataPrompts = {'{\bfPath to surface sample data file}. This is a file of surface-sample geology codes and property measurements (no coordinates required):';
%         '{\bfPath to drilling geology logs file}:';
%         '{\bfPath to drilling property logs file}:';
%         '{\bfMinimum drilling sample interval length for resampling} (m). Because drilling geology logs and drilling property measurements are commonly reported over intervals, the drill holes are resampled at points to recover the geology code and measurement that applies to each point down hole. The resample interval should be < the average reporting interval:'};
%     dataChoices = inputdlg(dataPrompts(fileMask),inputdlg_title,1,dataOptions(fileMask),dlgOptions);
%     if isempty(dataChoices)
%         error('User cancelled, no input options defined.')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, dataPrompts(fileMask), dataChoices)
% 
%     dataOptions(fileMask) = dataChoices;
%     save bmAggregatePropertiesOptions.mat dataOptions -append
% 
%     % Process options
%     if flags.doSamples
%         samplefile = dataChoices{1};
%         % Offset is the number of input values to skip if the samples option is
%         % not masked
%         offset = 1;
%     else
%         samplefile = [];
%         offset = 0;
%     end
%     if flags.doDrilling
%         drillingfiles.geologyfile = dataChoices{1 + offset};
%         drillingfiles.propertyfile = dataChoices{2 + offset};
%         % Check that both drilling files have been supplied
%         if (exist(drillingfiles.geologyfile, 'file') ~= 2 || exist(drillingfiles.propertyfile, 'file') ~= 2)
%             error('MATLAB:CalculateAggregateProperties:InvalidFiles','Both drilling geology and property files need to be defined.');
%         end
%         interval = str2double(dataChoices{3 + offset});
%         if (interval <= 0.0)
%             interval = 0.1;
%             writeLog('  WARNING: Sampling interval must be greater than zero.\n    Defaulting to %.2f m resampling.\n', interval);
%         end
%     else
%         % Drilling sample interval - not needed here
%         interval = [];
%     end
% 
% 
% 
