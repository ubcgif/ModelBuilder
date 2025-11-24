function [ok, MB_state, topo, domainModel3D, ellipsoids, doPaint] = defineDomainModel(MB_state, domainModel3D, doPaint, mesh, doProperty, crop, topo)
% DEFINEDOMAINMODEL Reads UBC-GIF domain definitions and adds cover layer.
%
% Read domain model and definition file and use them to populate default
% properties throughout the model volume. Optionally overprints the model with a cover
% sequence over the top. 
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Define return variables (in case of user quiting)
ellipsoids = [];

% =========================================================================
% PRELIMINARY CHECKS
% -------------------------
% if isempty(topoModel)
%     hasModel = 0;
% else
%     hasModel = 1;
% end
% 
% % Test whether options file exists
% if(exist(fullfile(pwd,'bmDomainsOptions.mat'), 'file') == 2),
%     loadOptions = 1;
% else
%     loadOptions = 0;
% end

numCells = mesh.numX * mesh.numY * mesh.numZ;

% =========================================================================
% SET DOMAIN OPTIONS
% -------------------------
% Load previously used options (if available)
% VARIABLES
%   Domains files
%       domains.files.modelFile - file name of UBC-GIF model file with domain IDs
%       domains.files.defFile - file name of text file linking domain IDs to domain parameters & properties
%       domains.files.orientFile - file name of text file indicating the orientations associated with each domain ID
%   Domain cover unit parameters
%       domains.coverUnit.depth - thickness (m) of cover unit below topographic surface
%       domains.coverUnit.lengthX - Length scale in the east-west direction for the cover unit
%       domains.coverUnit.lengthY - Length scale in the north-south direction for the cover unit
%       domains.coverUnit.lengthZ - Length scale in the vertical direction for the cover unit
%   Domain cover unit properties
%       domains.coverUnit.ref - default reference property for cover unit
%       domains.coverUnit.ws - default smallness weight for cover unit
%       domains.coverUnit.lb - default lower bound for the cover unit
%       domains.coverUnit.ub - default upper bound for the cover unit
%   Domain cover unit orientations (for defining ellipsoid buffers)
%       domains.coverOrient.strike - dominant strike 
%       domains.coverOrient.dip - dominant dip
%       domains.coverOrient.pitch - dominant pitch
%       domains.coverOrient.bAxisProportion - length of intermediate axis as proportion of major (a) axis
%       domains.coverOrient.cAxisProportion - length of minor axis as proportion of major (a) axis
%     [ok, MB_state, domains.files, doPaint] = userInput_getDomainOptions(MB_state, doPaint, loadOptions);
[ok, MB_state, domains, doPaint] = userInput_processDomainsDialog(MB_state, mesh, doProperty, doPaint);
if ~ok
    return;
end

% =========================================================================
% GET TOPO MODEL (IF NECASSARY)
% -------------------------
if doPaint.cover
    % =========================================================================
    % READ TOPO MODEL
    % -------------------------
    if isfield(topo,'model') && numel(topo.model) >= domains.coverTopo.index
        str = 'already ';
    else
        [ok, topo.model(domains.coverTopo.index)] = readUbcTopoModelFile(domains.coverTopo.filename, mesh, numCells, domains.coverTopo.NDV);
        if ~ok
            return;
        end
        str = '';
    end
    currentTopo = topo.model(domains.coverTopo.index);
    writeLog('  Topography %sloaded from: %s\n', str, currentTopo.filename);
end

% =========================================================================
% READ DOMAIN MODEL
% -------------------------
% VARIABLES
%   Domain model
%       domainModel.idV - vector of domain IDs in the model
%       domainModel.list - list of unique domain IDs in the model file
[ok, MB_state, domains, domainModel] = readDomainModelFile(MB_state, domains, numCells);
if ~ok
    return
end

% =========================================================================
% READ DOMAIN DEFINITIONS
% -------------------------
% VARIABLES
%   Domain definitions
%       domainDef.id - list of domain IDs in definition file
%       domainDef.lb - list of lower bounds values in definition file
%       domainDef.ref - list of reference property values in definition file
%       domainDef.ub - list of upper bounds values in definition file
%       domainDef.ws - list of smallness weights in definition file
%       domainDef.lengthX - list of east-west length scales in definition file
%       domainDef.lengthY - list of north-south length scales in definition file
%       domainDef.lengthZ - list of vertical length scales in definition file

% Check domain definition file exists
[ok, MB_state, domainDef, numDomainDefs] = readDomainDefinitionFile(MB_state, domains, doProperty, length(domainModel.list));
if ~ok
    return
end

% =========================================================================
% READ DOMAIN ORIENTATIONS DEFINITIONS
% -------------------------
% VARIABLES
%   Domain orientations
%       domainsOrient.id - list of domain IDs in orientation file
%       domainsOrient.strike - list of strike orientations in orientation file
%       domainsOrient.dip - list of dip orientations in orientation file
%       domainsOrient.pitch - list of pitch orientations in orientation file
%       domainsOrient.bAxisProportion - list of ellipsoid intermediate axis lengths as proportion of major axis (a) length
%       domainsOrient.cAxisProportion - list of ellipsoid minor axis lengths as proportion of major axis (a) length

