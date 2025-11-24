function [ok, MB_state, geologyModel3D] = defineGeologyModel(MB_state, geologyModel3D, mesh, doProperty, crop)
% DEFINEGEOLOGYMODEL Reads UBC-GIF geology model definitions.
%
% Read geology model and definition file and use them to populate default
% properties throughout the model volume.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

numCells = mesh.numX * mesh.numY * mesh.numZ;

% =========================================================================
% GET GEOLOGY MODEL OPTIONS
% -------------------------
% Get geology model filenames
% VARIABLES
%   Geology model files
%       geologyModel.files.modelFile - file name of UBC-GIF model file with geology IDs
%       geologyModel.files.defFile - file name of text file linking geology IDs to geology parameters & properties
% geologyModel.files = userInput_getGeolModelOptions(loadOptions);
[ok, MB_state, geologyModel.files, inputGeologyModel.idV] = userInput_processGeologyDialog(MB_state, numCells);
if ~ok
    geologyModel3D.files = [];
    return;
end

writeLog('Geology model containing %d cells read from: %s\n', numel(inputGeologyModel.idV), geologyModel.files.modelFile);

% =========================================================================
% READ GEOLOGY MODEL
% -------------------------
% VARIABLES
%   Geology model
%       inputGeologyModel.idV - vector of geology IDs from UBC-GIF model file
%       inputGeologyModel.list - list of unique geology IDs in model file
% disp('Open UBC-GIF model file (geology model)...');
% if(~exist(geologyModel.files.modelFile, 'file') == 2),
%     [filename,pathname] = uigetfile({'*.txt';'*.mod'},'Select UBC-GIF geology model file');
%     if(isequal(filename,0))
%         error('MATLAB:definegeologyModel:FileError','  Cannot open file "%s"', filename);
%     end
%     geologyModel.files.modelFile = fullfile(pathname, filename);
%     writeLog('  Geology model file updated to: %s\n', geologyModel.files.modelFile);
% end
% 
% disp('Read UBC-GIF model file (geology model)...');
% inputGeologyModel.idV = load(geologyModel.files.modelFile);
% numLines = length(inputGeologyModel.idV);
% if(numLines ~= numCells)
%     error('MATLAB:defineGeologyModel:InvalidGeologyDefinitions','  Expecting %d lines, not %d', numCells, numLines);
% end
inputGeologyModel.list = unique(inputGeologyModel.idV);
writeLog('Geology model contains %d unique unit IDs.\n', numel(inputGeologyModel.list));
if any(inputGeologyModel.list == 0)
    writeLog('WARNING: Geology definition contains %.0f cells of ID==''0''; this is usually reserved for "cover".\n', nnz(inputGeologyModel.idV == 0));
end

% =========================================================================
% READ GEOLOGY MODEL DEFINITIONS
% -------------------------
% VARIABLES
%   Geology model definition
%       geologyModelDef.id - list of geology IDs in definition file
%       geologyModelDef.ref - list of reference properties for each geology ID
%       geologyModelDef.lb - list of lower bounds for each geology ID
%       geologyModelDef.ub - list of upper bounds for each geology ID
%       geologyModelDef.ws - list of smallness weights for each geology ID
% disp('Open geology model definition file...');
% if(~exist(geologyModel.files.defFile, 'file') == 2),
%     [filename,pathname] = uigetfile({'*.txt'},'Select geology model definition file');
%     if(isequal(filename,0))
%         error('  Cannot open file "%s"', filename);
%     end
%     geologyModel.files.defFile = fullfile(pathname, filename);
%     writeLog('  Geology model definition file updated to: %s\n', geologyModel.files.defFile);
% end

disp('Read geology model definition file...');
fid = fopen(geologyModel.files.defFile,'r');
C = textscan(fid, '%f%f%f%f%f%*s','delimiter','\t\b','headerlines',1,'commentstyle','%','multipleDelimsAsOne',1);
fclose(fid);
geologyModelDef.id = C{1};
% Convert properties if required
geologyModelDef.lb = C{2} .* doProperty.definition.conversionFactor;
geologyModelDef.ref = C{3} .* doProperty.definition.conversionFactor;
geologyModelDef.ub = C{4} .* doProperty.definition.conversionFactor;
geologyModelDef.ws = C{5};
numGeologyDefs = length(geologyModelDef.id);

writeLog('Geology model definitions read from: %s\n', geologyModel.files.defFile);
writeLog('Geology model definition has properties for %d unit IDs.\n', numGeologyDefs);

