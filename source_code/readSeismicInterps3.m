function [returnSeismic, completeSeismicUnits] = readSeismicInterps3(controller, mesh, allProperties, doProperty)
% READSEISMICINTERPS Reads Gocad seismic interpretations and translates them into a 3D model of properties
%
% (c) Nick Williams, May 2009
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global optionsLogFid
global interfaceWithGIFToolsFlag

% =========================================================================
% PRELIMINARY CHECKS
% -------------------------
% Test whether options file exists
if(exist(fullfile(pwd,'bmSeismicOptions.mat'), 'file') == 2),
    loadOptions = 1;
else
    loadOptions = 0;
end

% =========================================================================
% GET SEISMIC FILES
% -------------------------
% Load previously used options (if available)
% VARIABLES
%   Seismic interp files
%       seismic.files.gocadFile - file name of Gocad object (points, curves, or surfaces containing horizon pick points
%       seismic.files.defFile - file name of text file linking pick point unitIDs to physical properties
if interfaceWithGIFToolsFlag
    seismic.files = pete2nick(controller, 'seismic interp file names'); % Structure
else
    seismic.files = userInput_getSeismicFiles(loadOptions);
end

% =========================================================================
% GET DEFINITIONS
% -------------------------
% VARIABLES
%   Seismic interp files
%       seismic.units.ID - Unit IDs present in the seismic interpretation
%       seismic.units.label - Geology label/description associated with unit ID in the seismic interpretation
%       seismic.units.ref - Reference property associated with unit ID in the seismic interpretation
%       seismic.units.lb - Lower bound associated with unit ID in the seismic interpretation
%       seismic.units.ub - Upper bound associated with unit ID in the seismic interpretation
fprintf('Read seismic/cross-section interp unit definition file...\n');
if(~exist(seismic.files.defFile, 'file') == 2),
    [filename,pathname] = uigetfile({'*.txt';'*.mod'},'Select seismic/cross-section interp definition file');
    if(isequal(filename,0))
        error('MATLAB:readSeismicInterps:FileError','  Cannot open file "%s"', filename);
    end
    seismic.files.defFile = fullfile(pathname, filename);
    fprintf(optionsLogFid, '  Seismic/cross-section interp definition file updated to: %s\n', seismic.files.defFile);
end

% Load file
fid = fopen(seismic.files.defFile,'rt');
C = textscan(fid,'%d %s','delimiter','\t','headerlines',1,'commentstyle','%');
fclose(fid);

% Extract definitions
seismic.units.ID = C{1};
nIDs = length(seismic.units.ID);
seismic.units.label = C{2};
seismic.units.ref = -ones(nIDs,1);
seismic.units.lb = -ones(nIDs,1);
seismic.units.ub = -ones(nIDs,1);

% Check for duplicate entries (unit IDs must be unique)
if length(unique(seismic.units.ID)) > length(seismic.units.ID),
    error('  ERROR: Duplicate ID entries in ''%s'' are not allowed.', deffile);
end

% Check for zero ID (reserved for other usage)
if any(seismic.units.ID == 0),
    fprintf('  WARNING: Units with ID of zero (0) may be ignored.');
end

% =========================================================================
% EXTRACT PROPERTY ESTIMATES FOR EACH UNIT
% -------------------------
% Extract physical property estimates for each unit ID using its associated label
lDelete = false(nIDs,1);
for i = 1:nIDs,
    % Find the current geology label in the properties database
    ind = strcmp(seismic.units.label(i), allProperties.geologyCodes);
    % If it exists, extract the associated properties
    if any(ind)
        if doProperty.modelTypes.ref
            seismic.units.ref(i) = allProperties.ref(ind);
        end
        if doProperty.modelTypes.bounds
            seismic.units.lb(i) = allProperties.lb(ind);
            seismic.units.ub(i) = allProperties.ub(ind);
        end
    else
        % Flag the unit for removal from the list - properties are only assigned if the label exists in the database
        fprintf('  WARNING: No properties available for ''%s''. Add it to the manual property definition file.\n', seismic.units.label{i});
        lDelete(i) = 1;
    end
end
% Remove any units without property information
seismic.units.ID(lDelete) = [];
seismic.units.label(lDelete) = [];
seismic.units.ref(lDelete) = [];
seismic.units.lb(lDelete) = [];
seismic.units.ub(lDelete) = [];

% only continue if at least 1 unit exists with property info
if isempty(seismic.units.ID)
    fprintf('\nWARNING: No properties are available for seismic/cross-section interpretation units.\n  Skipping all seismic/cross-section points.\n');
    returnSeismic = [];
    completeSeismicUnits = [];
else
    % =========================================================================
    % GET SEISMIC AUTOFILL OPTIONS
    % -------------------------
    % Load previously used options (if available)
    % VARIABLES
    %   Seismic interp files
    %       seismic.autofill.doTop - flag to automatically fill a unit above the first top horizon
    %       seismic.autofill.topID - ID of unit to autofill at the top
    %       seismic.autofill.doBottom - flag to automatically fill a unit above the last bottom horizon
    %       seismic.autofill.bottomID - ID of unit to autofill at the bottom
    if interfaceWithGIFToolsFlag
        seismic.autofill = pete2nick(controller, 'seismic interp autofill options'); % Structure
    else
        seismic.autofill = userInput_getSeismicAutofill(seismic.units.label, loadOptions);
    end
    
    % =========================================================================
    % READ SEISMIC PICK POINTS
    % -------------------------
    fprintf('Reading Gocad file...\n');

    % Get lines
    fid = fopen(seismic.files.gocadFile,'rt');
    C = textscan(fid,'%[^\n]','delimiter','\n');
    fclose(fid);
    allLine = C{1};

    % Get list of property names off the 'PROPERTIES' line
    lLine = strncmp(allLine,'PROPERTIES',10);
    C = textscan(allLine{lLine},'%s','delimiter',' \n');
    vals = C{1};
    props = vals(2:end);
    nProps = length(props);

    % Is down direction positive or negative
    zNeg = true;
    lLine = strncmp(allLine,'ZPOSITIVE',9);
    C = textscan(allLine{lLine},'%s','delimiter',' \n');
    if ~isempty(C)
        vals = C{1};
        if length(vals) == 2 && strcmpi(vals(2),'Depth')
            zNeg = false;
        end
    end

    if length(props) < 2
        error('  Unknown file format, or the 2 required properties are missing.');
    end

    % prompt for lithology ID
    % VARIABLES
    %   Seismic interp property indices
    %       seismic.index.lith - index of the property in the Gocad file to be used as a lithology ID
    %       seismic.index.topBottomFlag - index of the property in the Gocad file to be used as a top or bottom flag
    if interfaceWithGIFToolsFlag
        seismic.index = pete2nick(controller, 'seismic interp property indices'); % Structure
    else
        seismic.index = userInput_getSeismicPropIndices(props);
    end

    % Extract points from any line starting with VRTX or PVRTX
    lLine = strncmp(allLine,'VRTX',4) | strncmp(allLine,'PVRTX',5);
    inputFormat = ['%*s %*d %f %f %f' repmat(' %f',1,nProps)];
    lineStrings = {allLine{lLine}}';
    C = textscan([lineStrings{:}],inputFormat);

    % Organise point data
    % VARIABLES
    %   Seismic interp points
    %       seismicPoints.coords - [N x 3] vector of X-Y-Z point coordinates
    %       seismicPoints.lithID - vector of lithology IDs for each point
    %       seismicPoints.topBottomFlag - vector of top/bottom flags for each point
    % Sort in descending depth order
    if ~zNeg
        % Ensure Z is negative down
        C{3} = -C{3};
    end
    [z, ix] = sort(C{3},'descend');
    seismicPoints.coords = [C{1}(ix) C{2}(ix) C{3}(ix)];
    seismicPoints.lithID = C{3 + seismic.index.lith}(ix);
    seismicPoints.topBottomFlag = C{3 + seismic.index.topBottomFlag}(ix);

    % =========================================================================
    % ASSIGNING MEMORY
    % -------------------------
    % VARIABLES
    %   Seismic interp points
    %       seismicModel3D.X - [numZ x numX x numY] matrix of cell centre X coordinates
    %       seismicModel3D.Y - [numZ x numX x numY] matrix of cell centre Y coordinates
    %       seismicModel3D.Z - [numZ x numX x numY] matrix of cell centre Z coordinates
    %       seismicModel3D.ref - [numZ x numX x numY] matrix of reference properties
    %       seismicModel3D.lb - [numZ x numX x numY] matrix of lower bounds
    %       seismicModel3D.ub - [numZ x numX x numY] matrix of upper bounds
    %       seismicModel3D.hasData - [numZ x numX x numY] matrix of flags indicating wither seismic information is present
    %       seismicModel3D.hasData - [numZ x numX x numY] matrix of flags indicating wither seismic information is present
    %  Seismic interp parameters
    %       completeSeismicUnits - [numZ x numX x numY] matrix of flags controlling how buffers should be applied to each cell:
    %           -1: No seismic info present (can be influenced by buffers)
    %            0: Seismic info present, but unit is not fully defined by a top and a bottom (can only apply buffers to other cells with flag of 0)
    %           >0: Seismic info present, and unit is fully defined by a top and a bottom, so flag is unit ID, (can only apply buffers to other cells with same unit ID)
    fprintf('Assigning memory...\n');
%     seismicModel3D.index = zeros(mesh.numZ, mesh.numX, mesh.numY);
    seismicModel3D.X = zeros(mesh.numZ, mesh.numX, mesh.numY);
    seismicModel3D.Y = zeros(mesh.numZ, mesh.numX, mesh.numY);
    seismicModel3D.Z = zeros(mesh.numZ, mesh.numX, mesh.numY);
    if doProperty.modelTypes.ref
        seismicModel3D.ref = doProperty.default.ref * ones(mesh.numZ, mesh.numX, mesh.numY);
    end
    if doProperty.modelTypes.bounds
        seismicModel3D.lb = doProperty.default.lb * ones(mesh.numZ, mesh.numX, mesh.numY);
        seismicModel3D.ub = doProperty.default.ub * ones(mesh.numZ, mesh.numX, mesh.numY);
    end
    seismicModel3D.hasData = false(mesh.numZ, mesh.numX, mesh.numY);
    completeSeismicUnits = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);

    % Extract the most common cell size.
    modeCellHeight = mode(mesh.widthsZ);

    % =========================================================================
    % PROCESSING POINTS
    % -------------------------
    colCount = 0;
    fprintf('Processing points...\n');
    % Process columns
    for i = 1:mesh.numX,
        lCurrPointsX = seismicPoints.coords(:,1) >= mesh.edgesX(i) & seismicPoints.coords(:,1) <= mesh.edgesX(i + 1);
        if any(lCurrPointsX)
            for j = 1:mesh.numY,
                lCurrPoints = lCurrPointsX & seismicPoints.coords(:,2) >= mesh.edgesY(j) & seismicPoints.coords(:,2) <= mesh.edgesY(j + 1);
                if nnz(lCurrPoints) > 0
                    % Note here we store info for every cell in any column
                    % containing seismic points regardless of whether
                    % properties are assigned, because at any time we don't just access the
                    % current cell, but cells above and below the current cell.
                    colCount = colCount + 1;
