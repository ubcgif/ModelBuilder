function [ok, MB_state, drillingProps] = readDrillingProperties(MB_state, propertyfile, interval, doProperty)
% READDRILLINGPROPERTIES Reads physical property drilling files.
% 
% Reads the physical property drilling textfiles and performers error
% checking on the intervals to remove duplicates, overlapping intervals
% etc. Returns stucture of sample points and values
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Check property file name
% disp('Open property log file...');
% if(~exist(propertyfile, 'file') == 2),
%     [propertyfilename,propertypathname] = uigetfile({'*.txt','*.csv'},'Select property log file',geologypathname);
%     if(isequal(propertyfilename,0))
%         error('  Cancelled by user.');
%     end
% else
%     [propertypathname, name, ext] = fileparts(propertyfile);
%     propertyfilename = [name, ext];
% end
ok = true;
% Used to avoid log(0)
% NEAR_ZERO_VALUE = 1E-6;

drillingProps.file = propertyfile;

% Read property samples
[ok, MB_state, C] = readPropertyLogFile(MB_state, propertyfile);
if ~ok
    return
end
tPropHoleId = C{1};
tPropDepthFrom = C{2};
tPropDepthTo = C{3};
tPropData = C{4} .* doProperty.definition.conversionFactor;
% tPropData = max(C{4}, 1e-3) .* doProperty.definition.conversionFactor;
nLines = length(tPropDepthFrom);

% Write stats to screen & logfile:
writeLog('%d property measurements loaded from: %s\n', nLines, drillingProps.file);

% =========================================================================
% REMOVE DUPLICATE LINES
% -------------------------
uniqueHoleIds = unique(tPropHoleId);
holeData = [tPropDepthFrom, tPropDepthTo, tPropData];

fixedHoleId = cell(nLines,1);
fixedDepthFrom = zeros(nLines,1);
fixedDepthTo = zeros(nLines,1);
fixedData = zeros(nLines,1);