if doPaint.doBuffers
    if(exist(domains.files.orientFile, 'file') == 2),
        [ok, MB_state, ellipsoids, domainsOrient, numOrients] = readDomainOrientationsFile(MB_state, domains, domainModel, ellipsoids);
    else
        writeLog('\nNo domain orientations assigned. Will use the same buffer orientation for all domains.\n');
        numOrients = 0;
        % Flag that some cells weren't assigned orientations, so prompt later for default orientation
        ellipsoids.needDefaultEllipsoid = true;
    end
else
    domainsOrient = [];
    numOrients = 0;
    ellipsoids.needDefaultEllipsoid = false;
end

% =========================================================================
% SET DOMAIN PROPERTIES
% -------------------------
% Preallocate memory for smoothness weights from length scales (if required)
if doProperty.modelTypes.weights
    tempAlphaModel3D.x = ones(mesh.numZ, mesh.numX, mesh.numY);
    tempAlphaModel3D.y = ones(mesh.numZ, mesh.numX, mesh.numY);
    tempAlphaModel3D.z = ones(mesh.numZ, mesh.numX, mesh.numY);
else
    tempAlphaModel3D = [];
end

% Loop through each domain definition
for i = 1:numDomainDefs,
    % Find which cells are in this domain
    currDomain = (domainModel.idV == domainDef.id(i));
    % Update those cells with the relevant properties
    if doProperty.modelTypes.ref
        domainModel3D.ref(currDomain) = domainDef.ref(i);
        domainModel3D.ws(currDomain) = domainDef.ws(i);
    end
    if doProperty.modelTypes.weights
        tempAlphaModel3D.x(currDomain) = domainDef.lengthX(i);
        tempAlphaModel3D.y(currDomain) = domainDef.lengthY(i);
        tempAlphaModel3D.z(currDomain) = domainDef.lengthZ(i);
    end
    if doProperty.modelTypes.bounds
        domainModel3D.lb(currDomain) = domainDef.lb(i);
        domainModel3D.ub(currDomain) = domainDef.ub(i);
    end
    % HACK: if manually defined domain actually corresponds to cover we
    % might want to ignore drilling geology logs in that domain!
%     if domainDef.id(i) == 2
%         doPaint.geologyLogsInCoverDomain = false;
%         domainModel3D.geologyID(currDomain) = 0;
%     end
end

% =========================================================================
% RESHAPING DOMAIN VECTORS
% -------------------------
% Convert the vectors into 3D matrices
% if doProperty.modelTypes.ref
%     domainModel3D.ref = reshape(modelDomainsV.ref,mesh.numZ,mesh.numX,mesh.numY);
%     domainModel3D.ws = reshape(modelDomainsV.ws,mesh.numZ,mesh.numX,mesh.numY);
% else
%     domainModel3D.ref = [];
%     domainModel3D.ws = [];
% end
% if doProperty.modelTypes.bounds
%     domainModel3D.lb = reshape(modelDomainsV.lb,mesh.numZ,mesh.numX,mesh.numY);
%     domainModel3D.ub = reshape(modelDomainsV.ub,mesh.numZ,mesh.numX,mesh.numY);
% else
%     domainModel3D.lb = [];
%     domainModel3D.ub = [];
% end
% geologyID flags which cells are associated with geological units. In
% general this is set to -1 for domainModel. But the cover domain (if used) is flagged as 0.
% If using buffers, then buffers will cross domain boundaries, except the 
% boundary with the cover domain, but won't cross geological boundaries
% domainModel3D.geologyID = -1 * ones(mesh.numZ,mesh.numX,mesh.numY);
% domainModel3D.geologyID = reshape(modelDomainsV.geologyID,mesh.numZ,mesh.numX,mesh.numY);

% =========================================================================
% ASSIGN WEATHERING PROPERTIES TO COVER LAYER
% -------------------------
if doPaint.cover,
    for i = 1:mesh.numX,
        for j = 1:mesh.numY,
            % Find the first below ground cell
            topInd = find(currentTopo.isGround3D(:,i,j), 1, 'first');
            if isempty(topInd)
                topInd = 1;
            end
            % Calculate depth of map below surface (for basement maps)
            botElev = mesh.edgesZ(topInd) - domains.coverUnit.depth;
            % Find the first cell center that is below the map surface and
            % store coordinates and indices. NOTE: Coordinates are stored
            % X-Y-Z, but indices are stored in model form Z-X-Y.
            botInd = find(mesh.centersZ >= botElev, 1, 'last');
%             if isempty(botInd)
%                 botInd = 1;
%             end
            zV = 1:botInd;
            if doProperty.modelTypes.ref
                domainModel3D.ref(zV,i,j) = domains.coverUnit.ref;
                domainModel3D.ws(zV,i,j) = domains.coverUnit.ws;
            end
            if doProperty.modelTypes.weights
                tempAlphaModel3D.x(zV,i,j) = domains.coverUnit.lengthX;
                tempAlphaModel3D.y(zV,i,j) = domains.coverUnit.lengthY;
                tempAlphaModel3D.z(zV,i,j) = domains.coverUnit.lengthZ;
            end
            if doProperty.modelTypes.bounds
                domainModel3D.lb(zV,i,j) = domains.coverUnit.lb;
                domainModel3D.ub(zV,i,j) = domains.coverUnit.ub;
            end
            % The domain ID zero is reserved for the weathered domain if used.
            domainModel3D.geologyID(zV,i,j) = 0;
        end
    end