%                     seismicModel3D.hasData(:,i,j) = 1;
                    seismicModel3D.X(:,i,j) = mesh.centersX(i);
                    seismicModel3D.Y(:,i,j) = mesh.centersY(j);
                    seismicModel3D.Z(:,i,j) = mesh.centersZ;
                    % Get all points in the current column of cells
                    currCoords = seismicPoints.coords(lCurrPoints,:);
                    currTopBaseFlags = seismicPoints.topBottomFlag(lCurrPoints);
                    lithIDs = seismicPoints.lithID(lCurrPoints);

                    % Find changes within the column. Contacts are defined either
                    % as: 1) change in lith ID from 1 point to the next; 2) Change
                    % in top/base flag from one point to the next; 3) a gap > 1
                    % cell height between points (this will correspond with either
                    % a change in flag or ID, or will indicate a "missing" change
                    % if the ID and flag are the same. 
                    if nnz(lCurrPoints) > 1
                        lIdChanges = logical(abs(lithIDs(2:end) - lithIDs(1:(end-1))));
                        lFlagChanges = logical(abs(currTopBaseFlags(2:end) - currTopBaseFlags(1:(end-1))));
                        lGap = abs(currCoords(2:end,3) - currCoords(1:(end-1),3)) > modeCellHeight;
                        lChanges = lIdChanges | lFlagChanges | lGap;
                    else
                        lChanges = 0;
                    end

                    % Number of contacts is always 1 greater than number of
                    % changes (a "change" is likely a geological unit)
                    numContacts = 1 + sum(lChanges);
                    % Indices indicating end point in each unit, including the last
                    % (deepest) point in the column.
                    changeIndices = [find(lChanges); length(lithIDs)];

                    % Intialise previous values
                    prevLithID = 0;
                    prevFlag = 0;
                    prevContactDepth = mesh.edgesZ(1);
                    completeSeismicUnits(:,i,j) = 0; % Seismic info present in this column

                    startIndex = 1;
                    allIndexes = (1:length(lithIDs))';
                    % Loop through each contact
                    for currContact = 1:numContacts,
                        currLith.ID = lithIDs(startIndex);
                        % Ensure properties exist for this unit
                        if any(seismic.units.ID == currLith.ID)
                            currLith.flag = currTopBaseFlags(startIndex);

                            % Get the last point in the current unit
                            endIndex = changeIndices(currContact);
                            % Create a logical mask to access all points in the current
                            % contact
                            currLogical = allIndexes >= startIndex & allIndexes <= endIndex;

                            % Calculate the mean depth of the current contact
                            currContactDepth = mean(currCoords(currLogical,3));

                            % =========================================================================
                            % PROCESS EACH SCENARIO OF LITHOLOGICAL RELATIONSHIPS
                            % -------------------------
                            if currLith.flag == 0
                                % Contact is a base
                                if (currContact == 1 || (prevFlag == 0 && (currLith.ID ~= prevLithID)) || (prevFlag == 1 && (currLith.ID == prevLithID)))
                                    % If: contact is the first from top, OR
                                    %     previous contact was a base with a different ID, OR
                                    %     previous contact was a top with the same ID
                                    % Then this is a complete unit.
                                    lZCells = mesh.centersZ >= currContactDepth & mesh.centersZ < prevContactDepth;

        %                             seismicModel3D.index(lZCells,i,j) = currLith.ID;
                                    l = seismic.units.ID == currLith.ID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                    completeSeismicUnits(lZCells,i,j) = currLith.ID;
                                elseif currLith.ID == prevLithID
                                    % A repeated contact of the same unit with the same
                                    % flag. A contact is missing (or not interpreted).
                                    % This is NOT a complete unit
                                    %
                                    % Find the deepest cell center above the
                                    % current contact
                                    lZCells = find(mesh.centersZ >= currContactDepth,1,'last');

        %                             seismicModel3D.index(lZCells,i,j) = currLith.ID;
                                    l = seismic.units.ID == currLith.ID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                end
                                if (prevFlag == 1 && (currLith.ID ~= prevLithID))
                                    % Previous contact was top of a different unit,
                                    % so a contact is missing (either the base of
                                    % the previous unit, or the top of the current
                                    % unit). Fill in a piece of the previous unit
                                    % as well as dealing with the current contact.
                                    % This is NOT a complete unit
                                    lZCells = find(mesh.centersZ < prevContactDepth,1,'first');

        %                             seismicModel3D.index(lZCells,i,j) = prevLithID;
                                    l = seismic.units.ID == prevLithID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                end
                                % Autofill bottom unit if appropriate
                                if currContact == numContacts && seismic.autofill.doBottom
                                    % This is a complete unit
                                    lZCells = mesh.centersZ < currContactDepth;

        %                             seismicModel3D.index(lZCells,i,j) = seismic.autofill.bottomID;
                                    l = seismic.units.ID == seismic.autofill.bottomID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                    completeSeismicUnits(lZCells,i,j) = seismic.autofill.bottomID;
                                end                            
                            else
                                % Contact is a top
                                if (currContact > 1 && prevFlag == 1)
                                    if (currLith.ID == prevLithID)
                                        % A repeated contact of the same unit with the same
                                        % flag. A contact is missing (not interpreted)
                                        % This is NOT a complete unit
                                        lZCells = find(mesh.centersZ < prevContactDepth,1,'first');

        %                                 seismicModel3D.index(lZCells,i,j) = prevLithID;
                                    else
                                        % If: contact is not the first AND
                                        %     previous flag was also a top, AND
                                        %     lith ID is different from the last
                                        % Then this is a complete unit defined by a
                                        % top above and a top below
                                        lZCells = mesh.centersZ >= currContactDepth & mesh.centersZ < prevContactDepth;

        %                                 seismicModel3D.index(lZCells,i,j) = prevLithID;
                                        completeSeismicUnits(lZCells,i,j) = prevLithID;
                                    end     
                                    % Assign properties to the unit regardless of the above outcome
                                    l = seismic.units.ID == prevLithID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                end
                                if currContact == numContacts
                                    % Contact is the last in the column, so handle it
                                    % no matter what else was done.
                                    % This is a complete unit
                                    lZCells = mesh.centersZ < currContactDepth;

        %                             seismicModel3D.index(lZCells,i,j) = currLith.ID;
                                    l = seismic.units.ID == currLith.ID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                    completeSeismicUnits(lZCells,i,j) = currLith.ID;
                                end
                                % Autofill top unit if appropriate
                                if currContact == 1 && seismic.autofill.doTop
                                    % This is a complete unit
                                    lZCells = mesh.centersZ >= currContactDepth;

        %                             seismicModel3D.index(lZCells,i,j) = seismic.autofill.topID;
                                    l = seismic.units.ID == seismic.autofill.topID;
                                    if doProperty.modelTypes.ref
                                        seismicModel3D.ref(lZCells,i,j) = seismic.units.ref(l);
                                    end
                                    if doProperty.modelTypes.bounds
                                        seismicModel3D.lb(lZCells,i,j) = seismic.units.lb(l);
                                        seismicModel3D.ub(lZCells,i,j) = seismic.units.ub(l);
                                    end
                                    seismicModel3D.hasData(lZCells,i,j) = true;
                                    completeSeismicUnits(lZCells,i,j) = seismic.autofill.topID;
                                end                            
                            end
                        end
                        
                        % Update positions
                        startIndex = endIndex + 1;
                        prevLithID = currLith.ID;
                        prevFlag = currLith.flag;
                        prevContactDepth = currContactDepth;
                    end
                end
            end
        end
    end
    fprintf('  Seismic points found in %d/%d columns.\n', colCount, mesh.numX * mesh.numY);

    % Outputs for testing
%     fid = fopen('seismicIDs.txt','wt');
%     fprintf(fid,'%d\n', seismicModel3D.index(:));
%     fclose(fid);
%     fid = fopen('seismicRefs.txt','wt');
%     fprintf(fid,'%f\n', seismicModel3D.ref(:));
%     fclose(fid);
    fid = fopen('seismicComplete.txt','wt');
    fprintf(fid,'%d\n', completeSeismicUnits(:));
    fclose(fid);

    % Extract the coordinates and values for only those cells containing seismic
    % constraints
    fprintf('Finalising results...\n');
    returnSeismic.coords = [seismicModel3D.X(seismicModel3D.hasData(:)) seismicModel3D.Y(seismicModel3D.hasData(:)) seismicModel3D.Z(seismicModel3D.hasData(:))];
    if doProperty.modelTypes.ref
        returnSeismic.ref = seismicModel3D.ref(seismicModel3D.hasData(:));
    else
        returnSeismic.ref = [];
    end
    if doProperty.modelTypes.bounds
        returnSeismic.lb = seismicModel3D.lb(seismicModel3D.hasData(:));
        returnSeismic.ub = seismicModel3D.ub(seismicModel3D.hasData(:));
    else
        returnSeismic.lb = [];
        returnSeismic.ub = [];
    end
end

function [files] = userInput_getSeismicFiles(loadOptions)
    global optionsLogFid

    % =========================================================================
    % GET DEFAULTS
    % -------------------------
    % Set defaults
    files.gocadFile = [pwd '\'];
    files.defFile = [];
    if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmSeismicOptions.mat')), 'files'))),
        % Load files options if they exist - if not, the default values are applied.
        load(fullfile(pwd,'bmSeismicOptions.mat'), 'files')
    end

    % get Gocad file name
    fprintf('Get user options...\n');
    inputdlg_title = 'X.0.0: Seismic/cross-section interpretation data file';
    [filename,pathname] = uigetfile({'*.*','All files (*.*)';
                                     '*.vs','Gocad points (*.vs)';
                                     '*.pl','Gocad curves (*.pl)';
                                     '*.ts','Gocad surfaces (*.ts)'},inputdlg_title, files.gocadFile);
    if(isequal(filename,0))
        error('  User cancelled Gocad file');
    end
    files.gocadFile = fullfile(pathname, filename);
    
    % Print options to log file
    writeDialogtoLogFile(inputdlg_title, {'Filename:'}, {files.gocadFile});

    inputdlg_title = 'X.1.0: Seismic/cross-section interpretation lithology definition file';
    if (exist(files.defFile, 'file') ~= 2)
        files.defFile = pathname;
    end
    [filename,pathname] = uigetfile('*.txt',inputdlg_title, files.defFile);
    if(isequal(filename,0))
        error('  User cancelled Gocad file');
    end
    files.defFile = fullfile(pathname, filename);

    % Print options to log file
    writeDialogtoLogFile(inputdlg_title, {'Filename:'}, {files.defFile});

    if (loadOptions || exist(fullfile(pwd,'bmSeismicOptions.mat'), 'file') == 2)
        save bmSeismicOptions.mat files -append
    else
        save bmSeismicOptions.mat files
    end

    
function [autofill] = userInput_getSeismicAutofill(unitlabels, loadOptions)
    global optionsLogFid

    % =========================================================================
    % GET DEFAULTS
    % -------------------------
    if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmSeismicOptions.mat')), 'autofillOptions'))),
        load(fullfile(pwd,'bmSeismicOptions.mat'), 'autofillOptions')
    else
        % Set defaults
        autofillOptions = {'No';1;1};
    end

    % =========================================================================
    % CHECK IF AUTO-FILL IS REQUIRED
    % -------------------------
    button = questdlg('Do you wish to automatically fill cells above the first ''top'' contact or below the last ''bottom'' contact? The new units must already be defined in the seismic definition file.','X.2.0: Enable auto-fill','Yes','No',autofillOptions{1});
    autofillOptions{1} = button;
    if strcmp(button,'No'),
        % Disable top and bottom auto-fill
        autofill.doTop = 0;
        autofill.doBottom = 0;
    else
        % prompt for top unit ID
        listdlg_title = sprintf('X.2.1: Auto-fill top lithology ID:');
        listdlg_prompts = [unitlabels; {'None'}];
        [autofill.topID,ok] = listdlg('ListString',listdlg_prompts,...
                                 'SelectionMode','single',...
                                 'ListSize',[300 200],...
                                 'InitialValue',autofillOptions{2},...
                                 'Name',listdlg_title,...
                                 'PromptString',{'Which unit should be filled above';'the first ''top'' contact?'});
        if ~ok || isempty(autofill.topID)
            error('MATLAB:UserCancelled','User cancelled.');
        end
        % Check if user selected 'None' to turn off top auto-fill
        if autofill.topID == length(listdlg_prompts)
            autofill.doTop = 0;
        else
            autofill.doTop = 1;
        end
        autofillOptions{2} = autofill.topID;
        
        % Print options to log file
        writeDialogtoLogFile(listdlg_title, {'Autofill top unit:'}, listdlg_prompts(autofill.topID));
        
        % prompt for bottom unit ID
        listdlg_title = sprintf('X.2.2: Auto-fill bottom lithology ID:');
        [autofill.bottomID,ok] = listdlg('ListString',listdlg_prompts,...
                                 'SelectionMode','single',...
                                 'ListSize',[300 200],...
                                 'InitialValue',autofillOptions{3},...
                                 'Name',listdlg_title,...
                                 'PromptString',{'Which unit should be filled below';'the last ''bottom'' contact?'});
        if ~ok || isempty(autofill.bottomID)
            error('MATLAB:UserCancelled','User cancelled.');
        end
        % Check if user selected 'None' to turn off bottom auto-fill
        if autofill.bottomID == length(listdlg_prompts)
            autofill.doBottom = 0;
        else
            autofill.doBottom = 1;
        end
        autofillOptions{3} = autofill.bottomID;

        % Print options to log file
        writeDialogtoLogFile(listdlg_title, {'Autofill top unit:'}, listdlg_prompts(autofill.bottomID));
    end
    
    % Save geology unit options for next time
    if loadOptions
        save bmSeismicOptions.mat autofillOptions -append
    else
        save bmSeismicOptions.mat autofillOptions
    end

function [index] = userInput_getSeismicPropIndices(props)
    global optionsLogFid
    
    listdlg_title = sprintf('X.3.0: Property indicating lithology ID:');
    listdlg_prompts = props;
    [index.lith,ok] = listdlg('ListString',listdlg_prompts,...
                             'SelectionMode','single',...
                             'ListSize',[300 200],...
                             'InitialValue',1,...
                             'Name',listdlg_title,...
                             'PromptString',{'Which property indicates the lithology ID?'});
    if ~ok || isempty(index.lith)
        error('MATLAB:UserCancelled','User cancelled.');
    end

    % Extract base/top flag if only 2 properties
    mask = true(size(props));
    mask(index.lith) = 0;
    if length(props) == 2
        index.topBottomFlag = find(mask,1,'first');
    else
        % prompt for base/top flag if > 2 properties
        listdlg_title = sprintf('X.3.1: Property indicating base (0) or top (1):');
        listdlg_prompts = props(mask);
        [tempIdx,ok] = listdlg('ListString',listdlg_prompts,...
                                 'SelectionMode','single',...
                                 'ListSize',[300 200],...
                                 'InitialValue',1,...
                                 'Name',listdlg_title,...
                                 'PromptString',{'Which property indicates whether points';'represent the top or bottom of the unit?'});
        if ~ok || isempty(tempIdx)
            error('MATLAB:UserCancelled','User cancelled.');
        end

        % find the currect index in the full property list
        index.topBottomFlag = find(strcmp(props, listdlg_prompts(tempIdx)),1,'first');
    end    
        
    


