function [ok, MB_state, drillingData, doPaint] = readDrilling(MB_state, mesh, drilling, allProperties, doProperty, doPaint)
% READDRILLING Main routine for reading drilling data.
% 
% Reads the drilling surveys and collar information, calculates drilling
% traces the reads and property or geology logs, and populates the samples
% points.
%
% REFERENCES ADDITIONAL PROGRAMS (SUPPLIED) BY:
%    Richard Lane, 2000, format_tick: Personal communication
%       -> Based on code by Rob Monteiro, 1997, fortick: MATLAB File
%          Exchange
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global LINE

delete(statusbar);
drillingData = [];

% =========================================================================
% PRELIMINARY CHECKS
% -------------------------
% Test whether options file exists
% if(exist(fullfile(pwd,'bmDrillingOptions.mat'), 'file') == 2),
%     loadOptions = 1;
% else
%     loadOptions = 0;
% end

% =========================================================================
% GET OPTIONS
% -------------------------
% Get drilling data
% VARIABLES:
%   Drilling general info
%       drilling.interval - distance (in m) between resample points down drill holes
%   Drilling file names
%       drilling.files.matlabfile - pre-existing Matlab file name of processed drill hole traces
%       drilling.files.collarfile - drill hole collar data file name
%       drilling.files.surveyfile - drill hole survey data file name
%       drilling.files.propertyfile - drill hole property measurement data file name
%       drilling.files.geologyfile - drill hole geology log data file name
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
%   Other options
%       drillingOptions.displayDrillholes - flag whether to create a plot of drill hole traces or not
%       drillingOptions.loadDrillingLogs - flag whether to drilling geology and property logs need to be loaded. They might have already been loaded when calculating the property estimates
%     [drilling.interval, drilling.files, drillingOptions.displayDrillholes, drillingOptions.loadDrillingLogs] = userInput_getDrillingOptions(doPaint, drilling, loadOptions);
[ok, MB_state, drilling.interval, drilling.files, drillingOptions] = userInput_processDrillingDialog(MB_state, doPaint, doProperty, drilling);
if ~ok
	return;
end

% =========================================================================
% PROCESS DRILL HOLE TRACES
% -------------------------
if(exist(drilling.files.matlabfile, 'file') == 2)
    load(drilling.files.matlabfile, 'drillholes');
    if exist('drillholes','var') ~= 1
        h = errordlg('The specified drillhole trace MAT file is invalid.','File Error');
        uiwait(h);
        ok = false;
        return
    end
    writeLog('  %d drilling traces loaded from: %s\n', length(drillholes), drilling.files.matlabfile);
else
    % =========================================================================
    % READ DRILLING COLLARS AND SURVEYS
    % -------------------------
    % VARIABLES
    %   Drill hole collars
    %       collar.n - number of drill hole collars
    %       collar.holeId - vector of drill hole IDs
    %       collar.coords - [n x 3] matrix of X-Y-Z drill hole collar coordinates 
    %       collar.holeLength - vector of drill hole total lengths
    %   Drill hole surveys
    %       survey.n - number of drill hole surveys
    %       survey.holeId - vector of drill hole IDs
    %       survey.depth - vector of down hole depth of survey positions 
    %       survey.azimuth - vector of azimuths at each survey positions
    %       survey.dip - vector of dips at each survey positions
    
    [ok, MB_state, C] = readCollarFile(MB_state, drilling.files.collarfile);
    if ~ok
        return;
    end
    
    collar.holeId = C{1};
    collar.coords = [C{2}, C{3}, C{4}];
    collar.holeLength = C{5};
    collar.n = length(collar.holeId);
    uniqueCollarHoles = unique(collar.holeId);
    writeLog('%d drill hole collars read on %d holes.\n', collar.n, length(uniqueCollarHoles));
    if length(uniqueCollarHoles) < length(collar.holeId)
        writeLog('  after %d duplicate collars were removed.\n', length(collar.holeId) - length(uniqueCollarHoles));
    end
    