end

% =========================================================================
% CALCULATE AND ASSIGN BUFFER ELLIPSOIDS
% -------------------------
% VARIABLES
%  Ellipsoid definition parameters (for buffers)
%      ellipsoids.needDefaultEllipsoid - flag to indicate whether some cells have not been defined a buffer orientation - user will be asked for the info later
%      ellipsoids.id - [numZ x numX x numY] matrix indicating which ellipsoid definition to use in each model cell
%      ellipsoids.aLengthMajorAxis - List of lengths of the major axes in each ellipsoid definition as proportion of major axis length (always 1 here)
%      ellipsoids.bLengthInterAxis - List of lengths of the intermediate axes in each ellipsoid definition as proportion of major axis length
%      ellipsoids.aLengthMajorAxis - List of lengths of the minor axes in each ellipsoid definition as proportion of major axis length
%      ellipsoids.ellipsoidAxes_in_cartesianSpace - [3 x 3 x numEllipsods] matrix indicating ellipsoid axes in cartesian coordinates (each column is an axis, each page is an ellipsoid)
if doPaint.doBuffers
    % Allocate storage and ellipsoid properties for individual domains
    % including the cover unit. Any cells that are not part of a domain
    % or the cover unit will be default default spherical buffers here, but
    % will be given user-assigned orientations later when the buffer sizes
    % are defined.
    % Find the number of required ellipsoid definitions. Equals 1 default
    % , + numOrients, + 1 if doing cover
    numEllipsoids = 1 + numOrients;
    if doPaint.cover
        numEllipsoids = numEllipsoids + 1;
    end

    % Pre-allocate memory and assign default values for a sphere. This is
    % the default, but the user gets an oportunity to change this later.
    ellipsoids.id = ones(mesh.numZ,mesh.numX,mesh.numY);
    ellipsoids.aLengthMajorAxis = ones(numEllipsoids,1);
    ellipsoids.bLengthInterAxis = ones(numEllipsoids,1);
    ellipsoids.cLengthMinorAxis = ones(numEllipsoids,1);
    ellipsoids.ellipsoidAxes_in_cartesianSpace = repmat(eye(3), [1 1 numEllipsoids]);
    currEllipsoidDef = 2;

    % Loop through each domain definition
    for i = 1:numOrients,
        % Find which cells are in this domain
        currDomain = domainModel.idV == domainsOrient.id(i);

        % Mark which cells have this ellipsoid definition
        ellipsoids.id(currDomain) = currEllipsoidDef;

        % Calculate ellipsoid definition
        ellipsoids.bLengthInterAxis(currEllipsoidDef) = domainsOrient.bAxisProportion(i);
        ellipsoids.cLengthMinorAxis(currEllipsoidDef) = domainsOrient.cAxisProportion(i);
        ellipsoids.ellipsoidAxes_in_cartesianSpace(:,:,currEllipsoidDef) = ...
            defineEllipsoid(domainsOrient.strike(i), domainsOrient.dip(i), domainsOrient.pitch(i), domainsOrient.bAxisProportion(i), domainsOrient.cAxisProportion(i));

        currEllipsoidDef = currEllipsoidDef + 1;
    end

    % And one last time for the cover unit
    if doPaint.cover
        currDomain = domainModel3D.geologyID == 0;

        % Mark which cells have this ellipsoid definition
        ellipsoids.id(currDomain) = currEllipsoidDef;

        % Calculate ellipsoid definition
        ellipsoids.bLengthInterAxis(currEllipsoidDef) = domains.coverOrient.bAxisProportion;
        ellipsoids.cLengthMinorAxis(currEllipsoidDef) = domains.coverOrient.cAxisProportion;
        ellipsoids.ellipsoidAxes_in_cartesianSpace(:,:,currEllipsoidDef) = ...
            defineEllipsoid(domains.coverOrient.strike, domains.coverOrient.dip, domains.coverOrient.pitch, domains.coverOrient.bAxisProportion, domains.coverOrient.cAxisProportion);
    end
else
    ellipsoids = [];
end

% =========================================================================
% CROPPING
% -------------------------
% Crop the model to remove non-default values outside the core volume.
[domainModel3D, tempAlphaModel3D] = crop3DModel(domainModel3D, tempAlphaModel3D, mesh, doProperty, crop);