% Check the number of geology unit definitions
if(numGeologyDefs > length(inputGeologyModel.list))
    error('MATLAB:defineGeologyModel:InvalidGeologyDefintions','Expecting definitions for %d units, not %d', length(inputGeologyModel.list), numGeologyDefs);
elseif(numGeologyDefs < length(inputGeologyModel.list))
    writeLog('  WARNING: There are %d units in the geology model but only\n    %d in the definition file. Extra units will be skipped.\n', length(inputGeologyModel.list), numGeologyDefs);
end

% Check the geology unit IDs
if any(geologyModelDef.id < 1.0)
    error('MATLAB:defineGeologyModel:InvalidGeologyDefintions','Illegal geology unit IDs < 0 were found.\n');
elseif any(geologyModelDef.id == 0) && any(geologyModel3D.geologyID(:))
    writeLog('  WARNING: Geology unit IDs == 0 were found.\n    Zero is generally reserved for cover rocks which have already been defined.\n');
end

% Check the smallness weights (but do nothing).
if any(geologyModelDef.ws < 1.0)
    writeLog('  WARNING: Smallness (Ws) values < 1 were found.   These are not advised.');
end

% =========================================================================
% SET GEOLOGY MODEL PROPERTIES
% -------------------------
disp('Assigning properties to geology model...');
% Preallocate memory by assigning default properties to the geology model
% if doProperty.modelTypes.ref
%     if isempty(geologyModel3D.ref)
%         geologyModel3D.ref = doProperty.default.ref * ones(numCells,1);
%         geologyModel3D.ws = doProperty.default.ws * ones(numCells,1);
%     else
%         geologyModel3D.ref = geologyModel3D.ref(:);
%         geologyModel3D.ws = geologyModel3D.ws(:);
%     end
% end
% if doProperty.modelTypes.bounds
%     if isempty(geologyModel3D.lb)
%         geologyModel3D.lb = doProperty.default.lb * ones(numCells,1);
%         geologyModel3D.ub = doProperty.default.ub * ones(numCells,1);
%     else
%         geologyModel3D.lb = geologyModel3D.lb(:);
%         geologyModel3D.ub = geologyModel3D.ub(:);
%     end
% end
% if isempty(geologyModel3D.geologyID)
%     geologyModel3D.geologyID = -1 * ones(numCells,1);
% else
%     geologyModel3D.geologyID = geologyModel3D.geologyID(:);
% end
% noDataCount = 0;

% Loop through each geology unit definition
for i = 1:numGeologyDefs,
    % Find which cells are in this geology unit
    lCurrGeolUnit = (inputGeologyModel.idV == geologyModelDef.id(i) & geologyModel3D.geologyID(:) < 0);
    % Update those cells with the relevant properties
    geologyModel3D.geologyID(lCurrGeolUnit) = geologyModelDef.id(i);
    if doProperty.modelTypes.ref
        geologyModel3D.ref(lCurrGeolUnit) = geologyModelDef.ref(i);
        geologyModel3D.ws(lCurrGeolUnit) = geologyModelDef.ws(i);
    end
    if doProperty.modelTypes.bounds
        geologyModel3D.lb(lCurrGeolUnit) = geologyModelDef.lb(i);
        geologyModel3D.ub(lCurrGeolUnit) = geologyModelDef.ub(i);
    end
end

% SUPERCEEDED: 16 FEB 2008.
% Although it appears nice to define the geology units by their geology
% codes, so many geology codes might be grouped together by the translation
% table that extremely tight bounds are assigned to the geology model with
% low reliability (and low smallness weights). This is inappropriate
% because bounds are more restrictive than smallness weights, and it would
% lead to large volumes of the model having extremely tight bounds.
% for i = 1:numGeologyDefs,
%     % Find which cells are in this geology unit
%     lCurrGeolUnit = (inputGeologyModel.idV == geologyModelDef.id(i) & geologyModel3D.geologyID(:) < 0);
%     if any(lCurrGeolUnit)
%         % Find the index to the rock code in the lookup table
%         ind = strcmp(geologyModelDef.code(i), allProperties.geologyCodes);
%         nInds = nnz(ind);
%         if nInds == 1,
%             % If the rock code is found
%             if doProperty.modelTypes.ref
%                 geologyModel3D.ref(lCurrGeolUnit) = allProperties.ref(ind);
%                 geologyModel3D.ws(lCurrGeolUnit) = geologyModelDef.ws(i);
%             end
%             if doProperty.modelTypes.bounds && ~isnan(allProperties.lb(ind))
%                 geologyModel3D.lb(lCurrGeolUnit) = allProperties.lb(ind);
%                 geologyModel3D.ub(lCurrGeolUnit) = allProperties.ub(ind);
%             end
%             geologyModel3D.geologyID(lCurrGeolUnit) = geologyModelDef.id(i);
%         else
%             if noDataCount == 0
%                 str = sprintf('  UNRECOGNISED GEOLOGY LABELS IN GEOLOGY MODEL FILE.\n    (Add these to the manual property defintion file)\n');
%                 fprintf('  %s\n', str);
%                 writeLog('%s\n', str);
%             end
%             str = sprintf('    %s\n', geologyModelDef.code{i});
%             fprintf('  %s\n', str);
%             writeLog('%s\n', str);
%             noDataCount = noDataCount + 1;
%         end
%     end
% end