%     survey.vertical = false;
    [ok, MB_state, C] = readSurveyFile(MB_state, drilling.files.surveyfile);
    if ~ok
        return;
    end
    if ~iscell(C) && C == 0
        writeLog('No valid survey file was specified. Assuming all holes are vertical.\n');
        survey.holeId = {};
        survey.n = 0;
        uniqueSurveyHoles = [];
    else
        drilling.files.surveyfile = MB_state.data.drilling.surveyfile;
        [~, iUnique] = uniqueRowsCA([cellstr(C{1}), cellstr(num2str(C{2},'%.6f')), cellstr(num2str(C{3},'%.6f')), cellstr(num2str(C{4},'%.6f'))]);
        survey.holeId = C{1}(iUnique);
        survey.depth = C{2}(iUnique);
        survey.azimuth = C{3}(iUnique);
        survey.dip = C{4}(iUnique);
        survey.n = length(survey.holeId);
        uniqueSurveyHoles = unique(survey.holeId);
        writeLog('%d drill hole survey points read on %d holes.\n', survey.n, length(uniqueSurveyHoles));
        if length(iUnique) < length(C{1})
            writeLog('  after %d duplicate survey points were removed.\n', length(C{1}) - length(iUnique));
        end
    end

    % =========================================================================
    % ERROR CHECKING
    % -------------------------
    numBad = 0;
    a = setdiff(uniqueSurveyHoles, uniqueCollarHoles);
    if ~isempty(a)
        writeLog('WARNING: %d holes in the survey file have no collars.\n  These will be ignored.', length(a));
    end
    b = setdiff(uniqueCollarHoles, uniqueSurveyHoles);
    if ~isempty(b)
        writeLog('WARNING: %d holes in the collar file have no survey.\n  These will be given vertical traces.', length(b));
    end
    c = unique(collar.holeId(collar.holeLength <= 0.0));
    if ~isempty(c)
        writeLog('WARNING: %d holes in the collar file have zero length.\n  These will be skipped.', length(c));
        numBad = numBad + length(c);
    end
	if ~isempty(a) || ~isempty(b) || ~isempty(c)
		fid = fopen('Drillholes_with_problems.txt','wt');
		if ~isempty(a)
			fprintf(fid,'%s\n%d HOLES IN SURVEY FILE MISSING COLLARS\n', LINE, length(a));
			fprintf(fid,'%s\n', a{:});
			fprintf(fid,'\n');
        end
		if ~isempty(b)
			fprintf(fid,'%s\n%d HOLES IN COLLAR FILE MISSING SURVEYS\n', LINE, length(b));
			fprintf(fid,'%s\n', b{:});
			fprintf(fid,'\n');
        end
        if ~isempty(c)
            s = unique(collar.holeId(collar.holeLength <= 0.0));
			fprintf(fid,'%s\n%d HOLES IN COLLAR FILE HAVE ZERO LENGTH\n', LINE, length(c));
			fprintf(fid,'%s\n', s{:});
			fprintf(fid,'\n');
        end
        fclose(fid);
    end            
			

    % =========================================================================
    % CALCULATE DRILL HOLE TRACES
    % -------------------------
    % VARIABLES
    %   Drill hole traces - vector of structures
    %       drillholes(:,1).holeId - drill hole ID
    %       drillholes(:,1).length - drill hole length
    %       drillholes(:,1).sampCoords - drill hole sample point X-Y-Z coordinates
    %       drillholes(:,1).sampDepths - drill hole sample point down-hole depths (m)
    nTraces = length(uniqueCollarHoles);
    writeLog('\nCalculating traces (using minimum curvature) for %d/%d holes...\n', nTraces - numBad, nTraces);

    currStatusBar = statusbar('Calculating traces...');
    currI = 0;
    numResamplePoints = 0;
    drillholes = [];
    for i = 1:nTraces,
        currStatusBar = statusbar((i - 1)/nTraces,currStatusBar);
        % Find the collar entry corresponding to the current drillhole
        currCollar = find(strcmp(uniqueCollarHoles(i), collar.holeId), 1, 'first');
        if collar.holeLength(currCollar) > 0.0
            % Find all survey intervals for the current drillhole
            currSurvey = strcmp(uniqueCollarHoles(i), survey.holeId);
            if any(currSurvey)
                % Ensure the survey data is sorted by depth
                [tDepthSorted, sortIndex] = sort(survey.depth(currSurvey),'ascend');
                tDip = survey.dip(currSurvey);
                tAzimuth = survey.azimuth(currSurvey);
                % Calculate drill hole trace for the current hole using minimum
                % curvature
                [newSampCoords, newSampDepths] = calculateDrillTrace_minCurve(collar.coords(currCollar,:), collar.holeLength(currCollar), tDepthSorted, tDip(sortIndex), tAzimuth(sortIndex), drilling.interval, uniqueCollarHoles{i});
            else
                % No survey info so assume hole is vertical
                newSampDepths = (1e-4:drilling.interval:collar.holeLength(currCollar))';
                newSampCoords = repmat(collar.coords(currCollar,:), length(newSampDepths), 1);
                newSampCoords(:,3) = newSampCoords(:,3) - newSampDepths;
            end

            % Extract only those resample points that are inside the
            % current mesh
            lInMesh = newSampCoords(:,1) >= mesh.edgesX(1) & newSampCoords(:,1) <= mesh.edgesX(end) & ...
                newSampCoords(:,2) >= mesh.edgesY(1) & newSampCoords(:,2) <= mesh.edgesY(end) & ...
                newSampCoords(:,3) >= mesh.edgesZ(end) & newSampCoords(:,3) <= mesh.edgesZ(1);
            % If there are any points, then store them.
            if any(lInMesh)
                % Store the resample points that lie inside the mesh along
                % each drill hole trace
                currI = currI + 1;
                drillholes(currI,1).holeId = uniqueCollarHoles(i);
                drillholes(currI,1).length = collar.holeLength(currCollar);
                drillholes(currI,1).sampCoords = newSampCoords(lInMesh,:);
                drillholes(currI,1).sampDepths = newSampDepths(lInMesh);
                numResamplePoints = numResamplePoints + nnz(lInMesh);
            end
        end
    end
    delete(statusbar);
    writeLog('  %d/%d drill holes have traces that lie within the supplied mesh.\n', currI, nTraces);
    writeLog('  %d resample points on those drill holes lie within the supplied mesh.\n', numResamplePoints);

    % =========================================================================
    % SAVE DRILL HOLE TRACES
    % -------------------------
    if MB_state.data.drilling.saveTraces
        outputFilename = MB_state.data.drilling.saveTracesFile;
    else
        outputFilename = [];
    end
    if isempty(outputFilename)
        writeLog('Drill hole traces NOT saved.\n');
    else
        save(outputFilename, 'drillholes', '-v7.3');
        writeLog('%d Drill hole traces saved to: %s\n', currI, outputFilename);
    end