% =========================================================================
% CALCULATE WEIGHTING EQUIVALENT ALPHA VALUES. THESE ARE SQUARED, AND NEED
% TO BE DEFINED ON EACH FACE.
% -------------------------
if doProperty.modelTypes.weights
%     domainModel3D.lengthScales.lengthX = ((tempAlphaModel3D.x(:,1:(end-1),:) + tempAlphaModel3D.x(:,2:end,:)) ./ 2);
%     domainModel3D.lengthScales.lengthY = ((tempAlphaModel3D.y(:,:,1:(end-1)) + tempAlphaModel3D.y(:,:,2:end)) ./ 2);
%     domainModel3D.lengthScales.lengthZ = ((tempAlphaModel3D.z(1:(end-1),:,:) + tempAlphaModel3D.z(2:end,:,:)) ./ 2);
    domainModel3D.lengthScales.lengthX = tempAlphaModel3D.x;
    domainModel3D.lengthScales.lengthY = tempAlphaModel3D.y;
    domainModel3D.lengthScales.lengthZ = tempAlphaModel3D.z;
end

% =========================================================================
% GET DOMAIN OPTIONS
% -------------------------
% function [files, doPaint] = userInput_getDomainOptions(doPaint, loadOptions)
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
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmDomainsOptions.mat')), 'domainsOptions'))),
%         load(fullfile(pwd,'bmDomainsOptions.mat'), 'domainsOptions');
%     else
%         % Set defaults
%         domainsOptions = {'domainsmodel.txt';'domainsdef.txt';'domainstrends.txt';'Y'};
%     end
%     % Mask out the domain orientations option if not using buffers.
%     domainMask = true(4,1);
%     if ~doPaint.doBuffers
%         domainMask(3) = 0;
%     end
% 
%     % =========================================================================
%     % GET DOMAIN OPTIONS
%     % -------------------------
%     disp('Get user options...');
%     inputdlg_title = '6.0.0: Domain model options';
%     inputdlg_prompts = {'{\bfPath to UBC-GIF model file of domains}. This contains a unique index indicating which domain each cell belongs to. Every cell must be assigned a domain index, but those indexes not listed in the domain definition file will be ignored:';...
%         '{\bfPath to domain definition file}. This text file links the domain indexes to estimates of the physical properties for each domain:';...
%         '{\bfOPTIONAL: Path to domain orientations definition file}. This text file identifies the shape of the buffer ellipsoid used in each domain. Default buffer ellipsoids will be defined later for cells without a domain or within the cover/weathering domain:';...
%         '{\bfInclude an automatic cover/weathering domain}? This creates an additional domain above some depth in the model, overprinting all others, to represent cover rocks and/or weathering which commonly have unique physical properties. The properties of this domain will be defined later.'};
%     values = inputdlg(inputdlg_prompts(domainMask),inputdlg_title,1,domainsOptions(domainMask),options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts(domainMask), values)
% 
%     % save the input for next time updating only those values that were
%     % used
%     domainsOptions(domainMask) = values;
%     if loadOptions || exist(fullfile(pwd,'bmDomainsOptions.mat'), 'file') == 2
%         save bmDomainsOptions.mat domainsOptions -append
%     else
%         save bmDomainsOptions.mat domainsOptions
%     end
% 
%     % =========================================================================
%     % PROCESS DOMAIN OPTIONS
%     % -------------------------
%     files.modelFile = values{1};
%     files.defFile = values{2};
%     % Skip the orientation file option if not doing buffers
%     entry = values{3};
%     if doPaint.doBuffers
%         files.orientFile = entry;
%         entry = values{4};
%     else
%         files.orientFile = [];
%     end
%     if (entry == 'y' || entry == 'Y')
%         doPaint.cover = 1;
%     else
%         doPaint.cover = 0;
%     end