currStatusBar = statusbar('Fixing intervals...');
halfInterval = interval / 2;
pointCount = 0;
notValidValues = 0;
nDupes = 0;
iStart = 1;
iEnd = 1;
for i = 1:length(uniqueHoleIds),
    currStatusBar = statusbar((i - 1)/length(uniqueHoleIds),currStatusBar);
    % Find all samples in the current hole
    iCurrHole = find(strcmp(uniqueHoleIds(i), tPropHoleId));
    % Extract unique rows (remove duplicates)
    [~, iNotDuplicate] = unique(holeData(iCurrHole,:),'rows');
    nDupes = nDupes + numel(iCurrHole) - numel(iNotDuplicate);
    % Ignore any negative or too high properties
    iValid = find(tPropData(iCurrHole) >= doProperty.definition.minCutoff & tPropData(iCurrHole) <= doProperty.definition.maxCutoff);
    i2Keep = intersect(iNotDuplicate, iValid);
    notValidValues = notValidValues + numel(iCurrHole) - numel(iValid);
    
    if ~isempty(i2Keep)
        % Find if a point sample is at the top of the hole...
        lTop = tPropDepthFrom(iCurrHole(i2Keep)) == 0.0 & tPropDepthTo(iCurrHole(i2Keep)) == 0.0;
        % ...and turn it into an interval
        tPropDepthTo(iCurrHole(i2Keep(lTop))) = tPropDepthTo(iCurrHole(i2Keep(lTop))) + interval;
        pointCount = pointCount + nnz(lTop);
        % Find the deepest sample in the hole, and assuming it is the bottom of
        % hole...
        [maxDepth, iBottom] = max(tPropDepthFrom(iCurrHole(i2Keep)));
        if maxDepth > 0.0 && maxDepth == tPropDepthTo(iCurrHole(i2Keep(iBottom)))
            % ...turn it into an interval if it is not the top of the hole
            % and is not already an interval
            tPropDepthFrom(iCurrHole(i2Keep(iBottom))) = max(maxDepth - interval, 0.0);
            pointCount = pointCount + 1;
        end
        % Find all other point samples
        lPointSamples = tPropDepthFrom(iCurrHole(i2Keep)) == tPropDepthTo(iCurrHole(i2Keep));
        % ...and convert them into intervals (watching out for the ends of the
        % holes
        tPropDepthFrom(iCurrHole(i2Keep(lPointSamples))) = max(tPropDepthFrom(iCurrHole(i2Keep(lPointSamples))) - halfInterval, 0.0);
        tPropDepthTo(iCurrHole(i2Keep(lPointSamples))) = tPropDepthTo(iCurrHole(i2Keep(lPointSamples))) + halfInterval;
        pointCount = pointCount + nnz(lPointSamples);

        % Store the fixed, non-duplicate intervals
        iEnd = iStart + length(iCurrHole(i2Keep)) - 1;
        fixedHoleId(iStart:iEnd) = uniqueHoleIds(i);
        fixedDepthFrom(iStart:iEnd) = tPropDepthFrom(iCurrHole(i2Keep));
        fixedDepthTo(iStart:iEnd) = tPropDepthTo(iCurrHole(i2Keep));
        fixedData(iStart:iEnd) = tPropData(iCurrHole(i2Keep));
        iStart = iEnd + 1;
%     else
%         iStart = 1;
    end
end
delete(statusbar);

% Write stats to screen & logfile:
writeLog('Corrections applied to property measurement logs:\n');

writeLog('  %d duplicate entries found\n', nDupes);

if notValidValues > 0
    writeLog('  %d measurements were <%.3g or >%.3g and were removed.\n', notValidValues, doProperty.definition.minCutoff, doProperty.definition.maxCutoff);
end

if pointCount == 0
    writeLog('  %d point measurements were found, all were intervals.', pointCount);
else
    writeLog('  %d point measurements were converted to %.2f m intervals.', pointCount, interval);
end

writeLog('%d property measurement intervals will be used.', iEnd);

drillingProps.holeId = fixedHoleId(1:iEnd);
drillingProps.depthFrom = fixedDepthFrom(1:iEnd);
drillingProps.depthTo = fixedDepthTo(1:iEnd);
drillingProps.property = fixedData(1:iEnd);

function [ok, MB_state, C] = readPropertyLogFile(MB_state, propertyfile)
ok = true;
C = [];

if(exist(propertyfile, 'file') == 2),
    fid = fopen(propertyfile,'rt');
    C = textscan(fid, '%s%f%f%f','delimiter',sprintf('\t\b'),'headerlines',1,'multipleDelimsAsOne',1);
    fclose(fid);

    readCounts = cellfun(@numel,C(:));
    readErrors = nnz(isnan(C{4}));
    if isempty(readCounts) || ~all(readCounts == readCounts(1)) || readErrors > 0
        button = questdlg('A problem occurred when reading the drilling property log file. It might be empty, have the wrong file format, or contain missing values. Would you like to:', 'File error', 'Specify a new file', 'Quit', 'Specify a new file');
        switch button
            case 'Specify a new file'
                [p f e] = fileparts(propertyfile);
                MB_state.data.drilling.propertyfile = uigetfile({'*.txt'},'New drilling property log file', [p '\']);
                [ok, MB_state, C] = readPropertyLogfile(MB_state, MB_state.data.drilling.propertyfile);
                if ~ok
                    return
                end
                writeLog('  Drilling property log file updated to: %s\n', MB_state.data.drilling.propertyfile);
                save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
            otherwise
                ok = false;
                return;
        end
    end
else
    % File doesn't exist
    [p f e] = fileparts(propertyfile);
    [propertyfilename,collarpathname] = uigetfile({'*.txt'},'Select drilling property log file', [p '\']);
    if(isequal(propertyfilename,0))
        C = 0;
    end
    MB_state.data.drilling.propertyfile = fullfile(collarpathname, propertyfilename);
    writeLog('  Drilling property log file updated to: %s\n', MB_state.data.drilling.propertyfile);
    save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
end        