end

% =========================================================================
% PLOT DRILL HOLE TRACES
% -------------------------
if drillingOptions.displayDrillholes && ~isempty(drillholes)
    plotTraces(drillholes, mesh);
end

% =========================================================================
% CHECK TRACES EXIST, IF NOT, THEN TURN OFF DRILLING
% -------------------------
if isempty(drillholes)
    doPaint.drillingSamples = 0;
    doPaint.drillingLogs = 0;
    drillingData = [];
    writeLog('\nWARNING: No drill holes were loaded.\n');
    h = warndlg('Either no valid drill holes were loaded, or no points lie within the specified mesh. You might need to check your coordinate systems.', 'Warning');
    uiwait(h);
end

% =========================================================================
% READ PROPERTY LOG
% -------------------------
% If they haven't already been loaded, load drilling property measurements
if(doPaint.drillingSamples && drillingOptions.loadDrillingLogs.properties)
    % Load the property measurements
    [ok, MB_state, drilling.props] = readDrillingProperties1(MB_state, drilling.files.propertyfile, drilling.interval, doProperty);
    if ~ok
        return;
    end
elseif(~doPaint.drillingSamples)
    % If not using properties then set to empty
    drilling.props.holeId = [];
    drilling.props.depthFrom = [];
    drilling.props.depthTo = [];
    drilling.props.property = [];
end
        
% =========================================================================
% READ GEOLOGY LOG
% -------------------------
% If they haven't already been loaded, load drilling geology logs
if(doPaint.drillingLogs && drillingOptions.loadDrillingLogs.geology)
    % Load the property measurements
    [ok, MB_state, drilling.geology] = readDrillingGeologyLogs1(MB_state, drilling.files.geologyfile, drilling.interval);
    if ~ok
        return;
    end
elseif(~doPaint.drillingLogs)
    % If not using geology logs then set to empty
    drilling.geology.holeId = [];
    drilling.geology.depthFrom = [];
    drilling.geology.depthTo = [];
    drilling.geology.geologyCodes = [];
end

% =========================================================================
% EXTRACT PROPERTY MEASUREMENTS
% -------------------------
if(doPaint.drillingSamples)
    [drillingData.props.coords, drillingData.props.property] = getDrillingSampleProperties(drillholes, drilling.props, drilling.interval);