% function [coverUnit, domains.coverTopo, loadTopoModel, doPaint] = userInput_getCoverDomainOptions(doProperty, doPaint, hasModel, domains.coverTopo, loadOptions, mesh)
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
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmDomainsOptions.mat')), 'topoOptions')) && any(strcmp(who('-file', fullfile(pwd,'bmDomainsOptions.mat')), 'coverProps'))),
%         load(fullfile(pwd,'bmDomainsOptions.mat'), 'topoOptions', 'coverProps');
%         topoOptionsCopy = topoOptions;
%     else
%         % Set defaults
%         topoOptions = {'topomodel.den';'-100';'100'};
%         % Define default cover properties for different property types. In
%         % order, the options are:
%         % 1. Reference property value
%         % 2. Smallness weight
%         % 3. Lower bound
%         % 4. Upper bound
%         % 5. Trust drilling geology logs in cover/weathering domain?
%         defaultLengthScale.x = 2 * median(mesh.widthsX);
%         defaultLengthScale.y = 2 * median(mesh.widthsY);
%         defaultLengthScale.z = 2 * median(mesh.widthsZ);
%         switch doProperty.definition.nameAbbrev
%             case 'den'
%                 coverProps = {'2.1';'2';num2str(defaultLengthScale.x,'%d');num2str(defaultLengthScale.y,'%d');num2str(defaultLengthScale.z,'%d');'1.8';num2str(doProperty.default.ub,'%.2f');'N'};
%             case 'magsus'
%                 coverProps = {'0.0';'2';num2str(defaultLengthScale.x,'%d');num2str(defaultLengthScale.y,'%d');num2str(defaultLengthScale.z,'%d');num2str(doProperty.default.lb,'%.3g');num2str(doProperty.default.ub,'%.3g');'N'};
%             case 'charge'
%                 coverProps = {'0.0';'2';num2str(defaultLengthScale.x,'%d');num2str(defaultLengthScale.y,'%d');num2str(defaultLengthScale.z,'%d');num2str(doProperty.default.lb,'%.3g');num2str(doProperty.default.ub,'%.3g');'N'};
%             case 'cond'
%                 coverProps = {'0.02';'2';num2str(defaultLengthScale.x,'%d');num2str(defaultLengthScale.y,'%d');num2str(defaultLengthScale.z,'%d');num2str(doProperty.default.lb,'%.3g');num2str(doProperty.default.ub,'%.3g');'N'};
%             otherwise
%         end
% 
%         % Create a second copy of topo options so that we don't end up over-writing good values with bad user inputs
%         topoOptionsCopy = topoOptions;
%         if hasModel
%             str = sprintf('ALREADY LOADED %s', domains.coverTopo.filename);
%             topoOptionsCopy(1) = {str};
%             str = sprintf('ALREADY SET TO %.1f', domains.coverTopo.NDV);
%             topoOptionsCopy(2) = {str};
%         end
%     end
% 
%     % Mask out options for reference models or bounds if not being used
%     topoMask = true(11,1);
%     topoMask(4:5) = doProperty.modelTypes.ref;
%     topoMask(6:8) = doProperty.modelTypes.weights;
%     topoMask(9:10) = doProperty.modelTypes.bounds;
%     topoMask(11) = doPaint.drillingLogs;
%     
%     defaultOptions = [topoOptionsCopy; coverProps];
%     
%     inputdlg_title = '6.1.0: Cover/weathering domain options';
%     topoPrompts = {'{\bfPath to UBC-GIF model file of topography OR basement level}. This can be any recovered inversion model that used a topography file and the current mesh. The inversion will have stored a no-data-value in every cell above the topography surface. If an estimate of the model of the basement surface is available it can be used here to define a more detailed base of cover and/or weathering:';...
%         '{\bfModel file no-data-value} (identifies above ground cells):';...
%         '{\bfDepth of cover below topography/basement surface} (metres). If a topography model was supplied rather than a basement surface model, this value should be the depth of cover/weathering below surface. If a basement model is included, this value should usually be zero:';...
%         'Cover/weathering domain: {\bfReference property value}:';...
%         'Cover/weathering domain: {\bfSmallness (Ws) weight}:';...
%         'Cover/weathering domain: {\bfLength scale - east-west}:';...
%         'Cover/weathering domain: {\bfLength scale - north-south}:';...
%         'Cover/weathering domain: {\bfLength scale - vertical}:';...
%         'Cover/weathering domain: {\bfLower bound}:';...
%         'Cover/weathering domain: {\bfUpper bound}:';...
%         '{\bfTrust drilling geology logs in cover/weathering domain}? Geologists sometimes ignore weathering when logging drill core or describing samples and try to identify the pre-weathering rock type. This protolith will have different physical properties from the weathered product, and will bias the model. This option prevents drilling geology logs being applied within the cover/weathering domain.'}; 
%     disp('Get user options...');
%     values = inputdlg(topoPrompts(topoMask),inputdlg_title,1,defaultOptions(topoMask),options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, topoPrompts(topoMask), values)
%     
%     % Only update the filename and above topography data values if the filename
%     % actually exists - avoid storing bad filenames.
%     % Note this usage allows a different topo model to what might have been loaded previously, if required.
%     updateMask = true(3,1);
%     topoModelFile = values{1};
%     if (exist(topoModelFile, 'file') == 2) || ~hasModel
%         loadTopoModel = 1;
%     else
%         loadTopoModel = 0;
%         updateMask(1:2) = 0;
%     end
%     topoOptions(updateMask) = values(updateMask);
% 
%     % Update those options that were set
%     coverProps(topoMask(4:end)) = values(4:end);
% 
%     % Save options for next time
%     if loadOptions || exist(fullfile(pwd,'bmDomainsOptions.mat'), 'file') == 2
%         save bmDomainsOptions.mat topoOptions coverProps -append
%     else
%         save bmDomainsOptions.mat topoOptions coverProps
%     end
%     
%     % Process options
%     if loadTopoModel
%         domains.coverTopo.filename = values{1};
%         domains.coverTopo.NDV = str2double(values{2});
%     end
%     coverUnit.depth = str2double(values{3});
%     if doProperty.modelTypes.ref
%         coverUnit.ref = str2double(values{4});
%         coverUnit.ws = str2double(values{5});
%         n2Skip = 2;
%     else
%         n2Skip = 0;
%     end
%     if doProperty.modelTypes.weights
%         coverUnit.lengthX = str2double(values{4 + n2Skip});
%         coverUnit.lengthY = str2double(values{5 + n2Skip});
%         coverUnit.lengthZ = str2double(values{6 + n2Skip});
%         n2Skip = n2Skip + 3;
%     end
%     if doProperty.modelTypes.bounds
%         % Extract bounds; skip reference and Ws properties if included
%         coverUnit.lb = str2double(values{4 + n2Skip});
%         coverUnit.ub = str2double(values{5 + n2Skip});
%     end
%     % Enforce weathered domain? This option allows the use to specify
%     % whether geology logs should be used in the weathered domain or not.
%     % This is useful because geology logs are often unreliable in weathered
%     % rocks, or geologists have tried to log the protolith rather than the
%     % actually geology.
%     doPaint.geologyLogsInCoverDomain = 0;
%     if doPaint.drillingLogs
%         entry = values{end};
%         if (entry == 'y' || entry == 'Y')
%             doPaint.geologyLogsInCoverDomain = 1;
%         end
%     end
    