% =========================================================================
% RESHAPING GEOLOGY MODEL VECTORS
% -------------------------
% Convert the vectors into 3D matrices
% if doProperty.modelTypes.ref
%     geologyModel3D.ref = reshape(geologyModel3D.ref,mesh.numZ,mesh.numX,mesh.numY);
%     geologyModel3D.ws = reshape(geologyModel3D.ws,mesh.numZ,mesh.numX,mesh.numY);
% else
%     geologyModel3D.ref = [];
%     geologyModel3D.ws = [];
% end
% if doProperty.modelTypes.bounds
%     geologyModel3D.lb = reshape(geologyModel3D.lb,mesh.numZ,mesh.numX,mesh.numY);
%     geologyModel3D.ub = reshape(geologyModel3D.ub,mesh.numZ,mesh.numX,mesh.numY);
% else
%     geologyModel3D.lb = [];
%     geologyModel3D.ub = [];
% end
% geologyModel3D.geologyID = reshape(geologyModel3D.geologyID,mesh.numZ,mesh.numX,mesh.numY);

% =========================================================================
% CROPPING
% -------------------------
% Crop the model to remove non-default values outside the core volume.
geologyModel3D = crop3DModel(geologyModel3D, [], mesh, doProperty, crop);


% =========================================================================
% GET GEOLOGY MODEL OPTIONS
% -------------------------
% function [files] = userInput_getGeolModelOptions(loadOptions)
%     global optionsLogFid
% 
%     % Set input dialog options
%     options.Resize='on';
%     options.WindowStyle='normal';
%     options.Interpreter='tex';
% 
%     % =========================================================================
%     % GET DEFAULTS
%     % -------------------------
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmGeologyModelOptions.mat')), 'geologyModelOptions'))),
%         load(fullfile(pwd,'bmGeologyModelOptions.mat'), 'geologyModelOptions');
%     else
%         % Set defaults
%         geologyModelOptions = {'geologyModel3D.txt';'geologyModelDef.txt';'Y'};
%     end
% 
%     % =========================================================================
%     % GET GEOLOGY MODEL OPTIONS
%     % -------------------------
%     disp('Get user options...');
%     inputdlg_title = '7.0.0: Geological model options';
%     inputdlg_prompts = {'{\bfPath to UBC-GIF geology model file}. This contains a unique index indicating which geological unit each cell belongs to. Every cell must be assigned a geology index, but those indexes not listed in the geology model definition file will be ignored:';...
%         '{\bfPath to geology definition file}. This text file links the geology model indices to estimates of the physical properties for each geology unit:'};
%     values = inputdlg(inputdlg_prompts,inputdlg_title,1,geologyModelOptions,options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts, values)
% 
%     geologyModelOptions = values;
%     files.modelFile = values{1};
%     files.defFile = values{2};
% 
%     % Save geology unit options for next time
%     if loadOptions || exist(fullfile(pwd,'bmGeologyModelOptions.mat'), 'file') == 2
%         save bmGeologyModelOptions.mat geologyModelOptions -append
%     else
%         save bmGeologyModelOptions.mat geologyModelOptions
%     end

function [ok, MB_state, files, model] = userInput_processGeologyDialog(MB_state, numCells)

[ok, MB_state, model] = dialogBox_geologyModel(MB_state, numCells);
if ~ok
    files = [];
    model = [];
    return;
end

files.modelFile = MB_state.data.geology.modelFilename;
files.defFile = MB_state.data.geology.defFilename;

save('bmBuildModel.mat', 'MB_state');