else
    drillingData.props.coords = [];
    drillingData.props.property = [];
end

% =========================================================================
% EXTRACT GEOLOGY LOGS
% -------------------------
if(doPaint.drillingLogs)
    [geologyCoords, geologyCodes] = getDrillingSampleProperties(drillholes, drilling.geology, drilling.interval, 'geology');
    nGeologyObs = length(geologyCodes);
    
    % Find all codes with property estimates
    useableGeologyCodes = intersect(geologyCodes, allProperties.geologyCodes);
    uniqueGeologyCodes = unique(geologyCodes);
    
    % Find all drilling geology codes missing property estimates
    codesMissingProperties = setdiff(geologyCodes, allProperties.geologyCodes);
    if isempty(codesMissingProperties)
        writeLog('Properties were found for all %d geology codes found in the drilling logs.\n', length(useableGeologyCodes));
    else
        % Save list of unknown geology codes to a file
        tempname = 'geology_labels_without_properties_drilling.txt';
        fid = fopen(tempname,'wt');
        for i = 1:length(codesMissingProperties)
            fprintf(fid, '%s (%d points)\n', codesMissingProperties{i}, nnz(strcmp(geologyCodes, codesMissingProperties{i})));
        end
        fclose(fid);
        writeLog('Properties are available for %d/%d geology codes found in the drilling logs.\n', length(useableGeologyCodes), length(uniqueGeologyCodes));
        writeLog('  The list of %d codes missing properties was saved to: %s\n', length(codesMissingProperties), tempname);
    end
    
    % process known geology codes
    if ~isempty(useableGeologyCodes)
%         fprintf('  Assigning properties to the %d geology codes with properties...\n', length(useableGeologyCodes));

        temp.geologyCoords = zeros(nGeologyObs,3);
        temp.geology = cell(nGeologyObs,1);
        temp.ref = zeros(nGeologyObs,1);
        temp.lb = zeros(nGeologyObs,1);
        temp.ub = zeros(nGeologyObs,1);

        % Loop through each of the geology codes identified in the logs that have property estimates
        currStatusBar = statusbar('Assigning properties...');
        iCurrPosition = 0;
        for i = 1:length(useableGeologyCodes)
            currStatusBar = statusbar((i - 1)/length(useableGeologyCodes),currStatusBar);
            
            % Find all occurences of the current geology code
            lCurrCodeDrilling = strcmp(useableGeologyCodes(i), geologyCodes);
            nCurr = nnz(lCurrCodeDrilling);

            % Store all occurrences of the current geology code, with coordinates
            iStart = iCurrPosition + 1;
            iEnd = iCurrPosition + nCurr;

            temp.geologyCoords(iStart:iEnd,:) = geologyCoords(lCurrCodeDrilling,:);
            temp.geology(iStart:iEnd) = geologyCodes(lCurrCodeDrilling);

            % Look up the property estimates for the current geology code
            lCurrCodeProps = strcmp(useableGeologyCodes(i), allProperties.geologyCodes);
            if doProperty.modelTypes.ref
                temp.ref(iStart:iEnd) = allProperties.ref(lCurrCodeProps);
            end
            if doProperty.modelTypes.bounds
                temp.lb(iStart:iEnd) = allProperties.lb(lCurrCodeProps);
                temp.ub(iStart:iEnd) = allProperties.ub(lCurrCodeProps);
            end
            iCurrPosition = iEnd;
        end
        delete(statusbar);
        
        % Extract valid properties
        drillingData.geology.coords = temp.geologyCoords(1:iCurrPosition,:);
        drillingData.geology.codes = temp.geology(1:iCurrPosition);
        drillingData.geology.ref = temp.ref(1:iCurrPosition);
        drillingData.geology.lb = temp.lb(1:iCurrPosition);
        drillingData.geology.ub = temp.ub(1:iCurrPosition);
        
        geolTable = struct2table(drillingData.geology);
        writetable(geolTable,'Resampled_drilling.txt');
    else
        writeLog('\nWARNING: No properties are available for any geology codes, so drilling geology logs will not be used in the model.\n');
        doPaint.drillingLogs = 0;
        drillingData.geology.coords = [];
        drillingData.geology.codes = [];
        drillingData.geology.ref = [];
        drillingData.geology.lb = [];
        drillingData.geology.ub = [];
    end
else
    drillingData.geology.coords = [];
    drillingData.geology.codes = [];
    drillingData.geology.ref = [];
    drillingData.geology.lb = [];
    drillingData.geology.ub = [];
