function [ok, MB_state, drillingGeology] = readDrillingGeologyLogs1(MB_state, geologyfile, interval)
% READDRILLINGGEOLOGYLOGS Reads drilling geology logs.
% 
% Reads the drilling geology log textfiles and performs error
% checking on the intervals to remove duplicates, overlapping intervals
% etc. Returns stucture of sample points and observed geology codes (as a
% cell array)
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Check geology log filename
% if(~exist(geologyfile, 'file') == 2),
%     [geologyfilename,geologypathname] = uigetfile({'*.txt','*.csv'},'Select geology log file');
%     if(isequal(geologyfilename,0))
%         error('  Cancelled by user.');
%     end
% else
%     [geologypathname, name, ext] = fileparts(geologyfile);
%     geologyfilename = [name, ext];
% end
ok = true;

drillingGeology.file = geologyfile;

% Read geology log
[ok, MB_state, C] = readGeologyLogFile(MB_state, geologyfile);
if ~ok
    return
end
tGeolHoleId = C{1};
tGeolDepthFrom = C{2};
tGeolDepthTo = C{3};
tGeolCode = C{4};
nLines = length(tGeolDepthFrom);

% Write stats to screen & logfile:
writeLog('%d geology observations loaded from: %s\n', nLines, drillingGeology.file);

% =========================================================================
% REMOVE DUPLICATE LINES
% -------------------------
% Finding duplicate entries and replacing point samples with short intervals
uniqueHoleIds = unique(tGeolHoleId);
holeData = [tGeolDepthFrom, tGeolDepthTo];

fixedHoleId = cell(nLines,1);
fixedDepthFrom = zeros(nLines,1);
fixedDepthTo = zeros(nLines,1);
fixedCode = cell(nLines,1);

currStatusBar = statusbar('Fixing intervals...');
halfInterval = interval / 2;
pointCount = 0;
iStart = 1;
iEnd = 1;
for i = 1:length(uniqueHoleIds),
    currStatusBar = statusbar((i - 1)/length(uniqueHoleIds),currStatusBar);
    % Find all samples in the current hole
    iCurrHole = find(strcmp(uniqueHoleIds(i), tGeolHoleId));
    % Extract unique rows (remove duplicates)
    [~, i2Keep] = unique(holeData(iCurrHole,:),'rows');

    if ~isempty(i2Keep)
        % Find if a point sample is at the top of the hole...
        lTop = tGeolDepthFrom(iCurrHole(i2Keep)) == 0.0 & tGeolDepthTo(iCurrHole(i2Keep)) == 0.0;
        % ...and turn it into an interval
        tGeolDepthTo(iCurrHole(i2Keep(lTop))) = tGeolDepthTo(iCurrHole(i2Keep(lTop))) + interval;
        pointCount = pointCount + nnz(lTop);
        % Find the deepest sample in the hole, and assuming it is the bottom of
        % hole...
        [maxDepth, iBottom] = max(tGeolDepthFrom(iCurrHole(i2Keep)));
        if maxDepth > 0.0 && maxDepth == tGeolDepthTo(iCurrHole(i2Keep(iBottom)))
            % ...turn it into an interval if it is not also the top of the hole
            % and is not already an interval
            tGeolDepthFrom(iCurrHole(i2Keep(iBottom))) = max(maxDepth - interval, 0.0);
            pointCount = pointCount + 1;
        end
        % Find all other point samples
        lPointSamples = tGeolDepthFrom(iCurrHole(i2Keep)) == tGeolDepthTo(iCurrHole(i2Keep));
        if any(lPointSamples)
            % ...and convert them into intervals (watching out for the ends of the
            % holes
            tGeolDepthFrom(iCurrHole(i2Keep(lPointSamples))) = max(tGeolDepthFrom(iCurrHole(i2Keep(lPointSamples))) - halfInterval, 0.0);
            tGeolDepthTo(iCurrHole(i2Keep(lPointSamples))) = tGeolDepthTo(iCurrHole(i2Keep(lPointSamples))) + halfInterval;
            pointCount = pointCount + nnz(lPointSamples);
        end

        % Store the fixed, non-duplicate intervals
        iEnd = iStart + length(iCurrHole(i2Keep)) - 1;
        fixedHoleId(iStart:iEnd) = uniqueHoleIds(i);
        fixedDepthFrom(iStart:iEnd) = tGeolDepthFrom(iCurrHole(i2Keep));
        fixedDepthTo(iStart:iEnd) = tGeolDepthTo(iCurrHole(i2Keep));
        fixedCode(iStart:iEnd) = tGeolCode(iCurrHole(i2Keep));
        iStart = iEnd + 1;
    end
end
delete(statusbar);

% Write stats to screen & logfile:
writeLog('Corrections applied to geology logs:\n');

nDupes = nLines - (iStart - 1);
writeLog('  %d duplicate entries found\n', nDupes);

if pointCount == 0
    writeLog('  %d point observations were found, all were intervals.', pointCount);
else
    writeLog('  %d point observations were converted to %.2f m intervals.', pointCount, interval);
end

writeLog('%d geology observation intervals will be used.', iEnd);

drillingGeology.holeId = fixedHoleId(1:iEnd);
drillingGeology.depthFrom = fixedDepthFrom(1:iEnd);
drillingGeology.depthTo = fixedDepthTo(1:iEnd);
drillingGeology.geologyCodes = fixedCode(1:iEnd);

function [ok, MB_state, C] = readGeologyLogFile(MB_state, geologyfile)
ok = true;
C = [];

if(exist(geologyfile, 'file') == 2),
    fid = fopen(geologyfile,'rt');
    C = textscan(fid, '%s%f%f%s','delimiter',sprintf('\t\b'),'headerlines',1,'multipleDelimsAsOne',1);
    fclose(fid);

    readCounts = cellfun(@numel,C(:));
    readErrors = nnz(isnan(C{3}));
    if isempty(readCounts) || ~all(readCounts == readCounts(1)) || readErrors > 0
        button = questdlg('A problem occurred when reading the drilling geology log file. It might be empty, have the wrong file format, or contain missing values. Would you like to:', 'File error', 'Specify a new file', 'Quit', 'Specify a new file');
        switch button
            case 'Specify a new file'
                [p f e] = fileparts(geologyfile);
                MB_state.data.drilling.geologyfile = uigetfile({'*.txt'},'New drilling geology log file', [p '\']);
                [ok, MB_state, C] = readGeologyLogfile(MB_state, MB_state.data.drilling.geologyfile);
                if ~ok
                    return
                end
                writeLog('  Drilling geology log file updated to: %s\n', MB_state.data.drilling.geologyfile);
                save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
            otherwise
                ok = false;
                return;
        end
    end
else
    % File doesn't exist
    [p f e] = fileparts(geologyfile);
    [geologyfilename,collarpathname] = uigetfile({'*.txt'},'Select drilling geology log file', [p '\']);
    if(isequal(geologyfilename,0))
        C = 0;
    end
    MB_state.data.drilling.geologyfile = fullfile(collarpathname, geologyfilename);
    writeLog('  Drilling geology log file updated to: %s\n', MB_state.data.drilling.geologyfile);
    save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
end        