% =========================================================================
% GET COVER ORIENTATIONS
% -------------------------
% function [coverOrient] = userInput_getCoverOrientOptions(loadOptions)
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
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmDomainsOptions.mat')), 'orientOptions'))),
%         load(fullfile(pwd,'bmDomainsOptions.mat'), 'orientOptions');
%     else
%         % Set defaults
%         orientOptions = {'045';'45';'45';'1.0';'1.0'};
%     end
% 
%     % =========================================================================
%     % GET COVER ORIENTATIONS
%     % -------------------------
%     disp('Get user options...');
%     inputdlg_title = '6.2.0: Cover/weathering internal orientation';
%         inputdlg_prompts = {'Dominant {\bfstrike} (0-360 from N, with dip to the right of the strike direction):';...
%             'Dominant {\bfdip} (0-90, to the right of the strike direction):';...
%             'Dominant {\bfpitch} (0-180 below horizontal, from strike direction, within the dip plane):';...
%             '{\bfIntermediate axis length ratio (b/a)} (as proportion of the major along-pitch buffer axis length: 0-1):';...
%             '{\bfMinor axis length ratio (c/a)} (as proportion of the major along-pitch buffer axis length: 0-1):'};
%     values = inputdlg(inputdlg_prompts,inputdlg_title,1,orientOptions,options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts, values)
% 
%     % save the input for next time updating only those values that were
%     % used
%     orientOptions = values;
%     save bmDomainsOptions.mat orientOptions -append
%     
%     coverOrient.strike = str2double(values{1});
%     coverOrient.dip = str2double(values{2});
%     coverOrient.pitch = str2double(values{3});
%     coverOrient.bAxisProportion = str2double(values{4});
%     coverOrient.cAxisProportion = str2double(values{5});
     
    
function [ok, MB_state, domains, doPaint] = userInput_processDomainsDialog(MB_state, mesh, doProperty, doPaint)
    % Set default values if needed
    if isempty(MB_state.data.domains.cover.ref)
        MB_state.data.domains.cover.ref = num2str(doProperty.default.ref);
    end
    if isempty(MB_state.data.domains.cover.ws)
        MB_state.data.domains.cover.ws = num2str(doProperty.default.ws);
    end
    if isempty(MB_state.data.domains.cover.lb)
        MB_state.data.domains.cover.lb = num2str(doProperty.default.lb);
    end
    if isempty(MB_state.data.domains.cover.ub)
        MB_state.data.domains.cover.ub = num2str(doProperty.default.ub);
    end
    if isempty(MB_state.data.domains.cover.LS_EW)
        MB_state.data.domains.cover.LS_EW = num2str(2 * median(mesh.widthsX));
    end
    if isempty(MB_state.data.domains.cover.LS_NS)
        MB_state.data.domains.cover.LS_NS = num2str(2 * median(mesh.widthsY));
    end
    if isempty(MB_state.data.domains.cover.LS_vert)
        MB_state.data.domains.cover.LS_vert = num2str(2 * median(mesh.widthsZ));
    end
    
    [ok, MB_state] = dialogBox_domains(MB_state, mesh, doProperty.modelTypes.bounds, doPaint);
    if ~ok,
        domains = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    domains.files.modelFile = MB_state.data.domains.modelFilename;
    domains.files.defFile = MB_state.data.domains.defFilename;
    domains.files.orientFile = MB_state.data.domains.orientFilename;
    writeLog('Domain model files:\n');
    writeLog('  Domain model: %s\n', domains.files.modelFile);
    writeLog('  Domain definitions: %s\n', domains.files.defFile);
    if exist(domains.files.orientFile, 'file') == 2
        writeLog('  Domain orientations: %s', domains.files.orientFile);
    else
        writeLog('  Domain orientations: NIL');
    end
    
    doPaint.cover = MB_state.data.domains.doCover;
    domains.coverTopo.index = MB_state.data.domains.cover.topoModelIndex;
    domains.coverTopo.filename = MB_state.topo.models(domains.coverTopo.index).filename;
    domains.coverTopo.NDV = MB_state.topo.models(domains.coverTopo.index).NDV;
    
    domains.coverUnit.depth = str2double(MB_state.data.domains.cover.depth);
    domains.coverUnit.ref = str2double(MB_state.data.domains.cover.ref);
    domains.coverUnit.ws = str2double(MB_state.data.domains.cover.ws);
    domains.coverUnit.lb = str2double(MB_state.data.domains.cover.lb);
    domains.coverUnit.ub = str2double(MB_state.data.domains.cover.ub);

    domains.coverUnit.lengthX = str2double(MB_state.data.domains.cover.LS_EW);
    domains.coverUnit.lengthY = str2double(MB_state.data.domains.cover.LS_NS);
    domains.coverUnit.lengthZ = str2double(MB_state.data.domains.cover.LS_vert);

    doPaint.geologyLogsInCoverDomain = MB_state.data.domains.cover.trustGeology;
    domains.coverOrient.strike = str2double(MB_state.data.domains.cover.strike);
    domains.coverOrient.dip = str2double(MB_state.data.domains.cover.dip);
    domains.coverOrient.pitch = str2double(MB_state.data.domains.cover.pitch);
    domains.coverOrient.bAxisProportion = str2double(MB_state.data.domains.cover.intAxis);
    domains.coverOrient.cAxisProportion = str2double(MB_state.data.domains.cover.minorAxis);

    if doPaint.cover
        writeLog('\nAn automatic cover domain will be built using the following settings:\n');
        writeLog('  Cover surface model: %s\n', domains.coverTopo.filename);
        writeLog('  Cover surface model no-data-value: %g\n', domains.coverTopo.NDV);
        writeLog('  Depth below surface: %.1f (m)\n', domains.coverUnit.depth);
        writeLog('\n  Reference property:         %g\n', domains.coverUnit.ref);
        writeLog('  Smallness/parameter weight: %g\n', domains.coverUnit.ws);
        if doProperty.modelTypes.bounds
            writeLog('  Lower property bound:       %g\n', domains.coverUnit.lb);
            writeLog('  Upper property bound:       %g\n', domains.coverUnit.ub);
        end        
        if doPaint.advanced.applyLengthScales
            writeLog('\n  East-west length scale:   %6.1f\n', domains.coverUnit.lengthX);
            writeLog('  North-south length scale: %6.1f\n', domains.coverUnit.lengthY);
            writeLog('  Vertical length scale:    %6.1f\n', domains.coverUnit.lengthZ);
        end        
        if doPaint.geologyLogsInCoverDomain
            writeLog('\n  Drilling geology logs will be used in the cover domain\n');
        else
            writeLog('\n  Drilling geology logs will NOT be used in the cover domain\n');
        end
        if doPaint.doBuffers
            writeLog('\n  Buffer strike: %5.1f\n', domains.coverOrient.strike);
            writeLog('  Buffer dip:    %5.1f\n', domains.coverOrient.dip);
            writeLog('  Buffer pitch:  %5.1f\n', domains.coverOrient.pitch);
            writeLog('  Buffer intermediate axis ratio: %4.2f\n', domains.coverOrient.bAxisProportion);
            writeLog('  Buffer minor axis ratio:        %4.2f\n', domains.coverOrient.cAxisProportion);
        end
    else
        writeLog('\nAn automatic cover domain will NOT be built.\n');
    end
    