end

% =========================================================================
% PLOT DRILLING TRACES
% -------------------------
function [] = plotTraces(drillholes, mesh)
    figure
    hold on
    nHoles = length(drillholes);
    for i = 1:nHoles,
        plot3(drillholes(i).sampCoords(:,1),drillholes(i).sampCoords(:,2),drillholes(i).sampCoords(:,3),'b-');
        plot3(drillholes(i).sampCoords(1,1),drillholes(i).sampCoords(1,2),drillholes(i).sampCoords(1,3),'r.','markersize',3);
        text(drillholes(i).sampCoords(end,1),drillholes(i).sampCoords(end,2),drillholes(i).sampCoords(end,3),drillholes(i).holeId,'horizontalalignment','center','verticalalignment','middle','fontsize',6);
    end
    
    xlim([min(mesh.edgesX) max(mesh.edgesX)]);
    ylim([min(mesh.edgesY) max(mesh.edgesY)]);
    zlim([min(mesh.edgesZ) max(mesh.edgesZ)]);
%     daspect([1 1 1]);
    axis equal vis3d
    view(-10,20);
    box on
    grid on
    camproj('perspective')
    xlabel('Easting (m)')
    ylabel('Northing (m)')
    zlabel('Elevation (m)')
    
    set(gca,'xtickmode','auto','ytickmode','auto','ztickmode','auto');
    set(gca,'yminortick','on','xminortick','on','zminortick','on')
    
    title('Drillhole traces within mesh');
    full_x_y_labels('y','7.0f')
    full_x_y_labels('x','6.0f')


