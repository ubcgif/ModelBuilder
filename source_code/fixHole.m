function fixed = fixHole(depthFrom, depthTo, data)
% FIXHOLE Fix problems with drill hole intervals.
% 
% Applied between reading the drilling data and storing the data, this
% function fixes any problems with the drilling observations incluuding:
% 1. Bad intervals: depth from > depth to: removed
% 2. Duplicates intervals: removed
% 3. Overlapping intervals: intervals are resampled and reconstructed.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Check whether the data is geology codes or property measurements
if iscell(data)
    doGeol = 1;
else
    doGeol = 0;
end

% Find duplicate sample intervals
[b, iUnique] = unique([depthFrom, depthTo],'rows');
iDuplicate = setdiff((1:length(depthFrom))', iUnique);

% Find any intervals where the depth from is below the depth to. This
% will be removed
lBadData = depthFrom > depthTo;
% This is the original line, but why did I remove 0.0 points?
%     lBadData = depthFrom > depthTo | depthFrom == 0.0 | depthTo == 0.0;
% Tag the duplicate intervals for removal also
lBadData(iDuplicate) = 1;
% If we need to remove any intervals do it now.
if(any(lBadData))
    % Identify intervals to keep
    lGoodData = logical(1 - lBadData);
    depthFrom = depthFrom(lGoodData);
    depthTo = depthTo(lGoodData);
    data = data(lGoodData);
end

% Find any intervals that overlap prior intervals. Ie., depthto of
% current interval is also within a subsequent interval
if(any(depthFrom(2:end) < depthTo(1:end-1))),
    % Overlaps exist
    % Get length of all recorded intervals
    intervalLengths = depthTo - depthFrom;
    % Get all possible unique interval boundaries
    allPoints = unique([depthFrom; depthTo]);
    % Calculate the midpoints between each possible interval boundary
    intervalMidPoints = (diff(allPoints) ./ 2) + allPoints(1:(end-1));

    % Preallocate storage for the new intervals checking which data
    % type to store (geology codes or property measurements)
    depthFromFixed = -1 * ones(length(intervalMidPoints),1);
    depthToFixed = -1 * ones(length(intervalMidPoints),1);
    if iscell(data)
        dataFixed = cell(length(intervalMidPoints),1);
    else
        dataFixed = -1 * ones(length(intervalMidPoints),1);
    end
    % Loop through each new interval (identified by its midpoint)
    for j = 1:length(intervalMidPoints),
        % Find all recorded intervals that contain the current candidate midpoint
        possibleInt = (depthFrom <= intervalMidPoints(j) & intervalMidPoints(j) <= depthTo);
        % Store the data (either geology code or property measurement)
        % for each of these intervals
        tData = data(possibleInt);
        % Find the shortest recorded interval that contains the current midpoint
        [A,iCurrentInterval] = min(intervalLengths(possibleInt));
        % Find if there is more than one interval with the same minimum
        % length
        lAllMinima = intervalLengths(possibleInt) == A;
        % Make sure we have data to store
        if(~isempty(tData))
            % Store the new interval boundaries
            depthFromFixed(j) = allPoints(j);
            depthToFixed(j) = allPoints(j+1);
            % Store the data for the new interval
            if ~doGeol && nnz(lAllMinima) > 1
                dataFixed(j) = median(tData(lAllMinima));
            else
                dataFixed(j) = tData(iCurrentInterval);
            end
        end
    end

    % Only keep valid intervals 
    validData = depthFromFixed >= 0.0;
    fixed.depthFrom = depthFromFixed(validData);
    fixed.depthTo = depthToFixed(validData);
    if doGeol
        fixed.geology = dataFixed(validData);
    else
        fixed.property = dataFixed(validData);
    end

    % Check that the intervals no longer overlap: If they do, I don't
    % know what went wrong.
    if(any(fixed.depthFrom(2:end) < fixed.depthTo(1:end-1))),
        error('MATLAB:AGGREGATEPROPERTIES:FIXHOLE:BadDrillingData', 'Cannot fix overlapping drill hole intervals.');
    end
else
    % Return the fixed hole data
    fixed.depthFrom = depthFrom;
    fixed.depthTo = depthTo;
    if doGeol
        fixed.geology = data;
    else
        fixed.property = data;
    end
end