function [ok, MB_state, domains, domainModel] = readDomainModelFile(MB_state, domains, numCells)

    domainModel = [];
    ok = true;
    
    % Check file domain model file exists
    if(~exist(domains.files.modelFile, 'file') == 2),
        [filename,pathname] = uigetfile({'*.txt';'*.mod'},'Update UBC-GIF domains model file');
        if(isequal(filename,0))
            ok = false;
            return
        end
        domains.files.modelFile = fullfile(pathname, filename);
        MB_state.data.domains.modelFilename = domains.files.modelFile;
        writeLog('  Domain model file updated to: %s\n', domains.files.modelFile);
    end

    % Read domain model from UBC-GIF format file
    domainModel.idV = load(domains.files.modelFile);
    numLines = length(domainModel.idV);
    if(numLines ~= numCells)
        h = warndlg(sprintf('The specified domain model file contains %d cells, not the expected %d cells. Please specify a new domain model file.', numLines, numCells), 'Incorrect model file');
        uiwait(h);
        domains.files.modelFile = '';
        [ok, MB_state, domains, domainModel] = readDomainModelFile(MB_state, domains, numCells);
        if ~ok
            return;
        end
    end
    domainModel.list = unique(domainModel.idV);

    
function [ok, MB_state, domainDef, numDomainDefs] = readDomainDefinitionFile(MB_state, domains, doProperty, nDomains)
        
domainDef = [];
ok = true;

if(~exist(domains.files.defFile, 'file') == 2),
    [filename,pathname] = uigetfile({'*.txt'},'Update domains definition file');
    if(isequal(filename,0))
        ok = false;
        return;
    end
    domains.files.defFile = fullfile(pathname, filename);
    MB_state.data.domains.defFilename = domains.files.defFile;
    writeLog('  Domain definition file updated to: %s\n', domains.files.defFile);
end

fid = fopen(domains.files.defFile,'rt');
while fid < 0
    button = questdlg(sprintf('Cannot read domain definition file: %s. Try again?', domains.files.defFile),'File read error','Try again', 'Quit', 'Try again');
    if strcmp(button, 'Quit')
        ok = false;
        return;
    end
    fid = fopen(domains.files.defFile,'rt');
end
C = textscan(fid, '%f%f%f%f%f%f%f%f%*s','delimiter',sprintf('\t\b'),'headerlines',1,'commentstyle','%','multipleDelimsAsOne',1);
fclose(fid);