% =========================================================================
% GET DRILLING OPTIONS
% -------------------------
% function [newDrillingInterval, files, drillingOptions] = userInput_getDrillingOptions(doPaint, drilling, loadOptions)
%     global optionsLogFid
% 
%     % Set input dialog options
%     dlgOptions.Resize='on';
%     dlgOptions.WindowStyle='normal';
%     dlgOptions.Interpreter='tex';
% 
%     % =========================================================================
%     % GET DEFAULTS
%     % -------------------------
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmDrillingOptions.mat')), 'drillingOptions'))),
%         load(fullfile(pwd,'bmDrillingOptions.mat'), 'drillingOptions');
%     else
%         % Set defaults
%         drillingOptions = {'NOT USED';'collar.txt';'survey.txt';'property.txt';'geology.txt';'0.1';'N'};
%     end
% 
%     % ensure the default interval is set appropriately each run
%     if isempty(drilling.interval)
%         intervalString = sprintf('0.1');
%         isIntervalSet = 0;
%     else    
%         intervalString = sprintf('PREVIOUSLY DEFINED AS %.2f', drilling.interval);
%         isIntervalSet = 1;
%     end
%     drillingOptions(6) = {intervalString};
% 
%     % If geology logs or property logs are already loaded, indicate that in the
%     % prompt by showing a modified duplicate of the default options
%     drillingOptionsCopy = drillingOptions;
%     if ~isempty(drilling.props) && ~isempty(drilling.geology.geologyCodes)
%         drillingOptionsCopy(4:5) = {'ALREADY LOADED'};
%     end
% 
%     % =========================================================================
%     % GET OPTIONS
%     % -------------------------
%     disp('Get user options...');
%     % Hide the geology file option if not selected
%     optionsMask = true(7,1);
%     if ~doPaint.drillingSamples
%         optionsMask(4) = 0;
%     end
%     if ~doPaint.drillingLogs
%         optionsMask(5) = 0;
%     end
%     inputdlg_title = '10.0.0: Drilling options';
%     inputdlg_prompts = {'{\bfEITHER: Path to MATLAB drilling file}. This file contains previously calculated drill hole traces:';...
%         '{\bfOR: Path to collar file}. If traces have not previously been calculated, or need to be recalculated, then supply the collar file here:';...
%         '{\bfPLUS: Path to survey file}. If traces have not previously been calculated, or need to be recalculated, then supply the survey file here. If left blank then all holes will be assumed vertical:';...
%         '{\bfPath to property log file}. Supply a text file of drilling property measurements if needed. This may have already been supplied when calculating or loading the physical property database:';...
%         '{\bfPath to geology log file}. Supply a text file of drilling geology logs if needed. This may have already been supplied when calculating or loading the physical property database:';...
%         '{\bfInterval for resampling} (meters). Because drilling geology logs and drilling property measurements are commonly reported over intervals, the drill holes are resampled at points to recover the geology code and measurement that applies to each point down hole. The resample interval should be < the average reporting interval:';...
%         '{\bfDisplay drill hole traces}?'};
%     values = inputdlg(inputdlg_prompts(optionsMask),inputdlg_title,1,drillingOptionsCopy(optionsMask),dlgOptions);
%     if isempty(drillingOptions)
%         error('User cancelled, no input options defined.')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts(optionsMask), values)
% 
%     % If geology or property data is already loaded and the user doesn't want
%     % to reload them, then restore the original default values for next time in
%     % case the user tries different options next time
%     drillingOptionsCopy(optionsMask) = values;
%     updateMask = true(7,1);
% 	
% 	% NW 18Aug: I have broken the original combined call into two to allow either dataset to be reused if desired.
%     if (strcmp(drillingOptionsCopy(4), 'ALREADY LOADED'))
%         drillingOptions.loadDrillingLogs.properties = 0;
%         updateMask(4:5) = 0;
%     else
%         drillingOptions.loadDrillingLogs.properties = 1;
%     end
%     if (strcmp(drillingOptionsCopy(5), 'ALREADY LOADED'))
%         drillingOptions.loadDrillingLogs.geology = 0;
%         updateMask(4:5) = 0;
%     else
%         drillingOptions.loadDrillingLogs.geology = 1;
%     end
%     drillingOptions(updateMask) = drillingOptionsCopy(updateMask);
% 
%     % Save options for next time
%     if(loadOptions || exist(fullfile(pwd,'bmDrillingOptions.mat'), 'file') == 2)
%         save bmDrillingOptions.mat drillingOptions -append
%     else
%         save bmDrillingOptions.mat drillingOptions
%     end
%     
%     % =========================================================================
%     % PROCESS OPTIONS
%     % -------------------------
%     files.matlabfile = drillingOptionsCopy{1};
%     files.collarfile = drillingOptionsCopy{2};
%     files.surveyfile = drillingOptionsCopy{3};
%     files.propertyfile = drillingOptionsCopy{4};
%     files.geologyfile = drillingOptionsCopy{5};
% 
%     % Check the sampling interval has been set correctly
%     if isIntervalSet && ~strcmpi(intervalString, drillingOptionsCopy{6})
%         % If the interval was previously set and has now been changed, then update the
%         % interval increment
%         newDrillingInterval = str2double(drillingOptionsCopy{6});
%         if (newDrillingInterval <= 0.0)
%             newDrillingInterval = 0.1;
%             str = sprintf('WARNING: Sampling interval must be greater than zero.\n    Defaulting to %.2f m resampling.', newDrillingInterval);
%             fprintf('  %s\n', str);
%             writeLog('%s\n', str);
%         end
%         if (exist(drillingOptionsCopy{4}, 'file') ~= 2 && exist(drillingOptionsCopy{5}, 'file') ~= 2)
%             error('MATLAB:ReadDrilling:InvalidSelections','To change the sampling interval, the paths of the property and geology files need to be reassigned.');
%         end
%         str = sprintf('Sampling interval has been reset from %.2f m to %.2f m. Must reload drilling.', drilling.interval, newDrillingInterval);
%         fprintf('  %s\n', str);
%         writeLog('%s\n', str);
% 
%         % Flag to load the drilling again with the new interval
%         drillingOptions.loadDrillingLogs.properties = 1;
%         drillingOptions.loadDrillingLogs.geology = 1;
%     elseif ~isIntervalSet
%         % Make sure the new interval is valid
%         newDrillingInterval = str2double(drillingOptionsCopy{6});
%         if (newDrillingInterval <= 0.0)
%             newDrillingInterval = 0.1;
%             str = sprintf('WARNING: Sampling interval must be greater than zero.\n    Defaulting to %.2f m resampling.', newDrillingInterval);
%             fprintf('  %s\n', str);
%             writeLog('%s\n', str);
%         end
%     else
%         % keep the existing drilling interval
%         newDrillingInterval = drilling.interval;
%     end  
% 
%     % Paint drilling logs?
%     entry = drillingOptionsCopy{7};
%     if (entry == 'y' || entry == 'Y')
%         drillingOptions.displayDrillholes = 1;
%     else
%         drillingOptions.displayDrillholes = 0;
%     end

% function [outputFilename] = userInput_getDrillingOuputName(interval)
%     outputFilename = sprintf('drilling_%.1fm_interval_%s.mat', interval, date);
%     [drillingfilename,drillingpathname] = uiputfile({'*.mat'},'Select drilling save file',outputFilename);
%     if(isequal(drillingfilename,0))
%         disp('  User skipped saving the drillhole traces.');
%         outputFilename = [];
%     else
%         outputFilename = fullfile(drillingpathname, drillingfilename);
%     end
        
function [ok, MB_state, newDrillingInterval, files, drillingOptions] = userInput_processDrillingDialog(MB_state, doPaint, doProperty, drilling)
    newDrillingInterval = [];
    files = [];
    drillingOptions = [];
    
    % Set default values if needed
    oldGeologyName = [];
    oldPropsName = [];
    if doProperty.estimates.aggregate && (doProperty.estimates.dataTypeFlags.doDrilling || ~isempty(doProperty.estimates.matlabPropertyfile)) && (~isempty(drilling) && isfield(drilling, 'props') && ~isempty(drilling.props))
        if isfield(drilling, 'interval') && ~isempty(drilling.interval) && drilling.interval > 0.0
            MB_state.data.drilling.interval = num2str(drilling.interval);
        end
        if isfield(drilling, 'geology') && ~isempty(drilling.geology)
            if isfield(drilling.geology, 'file') && exist(drilling.geology.file, 'file') == 2
                oldGeologyName = drilling.geology.file;
                MB_state.data.drilling.geologyfile = drilling.geology.file;
            elseif exist(doProperty.estimates.dataTypeFiles.drilling.geologyfile, 'file') == 2
                oldGeologyName = doProperty.estimates.dataTypeFiles.drilling.geologyfile;
                MB_state.data.drilling.geologyfile = doProperty.estimates.dataTypeFiles.drilling.geologyfile;
            end
        end
        if isfield(drilling, 'props') && ~isempty(drilling.props)
            if isfield(drilling.props, 'file') && exist(drilling.props.file, 'file') == 2
                oldPropsName = drilling.props.file;
                MB_state.data.drilling.propertyfile = drilling.props.file;
            elseif exist(doProperty.estimates.dataTypeFiles.drilling.propertyfile, 'file') == 2
                oldPropsName = doProperty.estimates.dataTypeFiles.drilling.propertyfile;
                MB_state.data.drilling.propertyfile = doProperty.estimates.dataTypeFiles.drilling.propertyfile;
            end
        end
    end
    
    MB_state.data.drilling.saveTracesFile = fullfile(pwd,sprintf('drilling_traces_%s.mat', date));
    
    [ok, MB_state] = dialogBox_drilling(MB_state, doPaint);
    if ~ok,
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    drillingOptions.loadDrillingLogs.properties = false;
    drillingOptions.loadDrillingLogs.geology = false;
    if doProperty.estimates.aggregate && doProperty.estimates.dataTypeFlags.doDrilling
        % We already loaded drilling geology and property logs when
        % computing the aggregate properties. Here we check if anything has
        % changed requiring a reload.
        if str2double(MB_state.data.drilling.interval) ~= drilling.interval
            % User changed the drilling interval
            if doPaint.drillingSamples
                drillingOptions.loadDrillingLogs.properties = true;
            end
            if doPaint.drillingLogs
                drillingOptions.loadDrillingLogs.geology = true;
            end
        elseif doPaint.drillingSamples && (isempty(oldPropsName) || ~strcmp(MB_state.data.drilling.propertyfile, oldPropsName))
            % User changed the properties source file
            drillingOptions.loadDrillingLogs.properties = true;
        elseif doPaint.drillingLogs && (isempty(oldGeologyName) || ~strcmp(MB_state.data.drilling.geologyfile, oldGeologyName))
            % User changed the geology log source file
            drillingOptions.loadDrillingLogs.geology = true;
        end
    else
        if doPaint.drillingSamples
            drillingOptions.loadDrillingLogs.properties = true;
        end
        if doPaint.drillingLogs
            drillingOptions.loadDrillingLogs.geology = true;
        end
    end
    
    newDrillingInterval = str2double(MB_state.data.drilling.interval);
    drillingOptions.displayDrillholes = MB_state.data.drilling.plotTraces;
    drillingOptions.usePriorTraces = MB_state.data.drilling.usePriorTraces;
    if drillingOptions.usePriorTraces
        files.matlabfile = MB_state.data.drilling.priorTracesfile;
        files.collarfile = [];
        files.surveyfile = [];
    else
        files.matlabfile = [];
        files.collarfile = MB_state.data.drilling.collarfile;
        files.surveyfile = MB_state.data.drilling.surveyfile;
    end
    files.propertyfile = MB_state.data.drilling.propertyfile;
    files.geologyfile = MB_state.data.drilling.geologyfile;

    % Set State to automatically default to load the recently saved prior
    % traces file
    if MB_state.data.drilling.saveTraces && ~MB_state.data.drilling.usePriorTraces
        MB_state.data.drilling.usePriorTraces = true;
        MB_state.data.drilling.priorTracesfile = MB_state.data.drilling.saveTracesFile;
        save('bmBuildModel.mat', 'MB_state');
    end
       