readCounts = cellfun(@numel,C(:));
if isempty(readCounts) || ~all(readCounts == readCounts(1))
    button = questdlg(sprintf('A problem occurred when reading the domain definition file: %s. It might be empty or have the wrong file format.', domains.files.defFile), 'File error', 'Change file', 'Quit', 'Change file');
    if strcmp(button, 'Quit')
        ok = false;
    else
        domains.files.defFile = '';
        [ok, MB_state, domainDef, numDomainDefs] = readDomainDefinitionFile(MB_state, domains, doProperty, nDomains);
    end
    return;
end

domainDef.id = C{1};
% Convert properties if required
domainDef.lb = C{2} .* doProperty.definition.conversionFactor;
domainDef.ref = C{3} .* doProperty.definition.conversionFactor;
domainDef.ub = C{4} .* doProperty.definition.conversionFactor;
domainDef.ws = C{5};
domainDef.lengthX = C{6};
domainDef.lengthY = C{7};
domainDef.lengthZ = C{8};
numDomainDefs = length(domainDef.id);
if(numDomainDefs ~= nDomains)
    str = sprintf('The domain definition file has %d domains and the domain model file has %d domains. Cells missing a domain definition will be assigned default properties. Extra domain definitions will be ignored.', numDomainDefs, nDomains);
    h = warndlg(str, 'Input warning');
    uiwait(h);
    writeLog('WARNING: %s\n', str);
end

function [ok, MB_state, ellipsoids, domainsOrient, numOrients] = readDomainOrientationsFile(MB_state, domains, domainModel, ellipsoids)
    
    ok = true;
    ellipsoids.needDefaultEllipsoid = true;
    domainsOrient = [];
    numOrients = 0;

    % Note, the orientations file is optional and we already checked it was
    % present before calling this function. Here we just check its presence
    % in case the user requested we change the file because of some
    % previous error
    if(~exist(domains.files.orientFile, 'file') == 2),
        [filename,pathname] = uigetfile({'*.txt'},'Update domain orientations file');
        if(isequal(filename,0))
            ok = false;
            return;
        end
        domains.files.orientFile = fullfile(pathname, filename);
        MB_state.data.domains.orientFile = domains.files.orientFile;
        writeLog('  Domain orientations file updated to: %s\n', domains.files.orientFile);
    end
    [domainsOrient.pathname, name, ext] = fileparts(domains.files.orientFile);
    domainsOrient.filename = [name, ext];
    
    % Read domain orientations info
    fid = fopen(fullfile(domainsOrient.pathname,domainsOrient.filename),'rt');
    while fid < 0
        button = questdlg(sprintf('Cannot read domain orientations file: %s. Try again?', fullfile(domainsOrient.pathname,domainsOrient.filename)),'File read error','Try again', 'Skip', 'Quit', 'Try again');
        if strcmp(button, 'Quit')
            ok = false;
            return;
        elseif strcmp(button, 'Skip')
            domainsOrient = [];
            writeLog('No domain orientations assigned. Will use the same buffer orientation for all domains.\n');
            return
        end
        fid = fopen(fullfile(domainsOrient.pathname,domainsOrient.filename),'rt');
    end
    C = textscan(fid, '%f%f%f%f%f%f','delimiter',sprintf('\t\b\n'),'headerlines',1,'commentstyle','%','multipleDelimsAsOne',1);
    fclose(fid);

    readCounts = cellfun(@numel,C(:));
    if isempty(readCounts) || ~all(readCounts == readCounts(1))
        button = questdlg(sprintf('A problem occurred when reading the domain orientations file: %s. It might be empty or have the wrong file format.', fullfile(domainsOrient.pathname,domainsOrient.filename)), 'File error', 'Change file', 'Quit', 'Change file');
        if strcmp(button, 'Quit')
            ok = false;
        else
            domains.files.orientFile = '';
            [ok, MB_state, ellipsoids, domainsOrient, numOrients] = readDomainOrientationsFile(domains, ellipsoids, true);
        end
        return;
    end
    
    domainsOrient.id = C{1};
    domainsOrient.strike = C{2};
    domainsOrient.dip = C{3};
    domainsOrient.pitch = C{4};
    domainsOrient.bAxisProportion = C{5};
    domainsOrient.cAxisProportion = C{6};
    numOrients = length(domainsOrient.id);

    % Check for issues with domain data
    if(numOrients > length(domainModel.list))
        str = sprintf('The domain orientation file has %d domains and the domain model file has %d domains. Extra domain orientations will be ignored.', numOrients, length(domainModel.list));
        h = warndlg(str, 'Input warning');
        uiwait(h);
        writeLog('WARNING: %s\n', str);
    elseif(numOrients < length(domainModel.list))
        str = sprintf('The domain orientation file has %d domains and the domain model file has %d domains. Other domains will be assigned spherical buffers (if needed).', numOrients, length(domainModel.list));
        h = warndlg(str, 'Input warning');
        uiwait(h);
        writeLog('WARNING: %s\n', str);
        % Flag that some cells weren't assigned orientations, so prompt later for default orientation
        ellipsoids.needDefaultEllipsoid = true;
    else
        writeLog('Domain orientations assigned for %d domains.\n', numOrients);
        ellipsoids.needDefaultEllipsoid = false;
    end