function [ok, MB_state, C] = readSurveyFile(MB_state, surveyfile)
ok = true;
C = [];

if(exist(surveyfile, 'file') == 2),
    fid = fopen(surveyfile,'rt');
    C = textscan(fid, '%s%f%f%f','headerlines',1,'MultipleDelimsAsOne',1);
    fclose(fid);

    readCounts = cellfun(@numel,C(:));
    if isempty(readCounts) || ~all(readCounts == readCounts(1))
        button = questdlg('A problem occurred when reading the drill hole survey file. It might be empty, have the wrong file format, or contain missing values. Would you like to:', 'File error', 'Specify a new file', 'Assume vertical holes', 'Quit', 'Specify a new file');
        switch button
            case 'Specify a new file'
                [p f e] = fileparts(surveyfile);
                MB_state.data.drilling.surveyfile = uigetfile({'*.txt'},'New drill hole survey file', [p '\']);
                [ok, MB_state, C] = readSurveyFile(MB_state, MB_state.data.drilling.surveyfile);
                if ~ok
                    return
                end
                writeLog('  Drilling survey file updated to: %s\n', MB_state.data.drilling.surveyfile);
                save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
            case 'Assume vertical holes'
                writeLog('No valid survey file was specified. Assuming all holes are vertical.\n');
                C = 0;
            otherwise
                ok = false;
                return;
        end
    end
elseif isempty(surveyfile)
    % No file specified
    writeLog('No valid survey file was specified. Assuming all holes are vertical.\n');
    C = 0;
else
    % File doesn't exist
    [p f e] = fileparts(surveyfile);
    [surveyfilename,surveypathname] = uigetfile({'*.txt'},'Select drill hole survey file', [p '\']);
    if(isequal(surveyfilename,0))
        C = 0;
    end
    MB_state.data.drilling.surveyfile = fullfile(surveypathname, surveyfilename);
    writeLog('  Drilling survey file updated to: %s\n', MB_state.data.drilling.surveyfile);
    save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
end        
    
function [ok, MB_state, C] = readCollarFile(MB_state, collarfile)
ok = true;
C = [];

if(exist(collarfile, 'file') == 2),
    fid = fopen(collarfile,'rt');
    C = textscan(fid, '%s%f%f%f%f','headerlines',1,'MultipleDelimsAsOne',1);
    fclose(fid);

    readCounts = cellfun(@numel,C(:));
    if isempty(readCounts) || ~all(readCounts == readCounts(1))
        button = questdlg('A problem occurred when reading the drill hole collar file. It might be empty, have the wrong file format, or contain missing values. Would you like to:', 'File error', 'Specify a new file', 'Quit', 'Specify a new file');
        switch button
            case 'Specify a new file'
                [p f e] = fileparts(collarfile);
                MB_state.data.drilling.collarfile = uigetfile({'*.txt'},'New drill hole collar file', [p '\']);
                [ok, MB_state, C] = readCollarFile(MB_state, MB_state.data.drilling.collarfile);
                if ~ok
                    return
                end
                writeLog('  Drilling collar file updated to: %s\n', MB_state.data.drilling.collarfile);
                save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
            otherwise
                ok = false;
                return;
        end
    end
else
    % File doesn't exist
    [p f e] = fileparts(collarfile);
    [collarfilename,collarpathname] = uigetfile({'*.txt'},'Select drill hole collar file', [p '\']);
    if(isequal(collarfilename,0))
        C = 0;
    end
    MB_state.data.drilling.collarfile = fullfile(collarpathname, collarfilename);
    writeLog('  Drilling collar file updated to: %s\n', MB_state.data.drilling.collarfile);
    save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
end        
    