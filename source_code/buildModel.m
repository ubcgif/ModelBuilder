function [paintedModel3D, mesh, dataTypeFlags] = buildModel(controller)
% BUILDMODEL Main program for building 3D physical property models.
% 
% This program is a developmental version of a 3D physical property model
% builder for UBC-GIF inversions using sparse constraints.
%
% It contains options to build:
%    * Reference property model
%    * Smallness weights indicating reliability of reference model in each
%        cell
%    * Lower and upper bounds model
%    * Directional smoothness weights indicating desired smoothness of
%        variation in properties between cells
%
% It takes any combination of the following data types:
%    * Surface sample property measurements
%    * Drilling property measurements/logs
%    * Drilling geology logs
%    * Outcrop geology ESRI shapefile map
%    * Basement geology ESRI shapefile map
%    * 3D geological model (in UBC-GIF model format)
%    * 3D domain model (in UBC-GIF model format)
%
% USAGE:
%    [paintedModel3D, mesh, dataTypeFlags] = buildModel;
%       Usual mode. Automatically loads any previously used options stored
%       in the current directory. Returns the model, mesh, and data flag
%       structures for the created property model.
%
%    [paintedModel3D, mesh, dataTypeFlags] = buildModel('clear');
%       Cleared mode. Runs the code starting from scratch after deleting
%       any existing options files in the current directory. Returns the
%       model, mesh, and data flag
%       structures for the created property model.
%
% REFERENCES ADDITIONAL PROGRAMS (SUPPLIED) BY:
%    John Evans, 2004, mex_shape: MATLAB File Exchange
%    John Evans, 2004, shape_plot: MATLAB File Exchange
%    Kelly Kearney, 2005, inpolygons: MATLAB File Exchange
%    Kelly Kearney, 2005, interpshapefile: MATLAB File Exchange
%    Richard Lane, 2000, format_tick: Personal communication
%       -> Based on code by Rob Monteiro, 1997, fortick: MATLAB File
%          Exchange
%    Richard Lane, 2000, full_x_y_labels: Personal communication
%    Tal Levinger, 2005, sec2struct: MATLAB File Exchange
%    Leutenegger Marcel, 2004, statusbar: MATLAB File Exchange
%    Rafael Palacios, 2006, utm2deg: MATLAB File Exchange
%
% (c) Nick Williams, March 2008-2025
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

EXPIRY_DATE = [2099 12 31 23 59 59];
startTime = clock;
delete(statusbar);

% GLOBAL VARIABLES =====================================================
% Track the current file handle for output to the logfile.
global LOG LINE
global interfaceWithGIFToolsFlag
if nargin<2
    controller = [];
end
interfaceWithGIFToolsFlag = ~isempty(controller);

LINE = '------------------------------------------------------------------------------------';
headerString = {sprintf(LINE);'ModelBuilder, v. 2.1.2';'(c) Nick Williams';'11 July 2012'};

% Borrowed from StatusBar code to delete any existing log Windows
t = get(0,'ShowHiddenHandles');
set(0,'ShowHiddenHandles','on');
h = findobj(get(0,'Children'),'flat','Tag','logWindow');
set(0,'ShowHiddenHandles',t);
delete(h);

% Open new log window
h = guidata(logWindow(headerString));
LOG = h.log_edit;
createOptionsLog(headerString);

% A flag to insert a uniform layer constraint in the top layer of a model.
% Mainly for testing purposes.
DO_HACK_MAP = 0;

currDirectory = [pwd '\'];

if etime(EXPIRY_DATE,datevec(now)) < 0.0
    expireStr = sprintf('This testing copy expired on %s.', datestr(EXPIRY_DATE, 1));
    h = errordlg({'ModelBuilder, v. 2.1.2 (dev)';' ';'(c) Nick Williams';' ';expireStr},'ModelBuilder, v. 2.1.2 (dev)');
    uiwait(h);
    return
%     else
%         expireStr = sprintf('It will expire on %s.', datestr(EXPIRY_DATE, 1));
%         h = warndlg({'GIFTOOLS:Model Builder, v. 1.3, BETA';' ';'(c) Nick Williams';'UBC-GIF & Geoscience Australia';' ';'This copy licensed for internal testing purposes only. Please do not re-distribute in any form.';expireStr},'GIFTOOLS:Model Builder, v. 1.3, BETA','modal');
%         uiwait(h);
end

writeLog('');
writeLog('FOR INTERNAL TESTING PURPOSES ONLY');
writeLog('DO NOT RE-DISTRIBUTE');
writeLog('License expires on: %s\n', datestr(EXPIRY_DATE, 1));
writeLog(LINE);

% Get default GUI settings
MB.state = userInput_createState([], [], currDirectory);

bmCropOptions.index = 3;
bmCropOptions.defaults = {'datafile.dat';'coremesh.msh'};

% depthWeight.options.whichWeights = 3;
% depthWeight.options.method = 1;
% depthWeight.options.inBuffers = 1;

drilling.geology = [];
drilling.props = [];
drilling.interval = [];

% =========================================================================
% IDENTIFY MESH FILE AND SELECT DATA TO USE
% -------------------------
% Main dialog box inputs
% VARIABLES:
%   meshfile: file name for the main mesh file
%   doPaint: Structure of boolean flags indicating data types and some options
%       doPaint.type - either 'ubc' or 'voxi' to define which inversion code 
%       DataType flags
%           doPaint.surfaceSamples
%           doPaint.drillingSamples - drilling measurements
%           doPaint.drillingLogs - drilling geology logs
%           doPaint.outcropMap
%           doPaint.basementMap
%           doPaint.seismic - seismic interpretations
%           doPaint.geologyModel - 3D geology model
%           doPaint.domainModel - 3D domain model
%           doPaint.mask - a logical vector indicating the first 6 data type choices above
%       Option flags
%           doPaint.geologyLogsInCoverDomain - flag to process drilling geology logs in cover sequence
%           doPaint.doBuffers - flag to process buffer extrapolation
%           doPaint.advanced.doCrop - flag to open the cropping dialog box;
%           doPaint.advanced.lengthScaleCompensation - flag to scale up Ws values where constraints exist to compensate for length scale smoothing
%           doPaint.advanced.depthCompensation - flag to scale up Ws values where constraints exist to compensate for depth/distance weighting
%           doPaint.advanced.applyLengthScales - flag to use smoothness weights to apply length scales
%           doPaint.advanced.normaliseWeights - flag to normalise smoothness weights to provide a nice range
writeLog('\n%s\nMAIN OPTIONS\n', LINE);
[ok, MB.state, existingProjectFile, meshfile, doPaint, doProperty, wsValues] = userInput_processMainDialog(MB.state, EXPIRY_DATE);
if ~ok
    return;
end

if isempty(existingProjectFile)
    % =========================================================================
    % SELECT MODELS TO MAKE
    % -------------------------
    % This defines which models will be created
    % VARIABLES:
    %   doProperty: Structure of boolean flags and metadata for the models to be created, and properties to be used
    %       Model type flags
    %           doProperty.modelTypes.ref - Do reference model?
    %           doProperty.modelTypes.bounds - Do bounds model?
    %           doProperty.modelTypes.weights - Do smoothness weights model?
    %       Property info
    %           doProperty.definition.name - Name of physical property ('Density' or 'Magnetic Susceptibility')
    %           doProperty.definition.nameAbbrev - Abbreviated name of physical property ('den' or 'magsus')
    %           doProperty.definition.units - Measurement units ('g/cm^3' or 'SI')
    %           doProperty.definition.minCutoff - Value of absolute minimum allowed value
    %           doProperty.definition.maxCutoff - Value of absolute maximum allowed value
    %           doProperty.definition.conversionFactor - Multiplicative factor to convert units (eg. '1e3' to convert 1e-3 SI to SI)
    %       Default values
    %           doProperty.default.ref - default reference property value
    %           doProperty.default.ws - default smallness weight
    %           doProperty.default.lb - default lower bound
    %           doProperty.default.ub - default upper bound
    %           doProperty.default.doPriorRef - flag to load a prior model as a default reference model;
    %           doProperty.default.priorModelName = file name for the prior model;
    %       Property calculation choice flags
    %           doProperty.estimates.manual - use manual property estimates (from file)
    %           doProperty.estimates.aggregate - calculate property estimates
    %           doProperty.estimates.aggregateCalculate - load (0) or calculate (1) the automatic property estimates
    %       Sampling parameters
    %           doProperty.sampling.blockSize - 1x3 vector of sizes (in m) of the edges of cube which is represented by a single property measurement or geology observation, nominally 10 m
    %           doProperty.sampling.blockThresh - percentage of cubes within a mesh cell that must contain samples to adequately sample the cell
    %       Option flags
    %           doProperty.scaling.antiDepthWeighting - turn off depth/distance weighting in cells containing geological constraints?
    
    % =========================================================================
    % DEFINE PROPERTY ESTIMATES IF REQUIRED 
    % -------------------------
    % Only these 4 data types need property estimates
    if (doPaint.drillingLogs || doPaint.outcropMap || doPaint.basementMap || doPaint.seismic)
        
        % =========================================================================
        % DEFINE HOW PROPERTIES WILL BE ESTIMATED
        % -------------------------
        % This defines how properties will be estimated
        % VARIABLES:
        %   Flags
        %       propsFromDrilling - indicates whether properties will be calculate from drilling info
        %       propsFromSurfSamps - indicates whether properties will be calculate from surface samples
        %   Manual property estimates - loaded from file
        %       manualProperties.geologyCodes - Vector of geology codes
        %       manualProperties.lb - vector of lower bounds
        %       manualProperties.ref - vector of reference properties
        %       manualProperties.ub - vector of upper bounds
        %   Drilling geology logs (loaded if propsFromDrilling is set, and re-used later if doPaint.drillingLogs is set)
        %       drilling.geologyLogs
        %   Drilling property logs (loaded if propsFromDrilling is set, and re-used later if doPaint.drillingLogs is set)
        %       drilling.propLogs
        %   Drilling sample interval
        %       drilling.interval - distance value indicating the resampling spacing applied to drill holes
        %   Automatic property estimates - loaded from file, or calculated
        %       rawAggregateProperties
        %   Temporary storage
        %       propertyInfo - Drilling will only be loaded here if calculating property
        %                      estimates from drilling (propsFromDrilling). If we store it
        %                      then we save time loading it later. So propertInfo returns the
        %                      calculated properties, and drilling info.
        % Get property estimate choices, including filenames as required
        % Dialog boxes 3.2.0-3.2.2
        writeLog('\n%s\nPROPERTY ESTIMATE OPTIONS\n', LINE);
        [ok, MB.state, doProperty, drilling] = userInput_processPropEstimatesDialog(MB.state, doProperty);
        if ~ok
            return;
        end
%             [doProperty.estimates.manualPropertyFile, matlabPropertyfile, doProperty] = userInput_getPropertyChoices(doProperty, bmPropertyOptions);

        % =========================================================================
        % LOAD MANUAL PROPERTY ESTIMATES IF REQUIRED
        % -------------------------
        if doProperty.estimates.manual
            [ok, MB.state, doProperty, manualProperties] = readManualPropertyFile(MB.state, doProperty);
            if ~ok
                return;
            end
            % Write stats to screen & logfile:
            writeLog('\n%s\nMANUAL PROPERTIES:\n%d property estimates loaded from: %s\n', LINE, length(manualProperties.ref), doProperty.estimates.manualPropertyFile);
        else
            manualProperties = [];
        end

        % =========================================================================
        % GET AUTOMATIC PROPERTY ESTIMATES IF REQUIRED
        % -------------------------
        if doProperty.estimates.aggregate
            if doProperty.estimates.aggregateCalculate
                % Calculate property estimates
                [ok, MB.state, rawAggregateProperties, drilling] = calculateAggregateProperties(doProperty, MB.state, drilling);
                if ~ok
                    return;
                end
                if (isempty(drilling.geology) || isempty(drilling.props))
                    error('error');
                end
            else
                % Load automatic property estimates from file
                load(doProperty.estimates.matlabPropertyfile, 'rawAggregateProperties', 'drilling');
                % print statistics about what was loaded
                writeLog('Aggregated property statistics loaded for %d geology codes.\n', length(rawAggregateProperties.geologyCodes)); 
                if exist('drilling.geology', 'var') == 1 && ~isempty(drilling.geology.geologyCodes)
                    str = sprintf('Drilling geology logs loaded for %d intervals from %d holes.', length(drilling.geology.holeId), length(unique(drilling.geology.holeId)));
                    writeLog('  %s\n', str);
                end
                if exist('drilling.props', 'var') == 1 && ~isempty(drilling.props)
                    str = sprintf('Drilling properties logs loaded for %d intervals from %d holes.', length(drilling.props.holeId), length(unique(drilling.props.holeId)));
                    writeLog('  %s\n', str);
                end
                writeLog('\n');
            end
        else
            rawAggregateProperties = [];
%             drilling.geology = [];
%             drilling.props = [];
%             drilling.interval = [];
        end
        
        % =========================================================================
        % CHOOSE AGGREGATE PROPERTIES TO USE
        % -------------------------
        % Select the aggregated properties to us for reference properties and
        % bounds. This is only necassary of maps or drilling logs are being
        % used.
        if doProperty.estimates.aggregate
            if doProperty.estimates.refineList
                % Select required property estimates
                [ok, MB.state, rawAggregateProperties] = userInput_processPropEstimateSelectionDialog(MB.state, rawAggregateProperties);
                if ~ok
                    return;
                end
                if isempty(rawAggregateProperties)
                    % Update flag to indicate that all property estimates
                    % were removed
                    doProperty.estimates.aggregate = false;
                end
            end
        end
        
        if doProperty.estimates.aggregate
            % Extract required property estimates and ditch the rest
            aggregateProperties = selectAggregatePropertiesList(rawAggregateProperties, doProperty);
            clear rawAggregateProperties;

            % If using both aggregated properties and manually-defined
            % properties, then combine them into a single property dataset
            % giving the manual properties precedence.
            if doProperty.estimates.manual
                % Extract the geology codes common to both unique to the
                % aggregate dataset - this will be kept.
                c = intersect(aggregateProperties.geologyCodes, manualProperties.geologyCodes);
                writeLog('%d aggregated property estimates replaced by manual property estimates.', length(c)); 

                % Extract the indices for geology codes unique to the
                % aggregate dataset - this will be kept.
                [~, iOnlyInAggregate] = setdiff(aggregateProperties.geologyCodes, manualProperties.geologyCodes);
                writeLog('%d aggregated property estimates will be kept.', length(iOnlyInAggregate)); 

                % Merge the two datasets. If data is present in both the
                % manually-defined dataset and the aggregate dataset, only
                % keep the manually-defined properties.
                allProperties.geologyCodes = [manualProperties.geologyCodes; aggregateProperties.geologyCodes(iOnlyInAggregate)];
                if doProperty.modelTypes.ref
                    allProperties.ref = [manualProperties.ref; aggregateProperties.ref(iOnlyInAggregate)];
                end
                if doProperty.modelTypes.bounds
                    allProperties.lb = [manualProperties.lb; aggregateProperties.lb(iOnlyInAggregate)];
                    allProperties.ub = [manualProperties.ub; aggregateProperties.ub(iOnlyInAggregate)];
                end
            else
                % No manual-defined data, so keep all aggregate data
                allProperties = aggregateProperties;
            end
        elseif doProperty.estimates.manual
            % No aggregate data, so keep all manually-defined data
            allProperties = manualProperties;
        else
            % No property estimates have been defined, so use a dummy
            % property estimate
            allProperties.geologyCodes = 'jUnK1234567890';
            allProperties.ref = 0;
            allProperties.lb = 0;
            allProperties.ub = 2;
        end
    else
%         drilling.geology = [];
%         drilling.props = [];
%         drilling.interval = [];
        allProperties = [];
        
        doProperty.estimates.manualPropertyFile = false;
        doProperty.estimates.aggregate = false;
        doProperty.estimates.aggregateCalculate = false;
        doProperty.estimates.matlabPropertyfile = [];
    end

    % =========================================================================
    % GET CROPPING OPTIONS
    % -------------------------
    % This defines whether non-default constraints are restricted to a central portion
    % of the model, and if so, how that portion is defined. Cropping is not recommended
    % for standard use, but can be useful in some situations.
    % VARIABLES:
    %   Flags
    %       crop.flags.withBowl - define a bowl shaped region. This is the best option is cropping is required
    %       crop.flags.withData - chop the constraints at the edge of the data
    %       crop.flags.none - (default). Do nothing.
    %   File names
    %       crop.files.dataFile - file name of a UBC-GIF grav/mag data file. Used to define the lateral extent of data
    %       crop.files.bowlCoreMeshFile - file name for a core volume that will always contain constraints
    if doPaint.advanced.doCrop
        crop = userInput_getCroppingOptions(bmCropOptions);
    else
        crop.flags.withBowl = 0;
        crop.flags.withData = 0;
        crop.flags.none = 1;
    end

    % =========================================================================
    % READ MESH
    % -------------------------
    % Read the primary mesh file
    writeLog('\n%s\nLOADING MESH', LINE);
    mesh = readUbcMesh(meshfile);
    nCellsTotal = mesh.numX * mesh.numY * mesh.numZ;
    writeLog('  Mesh has %d x %d x %d cells = %d cells in total\n  Smallest cell size is %.1f x %.1f x %.1f m.\n', mesh.numX, mesh.numY, mesh.numZ, mesh.numX * mesh.numY * mesh.numZ, min(mesh.widthsX), min(mesh.widthsY), min(mesh.widthsZ));
    
    % =========================================================================
    % CREATE DEFAULT MODELS
    % -------------------------
    % VARIABLES:
    %   3D property matrices (mesh space)
    %       paintedModel3D.ref - numZ x numX x numY matrix reference model
    %       paintedModel3D.ws - numZ x numX x numY matrix smallness weights
    %       paintedModel3D.lb - numZ x numX x numY matrix lower bounds
    %       paintedModel3D.ub - numZ x numX x numY matrix upper bounds
    %       paintedModel3D.ref - numZ x numX x numY matrix reference model
    %   3D aspect ratio parameter matrices (mesh space)
    %       paintedModel3D.lengthScales.lengthX - numZ x (numX - 1) x numY matrix indicating east-west length scales for each cell face
    %       paintedModel3D.lengthScales.lengthY - numZ x numX x (numY - 1) matrix indicating north-south aspect ratios for each cell face
    %       paintedModel3D.lengthScales.lengthZ - (numZ - 1) x numX x numY matrix indicating vertical aspect ratios for each cell face
    %       paintedModel3D.geologyID - numZ x numX x numY matrix reference model
    %  Seismic interp parameters
    %       completeSeismicUnits - [numZ x numX x numY] matrix of flags controlling how buffers should be applied to each cell:
    %           -1: No seismic info present (can be influenced by buffers)
    %            0: Seismic info present, but unit is not fully defined by a top and a bottom (can only apply buffers to other cells with flag of 0)
    %           >0: Seismic info present, and unit is fully defined by a top and a bottom, so flag is unit ID, (can only apply buffers to other cells with same unit ID)
    writeLog('Creating default property models...');
    if doProperty.modelTypes.ref
        if doProperty.default.doPriorRef,
            ref = load(doProperty.default.priorModelName);
            if numel(ref) ~= nCellsTotal
                str = sprintf('  ERROR: Specified prior reference property model does not have the correct number of cells. It contains %d cells, not the %d cells expected for the current mesh. No prior reference model will be used.', numel(ref), nCellsTotal);
                writeLog(str);
                h = errordlg(str, 'Input Error');
                uiwait(h);
                doProperty.default.doPriorRef = false;
            end
            paintedModel3D.ref = reshape(ref,mesh.numZ,mesh.numX,mesh.numY);
            clear ref
        end
        if ~doProperty.default.doPriorRef
            writeLog('  Using default reference property value of %g everywhere.', doProperty.default.ref);
            paintedModel3D.ref = doProperty.default.ref * ones(mesh.numZ, mesh.numX, mesh.numY);
        end
        paintedModel3D.ws = doProperty.default.ws * ones(mesh.numZ, mesh.numX, mesh.numY);
    else
        paintedModel3D.ref = [];
        paintedModel3D.ws = [];
    end
    
    % Define default length scales 
    % If doing a domain model these values will get overwritten with
    % actual length scales. If not, then we don't want to modify the
    % weights using length scales, so set to unity.
    % Also, if we are scaling Ws weights then we have non-unity default
    % values we can use ...
    % We set the length scales here if using a domain model, and after
    % reading any session file if NOT using a domain model. This allows us
    % to change the weights if a domain model is not used.
    if doPaint.domainModel && doPaint.advanced.lengthScaleCompensation
        if strcmp(doPaint.type, 'ubc'),
            doPaint.advanced.lengthscales = [str2double(MB.state.main.weights.ubc.dx); str2double(MB.state.main.weights.ubc.dy); str2double(MB.state.main.weights.ubc.dz)];
        else
            doPaint.advanced.lengthscales = sqrt([str2double(MB.state.main.weights.voxi.dx); str2double(MB.state.main.weights.voxi.dy); str2double(MB.state.main.weights.voxi.dz)] ./ str2double(MB.state.main.weights.voxi.param));
        end
    else
        doPaint.advanced.lengthscales = ones(3,1);
    end
    paintedModel3D.lengthScales.lengthX = doPaint.advanced.lengthscales(1) * ones(mesh.numZ, mesh.numX, mesh.numY);
    paintedModel3D.lengthScales.lengthY = doPaint.advanced.lengthscales(2) * ones(mesh.numZ, mesh.numX, mesh.numY);
    paintedModel3D.lengthScales.lengthZ = doPaint.advanced.lengthscales(3) * ones(mesh.numZ, mesh.numX, mesh.numY);
    %         [X Z Y] = meshgrid(2 .* mesh.widthsX, 2 .* mesh.widthsZ, 2 .* mesh.widthsY);
    %         paintedModel3D.lengthScales.lengthX = ((X(:,1:(end-1),:) + X(:,2:end,:)) ./ 2);
    %         paintedModel3D.lengthScales.lengthY = ((Y(:,:,1:(end-1)) + Y(:,:,2:end)) ./ 2);
    %         paintedModel3D.lengthScales.lengthZ = ((Z(1:(end-1),:,:) + Z(2:end,:,:)) ./ 2);

    if doProperty.modelTypes.bounds
        paintedModel3D.lb = doProperty.default.lb * ones(mesh.numZ, mesh.numX, mesh.numY);
        paintedModel3D.ub = doProperty.default.ub * ones(mesh.numZ, mesh.numX, mesh.numY);
    else
        paintedModel3D.lb = [];
        paintedModel3D.ub = [];
    end
    % Special flag for each cell indicating that a 3S geology model has not set a unit ID.
    % This is used to differentiate between a geology boundary (geology known on both sides)
    % from the edge of the known world
    paintedModel3D.geologyID = -1 * ones(mesh.numZ, mesh.numX, mesh.numY);
    % A similar type of flag for seismic interp data indicates whether a unit is well 
    % defined in a column (has a top and a bottom), or is ambiguous
    paintedModel3D.completeSeismicUnits = false(mesh.numZ, mesh.numX, mesh.numY);
    
    % Initialise topo struct which will hold all topo models loaded
    topo = [];
    
    % =========================================================================
    % CALCULATE CROPPING LIMITS
    % -------------------------
    % Calculate basic limits of the cropped area
    writeLog('\n%s\nCALCULATING CONSTRAINT CROPPING LIMITS', LINE);
    crop = calculateConstraintCropLimits(mesh, crop);
    
    % =========================================================================
    % GET DATA
    % -------------------------
    % The order of these calls is not important here, but have kind of been
    % arranged in order increasing time required
    
    % GET DOMAINS
    % -------------------------
    % Extract properties based on geological principles or domains. If done, this
    % defines the "default" models used as a background in painting the model.
    % If not done, then a uniform default model is created in the painting
    % routines. Note that doPaint is returned here, because the
    % 'enforceWeatheredDomain' option might be updated.
    % VARIABLES
    %  Ellipsoid definition parameters (for buffers)
    %      ellipsoids.needDefaultEllipsoid - flag to indicate whether some cells have not been defined a buffer orientation - user will be asked for the info later
    %      ellipsoids.id - [numZ x numX x numY] matrix indicating which ellipsoid definition to use in each model cell
    %      ellipsoids.aLengthMajorAxis - List of lengths of the major axes in each ellipsoid definition as proportion of major axis length (always 1 here)
    %      ellipsoids.bLengthInterAxis - List of lengths of the intermediate axes in each ellipsoid definition as proportion of major axis length
    %      ellipsoids.aLengthMajorAxis - List of lengths of the minor axes in each ellipsoid definition as proportion of major axis length
    %      ellipsoids.ellipsoidAxes_in_cartesianSpace - [3 x 3 x numEllipsods] matrix indicating ellipsoid axes in cartesian coordinates (each column is an axis, each page is an ellipsoid)
    if doPaint.domainModel
        writeLog('\n%s\nEXTRACTING DOMAINS', LINE);
        [ok, MB.state, topo, paintedModel3D, ellipsoids, doPaint] = defineDomainModel(MB.state, paintedModel3D, doPaint, mesh, doProperty, crop, topo);
        if ~ok
            return;
        end
    else
        % Pre-allocate memory and assign default values for a sphere
        ellipsoids.id = ones(mesh.numZ,mesh.numX,mesh.numY);
        ellipsoids.aLengthMajorAxis = 1;
        ellipsoids.bLengthInterAxis = 1;
        ellipsoids.cLengthMinorAxis = 1;
        ellipsoids.ellipsoidAxes_in_cartesianSpace = eye(3);
        ellipsoids.needDefaultEllipsoid = true;
        doPaint.cover = false;
    end

    % GET GEOLOGICAL MODEL
    % -------------------------
    % Extract properties based on geological principles or domains. If done, this
    % defines the "default" models used as a background in painting the model.
    % If no done, then a uniform default model is created in the painting
    % routines.
    if doPaint.geologyModel
        writeLog('\n%s\nEXTRACTING 3D GEOLOGY MODEL', LINE);
%         paintedModel3D = defineGeologyModel(controller, paintedModel3D, mesh, doProperty, crop);
        [ok, MB.state, paintedModel3D] = defineGeologyModel(MB.state, paintedModel3D, mesh, doProperty, crop);
        if ~ok
            return;
        end
    end

    % GET SAMPLE DATA
    % -------------------------
    % Extract properties for property measurements on surface samples
    % VARIABLES:
    %   Topography model
    %       topoModel.isGround3D - 3D matrix of logical values indicating which cells are ground (1) versus air (0)
    %   Sample data
    %       sampleData.coords - N x 3 vector of 3D coordinates for surface samples (X, Y, Z)
    %       sampleData.property - Vector of N surface sample property measurements
    if doPaint.surfaceSamples
        writeLog('\n%s\nEXTRACTING SAMPLES', LINE);
        [ok, MB.state, topo, sampleData] = readSurfaceSamples2(MB.state, doProperty, mesh, topo);
        if ~ok
            return;
        end
    else
        sampleData = [];
    end

    % GET DRILLING DATA
    % -------------------------
    % Extract properties for property measurements along drill holes
    % VARIABLES:
    %   Drilling property measurements
    %       drillingData.props.coords - [n x 3] vector of X-Y-Z coordinates for drilling geology observation locations
    %       drillingData.props.property - vector of reference properties for drilling geology observation locations
    %   Drilling geology data
    %       drillingData.geology.coords - [n x 3] vector of X-Y-Z coordinates for drilling geology observation locations
    %       drillingData.geology.codes - vector of geology labels for drilling geology observation locations. This is not critical, but can be used to make useful plots showing what is present in each individual cell
    %       drillingData.geology.ref - vector of reference properties for drilling geology observation locations
    %       drillingData.geology.lb - vector of lower bounds for drilling geology observation locations
    %       drillingData.geology.ub - vector of upper bounds for drilling geology observation locations
    if doPaint.drillingSamples || doPaint.drillingLogs
        writeLog('\n%s\nEXTRACTING DRILLING DATA\n', LINE);
        [ok, MB.state, drillingData, doPaint] = readDrilling(MB.state, mesh, drilling, allProperties, doProperty, doPaint);
        if ~ok
            return;
        end
    else
        drillingData = [];
    end

    % GET OUTCROP GEOLOGY MAP
    % -------------------------
    % Extract properties for an outcrop geology map. TopoModel may be
    % reused from Basement map.
    % VARIABLES:
    %   Outcrop geology map
    %       outcropMap.coords - [n x 3] vector of X-Y-Z coordinates for centers of cells containing map data
    %       outcropMap.ref - vector of reference properties for cells containing map data
    %       outcropMap.lb - vector of lower bounds for cells containing map data
    %       outcropMap.ub - vector of upper bounds for cells containing map data
    if doPaint.outcropMap
        writeLog('\n%s\nEXTRACTING OUTCROP MAP(S)', LINE);

        if DO_HACK_MAP
            % HACK MAP - this is a cheap and nasty test routine for populating the top layer of cells in a model
            outcropMap.indices = ones(mesh.numX * mesh.numY,3);
            [ix, iy] = meshgrid(1:mesh.numX, 1:mesh.numY);
            outcropMap.indices(:,2) = ix(:);
            outcropMap.indices(:,3) = iy(:);
            outcropMap.coords = mesh.centersZ(1) * ones(mesh.numX * mesh.numY,3);
            [ix, iy] = meshgrid(mesh.centersX, mesh.centersY);
            outcropMap.coords(:,1) = ix(:);
            outcropMap.coords(:,2) = iy(:);
            outcropMap.ref = 2.0 * ones(mesh.numX * mesh.numY,1);
            outcropMap.lb = 1.9 * ones(mesh.numX * mesh.numY,1);
            outcropMap.ub = 2.2 * ones(mesh.numX * mesh.numY,1);
        else
            % If a domains model has been made then a topoModel may already
            % be available. Send this as the default option
            [ok, MB.state, topo, outcropMap] = mapBuilder2(MB.state, 'outcrop', mesh, allProperties, doProperty, topo);
            if ~ok
                return;
            end
        end
    else
        outcropMap = [];
    end

    % GET BASEMENT GEOLOGY MAP
    % --------------------------
    % Extract properties for an basement geology map. TopoModel may be
    % reused from domain definition
    % VARIABLES:
    %   Basement geology map
    %       basementMap.coords - [n x 3] vector of X-Y-Z coordinates for centers of cells containing map data
    %       basementMap.ref - vector of reference properties for cells containing map data
    %       basementMap.lb - vector of lower bounds for cells containing map data
    %       basementMap.ub - vector of upper bounds for cells containing map data
    if doPaint.basementMap
        writeLog('\n%s\nEXTRACTING BASEMENT MAP(S)', LINE);
        % If an outcrop map or domain model has been made then a topoModel will already
        % be available. Send this as the default option
%         [topo, basementMap] = mapBuilder(controller, MB_state, 'basement', mesh, allProperties, doProperty, topo);
        [ok, MB.state, topo, basementMap] = mapBuilder2(MB.state, 'basement', mesh, allProperties, doProperty, topo);
        if ~ok
            return;
        end
    else
        basementMap = [];
    end

    % GET SEISMIC INTERP
    % -------------------------
    % Extract properties from seismic interpretation lines
    % VARIABLES:
    %   Seismic interps
    %       seismic.coords - [n x 3] vector of X-Y-Z coordinates for centers of cells containing seismic interp
    %       seismic.ref - vector of reference properties for cells containing seismic interp
    %       seismic.lb - vector of lower bounds for cells containing seismic interp
    %       seismic.ub - vector of upper bounds for cells containing seismic interp
    if doPaint.seismic
        writeLog('\n%s\nEXTRACTING SEISMIC INTERPS', LINE);
        [seismic, paintedModel3D.completeSeismicUnits] = readSeismicInterps3(controller, mesh, allProperties, doProperty);
        if isempty(seismic)
            doPaint.seismic = 0;
        end
    else
        seismic = [];
    end

    % =========================================================================
    % SAVE THE SESSION FILE
    % -------------------------
    % Create list of data types used
    writeLog('\n%s\nSAVING SESSION FILE', LINE);
    dataList = '';
    if doPaint.surfaceSamples
        dataList = sprintf('%s_SS', dataList);
    end
    if doPaint.drillingSamples
        dataList = sprintf('%s_DP', dataList);
    end
    if doPaint.drillingLogs
        dataList = sprintf('%s_DG', dataList);
    end
    if doPaint.outcropMap
        dataList = sprintf('%s_OM', dataList);
    end
    if doPaint.basementMap
        dataList = sprintf('%s_BM', dataList);
    end
    if doPaint.seismic
        dataList = sprintf('%s_SP', dataList);
    end
    if doPaint.geologyModel
        dataList = sprintf('%s_3G', dataList);
    end
    if doPaint.domainModel
        dataList = sprintf('%s_3D', dataList);
    end
    dataList = dataList(2:end);
    if isempty(dataList)
        dataList = 'NoData';
    end
    
    % Save the session file for future use
    sessionFilename = sprintf('buildModel_session_%s_%s.mat', dataList, date);
%     writeLog('Saving session file to "%s"...\n', sessionFilename);
    % Only save those paramters that are used below.
    % v7.3 works for all model sizes, but takes a long time to write very
    % large files. Best if that is skipped in most instances, so just use
    % v7 and let it fail.
    save(sessionFilename, 'MB', 'paintedModel3D', 'mesh', 'doPaint', 'doProperty', 'topo', 'crop', 'basementMap', 'outcropMap', 'drillingData', 'sampleData', 'seismic', 'dataList', 'ellipsoids', '-v7');
%     writeLog('-----------------------------------\nSAVE SESSION\n');
    writeLog('  MATLAB session file saved as: %s\n', sessionFilename);
    
    h = helpdlg({sprintf('A session file has been saved to: "%s"', fullfile(pwd, sessionFilename));' ';'You can load this file in future ModelBuilder runs to skip directly to this point in the workflow.'});
    uiwait(h);
else
    writeLog('\n%s\nSESSION FILE:\nLoading session file...\n', LINE);
    load(existingProjectFile);
    % Note use of Session file in the log file
    writeLog('Session file %s was loaded.\nRefer to previous log file for previously used settings.\n', existingProjectFile);
    MB.state = userInput_createState(MB.state, existingProjectFile, currDirectory);
end

nCellsTotal = mesh.numZ * mesh.numX * mesh.numY;

% Gravity or Mag flag
lGravOrMag = strcmp(doProperty.definition.nameAbbrev, 'den') || strcmp(doProperty.definition.nameAbbrev, 'magsus');

% Shortcut - make sure there is something to paint before proceeding
% if any(doPaint.mask)

% =========================================================================
% PROCESS OPTIONS: SAMPLING REQUIREMENTS
% -------------------------
if doPaint.drillingLogs || doPaint.surfaceSamples || doPaint.drillingSamples
    [ok, MB.state, doProperty.sampling] = userInput_processSamplingDialog(MB.state, doPaint, doProperty.modelTypes.bounds, mesh);
    if ~ok
        return;
    end
else
    doProperty.sampling.blockSize = 1;
    doProperty.sampling.blockThresh = 1;
end

% =========================================================================
% WS VALUES
% -------------------------
% Get default smallness (Ws) values for those constraint types being
% used. Mask out those not being used
% VARIABLES
%   Smallness weights
%       wsValues - 6 element vector of assigned smallness weights to each data type. List in this order:
%           Surface measurements
%           Drilling measurements
%           Drilling geology logs
%           Outcrop geology map
%           Basement geology map
%           Seismic interpretations
if doProperty.modelTypes.weights
    % =========================================================================
    % SELECT SMOOTHNESS OPTIONS
    % -------------------------
    % Define smoothness weight options
    % VARIABLES
    %   Smoothness weight options
    %       smoothness.magnitude - Exponent M for calculating smoothness weights based on property gradients in the reference model. The smoothness weights will range from 10^{-M} to 10^{+M}
    %       smoothness.includePrior - Flag to include the loaded prior model of properties in the gradient calculation
    %       smoothness.onBuffers - Flag to calculate property gradient-based smoothness weights in buffer zones
    %       smoothness.weightAtEdges - Smoothness weight to be applied at edge of observations
    %       smoothness.weightAtBufferEdges - Smoothness weight to be applied at edge of buffers
    %       smoothness.geolContactW - Smoothness weight to assign across geological contacts
    %       smoothness.coverContactW - Smoothness weight to assign across the contact to the (optional) cover unit
    [ok, MB.state, smoothness] = userInput_processSmoothnessDialog(MB.state, doProperty.default.doPriorRef, doPaint, strcmp(doProperty.definition.name, 'Chargeability'));
    if ~ok
        return;
    end
%     smoothness = userInput_getSmoothnessWeightOptions(bmSmoothness, doPaint, doProperty);
else
    doProperty.modelTypes.weights = 0;
    smoothness.magnitude = 1;
    smoothness.weightAtEdges = 1.0;
    smoothness.weightAtBufferEdges = 1.0;
    smoothness.geolContactW = 1e6;
    % smoothness.sharpCoverBoundary = 0; Doesn't seem to be used anymore?
    smoothness.onBuffers = true;
    smoothness.includePrior = false;
end        

% =========================================================================
% ESTABLISH BUFFER OPTIONS
% -------------------------
% Define smoothness weight options
% VARIABLES
%   Buffer method options
%       bufferMethod.ref - Index specifying which method to use to calculate reference property buffers (1-4)
%       bufferMethod.bounds - Index specifying which method to use to calculate bounds property buffers (1-3)
%   Buffer distances
%       bufferDistances - 6 element vector of distances, one distance for each data type. Default = 0 m.
%   Default ellipsoid
%       This is just a temporary structure, used only here, to extract a user-defined default ellipsoid orientation if required
%       (as indicated by the system-generated flag needDefaultEllipsoid). It is used to update the formal ellipsoid
%       structure described and defined in the defineDomainModel.
%       ellipsoidDefault.strike - strike
%       ellipsoidDefault.dip - dip
%       ellipsoidDefault.pitch - pitch
%       ellipsoidDefault.bLengthInterAxis - length of the intermediate b axis as a proportion of the a axis
%       ellipsoidDefault.cLengthMinorAxis - length of the minor c axis as a proportion of the a axis
writeLog('\n%s\nBUFFER PROPERTIES\n', LINE);
if doPaint.doBuffers
    [ok, MB.state, bufferMethod, bufferDistances, ellipsoids] = userInput_processBuffersDialog(MB.state, doPaint, doProperty.modelTypes.bounds, ellipsoids);
    if ~ok
        return;
    end
%         [bufferMethod, bufferDistances, ellipsoids] = userInput_getBufferOptions(bmBufferRefMethodsList, bmBufferBoundsMethodsList, bufferMethod, doProperty, doPaint, bmBufferDistances, bmBufferOrientations, ellipsoids);
else
    writeLog('\nBuffers are not being used.\n');
    bufferDistances = zeros(length(doPaint.mask),1);
    bufferMethod = [];
end
% else
%     bmBoundsConfLevel.index = doProperty.estimates.boundsStat;
%     propertySelection.ref = doProperty.estimates.refStat;
%     bufferDistances = zeros(length(doPaint.mask),1);
%     doProperty.scaling.antiDepthWeighting = 0;
%     wsValues = [];
%     smoothness = [];
% end

depthWeight.distance = [];
depthWeight.depth = [];
% =========================================================================
% ANTI-DEPTH/DISTANCE WEIGHTING
% -------------------------
% Get depth/distance weighting options and load or calculate the weights as required.
% Application of inverse distance/depth weighting ensures that reliable constraints are fairly enforced at depth.
% Only applies to potential field data
% VARIABLES
%   doProperty (the full structure is defined in comments above)
%       Option flags
%           doProperty.scaling.antiDepthWeighting - turn off depth/distance weighting in cells containing geological constraints?
%   Depth/Distance weight scaling options
%       depthWeight.options.whichWeights - index indicating which weights should be scaled: 1) Smallness weights only; 2) Smoothness weights only; 3) Both smoothness & smallness weights
%       depthWeight.options.method - index indicating which method to apply: 1) Distance weighting; 2) Depth weighting; 3) Hybrid (BEST: distance for smallness, depth for smoothness)
%       depthWeight.options.inBuffers - flag indicating whether scaling should be applied in buffers (0 = no; 1 = yes)
%       depthWeight.options.loadOrCalculate - string indicating whether to 'load' (0) or 'calculate' (1) depth/distance weights
%   Depth/distance pre-existing files
%       depthWeight.files.depthWeightsFile - file name for UBC-GIF model of pre-existing depth weights for each cell
%       depthWeight.files.distWeightsFile - file name for UBC-GIF model of pre-existing distance weights for each cell
%   Depth weights & paramaters
%       depthWeight.depth.z0 - z0 depth weighting parameter from the depth weighting function.    
%       depthWeight.depth.beta - beta value (the depth weighting exponent) for the weighting function. Usuall 2 for grav, 3 for mag
%       depthWeight.depth.depthWtz - vector of depth weights for each cell in a UBC-GIF model file format
%   Distance weights & paramaters
%       depthWeight.distance.dataFile - file name for the UBC-GIF data file from which weights will be derived
%       depthWeight.distance.r0 - r0 distance weighting parameter from the distance weighting function. Usually 1/4 the cell size
%       depthWeight.distance.beta - beta value (the depth weighting exponent) for the weighting function. Usuall 2 for grav, 3 for mag
%       depthWeight.distance.distWtz - vector of distance weights for each cell in a UBC-GIF model file format
if lGravOrMag
    % Define weight options
    if doPaint.advanced.depthCompensation
        [ok, MB.state, doProperty.scaling.antiDepthWeighting, depthWeight] = userInput_processWeightScalingDialog(MB.state, depthWeight, doProperty.modelTypes.weights, doPaint.doBuffers, nCellsTotal);
        if ~ok
            return;
        end
    else
        doProperty.scaling.antiDepthWeighting = false;
    end
%         
%         if doProperty.scaling.antiDepthWeighting % Use scaling
%             % Get the actual weights
%             switch depthWeight.options.loadOrCalculate
%                 case 0
%                     % Load weights
%                     depthWeight = loadDistanceDepthWeights(controller, depthWeight, nCellsTotal);
%                 case 1
%                     % calculate weights
%                     depthWeight = calculateDistanceDepthWeights(controller, depthWeight, mesh, topoModel, doProperty.definition.nameAbbrev, crop.files.dataFile);
%                 otherwise
%                     error('  User cancelled');
%             end
%         end
else
    doProperty.scaling.antiDepthWeighting = false;
    depthWeight.options.whichWeights = 1;
    depthWeight.options.method = 1;
end

% Define default length scales 
% If doing a domain model these values will get overwritten with
% actual length scales. If not, then we don't want to modify the
% weights using length scales, so set to unity.
% Also, if we are scaling Ws weights then we have non-unity default
% values we can use
if ~doPaint.domainModel
    if doPaint.advanced.lengthScaleCompensation
        if strcmp(doPaint.type, 'ubc'),
            doPaint.advanced.lengthscales = [str2double(MB.state.main.weights.ubc.dx); str2double(MB.state.main.weights.ubc.dy); str2double(MB.state.main.weights.ubc.dz)];
        else
            doPaint.advanced.lengthscales = sqrt([str2double(MB.state.main.weights.voxi.dx); str2double(MB.state.main.weights.voxi.dy); str2double(MB.state.main.weights.voxi.dz)] ./ str2double(MB.state.main.weights.voxi.param));
        end
    else
        doPaint.advanced.lengthscales = ones(3,1);
    end
    paintedModel3D.lengthScales.lengthX = doPaint.advanced.lengthscales(1) * ones(mesh.numZ, mesh.numX, mesh.numY);
    paintedModel3D.lengthScales.lengthY = doPaint.advanced.lengthscales(2) * ones(mesh.numZ, mesh.numX, mesh.numY);
    paintedModel3D.lengthScales.lengthZ = doPaint.advanced.lengthscales(3) * ones(mesh.numZ, mesh.numX, mesh.numY);
    %         [X Z Y] = meshgrid(2 .* mesh.widthsX, 2 .* mesh.widthsZ, 2 .* mesh.widthsY);
    %         paintedModel3D.lengthScales.lengthX = ((X(:,1:(end-1),:) + X(:,2:end,:)) ./ 2);
    %         paintedModel3D.lengthScales.lengthY = ((Y(:,:,1:(end-1)) + Y(:,:,2:end)) ./ 2);
    %         paintedModel3D.lengthScales.lengthZ = ((Z(1:(end-1),:,:) + Z(2:end,:,:)) ./ 2);
end

% =========================================================================
% PAINT MODEL
% --------------------------
writeLog('\n%s\nPOPULATING MODEL\n', LINE);
[paintedModel3D, weights3D, dataTypeFlags] = paintModel(paintedModel3D, mesh, doPaint, doProperty, wsValues, topo, crop, basementMap, outcropMap, drillingData, sampleData, seismic, bufferDistances, bufferMethod, ellipsoids, smoothness);

% =========================================================================
% STORE UNMODIFIED WEIGHTS IF REQUIRED
% -------------------------
if doPaint.advanced.lengthScaleCompensation || doProperty.scaling.antiDepthWeighting || doProperty.modelTypes.weights
    outputUnscaled = true;
    paintedModel3D.wsRawUnscaled = paintedModel3D.wsRaw;
    weights3D.rawUnscaled = weights3D.raw;

    if doPaint.doBuffers && any(bufferDistances(doPaint.mask) > 0.0) 
        paintedModel3D.wsUnscaled = paintedModel3D.ws;
        weights3D.bufUnscaled = weights3D.buf;
    end
else
    outputUnscaled = false;
end

% =========================================================================
% SCALE UP WS WEIGHTS TO COMPENSATE FOR LENGTH SCALE SMOOTHING
% -------------------------
scaleFileSuffix = '';
if doPaint.advanced.lengthScaleCompensation
    writeLog('\n%s\nSCALING SMALLNESS/PARAMETER WEIGHTS TO COMPENSATE FOR LENGTH SCALE SMOOTHING\n', LINE);
    lHasData = dataTypeFlags.refData > 0;

    if nnz(lHasData) > 0
        % Do we need to check if below ground?
        % LS_vec here is a vector of the max directional length scale in each cell
        LS_vec = max([paintedModel3D.lengthScales.lengthX(:), paintedModel3D.lengthScales.lengthY(:), paintedModel3D.lengthScales.lengthZ(:)],[],2);
    %     LS_vec = mean([paintedModel3D.lengthScales.lengthX(:), paintedModel3D.lengthScales.lengthY(:), paintedModel3D.lengthScales.lengthZ(:)],2);

        [X Z Y] = meshgrid(mesh.widthsX, mesh.widthsZ, mesh.widthsY);
        % cellDim_vec here is a vector of the max cell dimension in each cell
        cellDim_vec = max([X(:), Y(:), Z(:)],[],2);
    %     cellDim_vec = mean([X(:), Y(:), Z(:)],2);
        clear X Y Z

        % Ratio of desired length scale for each cell to default (1 cell)
        % length scale gives scaling factor required for Ws. Don't need to
        % multiply by 0.0001 since they cancel out. Clip to 1 because we don't
        % want to make the Ws weights smaller if the length scale is less than
        % a cell width.
    %     LSscaleFact = (LS_vec .* LS_vec .* 0.0001) ./ (cellDim_vec .* cellDim_vec .* 0.0001);
        LSscaleFact = max((LS_vec .* LS_vec) ./ (cellDim_vec .* cellDim_vec),1);
        factRange = [min(LSscaleFact), max(LSscaleFact)];

        if max(LSscaleFact) > 1
            if diff(factRange) == 0.0
                writeLog('Upscaling Ws/parameter weights in data-bearing cells by: %.2f\n', factRange(1));
            else
                writeLog('Upscaling Ws/parameter weights in data-bearing cells by: %.2f to %.2f\n', factRange(1), factRange(2));
            end

            scaleFileSuffix = sprintf('_scaleLS%.0fm', median(LS_vec));

            paintedModel3D.wsRaw(lHasData) = paintedModel3D.wsRaw(lHasData) .* LSscaleFact(lHasData);

            if doPaint.doBuffers && any(bufferDistances(doPaint.mask) > 0.0) 
                paintedModel3D.ws(lHasData) = paintedModel3D.ws(lHasData) .* LSscaleFact(lHasData);
            end
        else
            writeLog('Maximum desired length scale is less than the size of a single cell so no scaling is required.\n');
            doPaint.advanced.lengthScaleCompensation = false;
        end
        clear LSscaleFact LS_vec cellDim_vec
    else
        writeLog('The model contains no data cells so upscaling is not required.\n');
    end        
end
    
% =========================================================================
% APPLY DEPTH/DEPTH WEIGHTING TO SMALLNESS AND/OR SMOOTHNESS WEIGHTS
% --------------------------
if doProperty.scaling.antiDepthWeighting
    if depthWeight.options.method == 1
        str = 'APPLYING DISTANCE-SCALING';
        scaleFileSuffix = [scaleFileSuffix '_DistScale'];
    elseif depthWeight.options.method == 2
        str = 'APPLYING DISTANCE-SCALING';
        scaleFileSuffix = [scaleFileSuffix '_DepthScale'];
    else
        str = 'APPLYING HYBRID DISTANCE/DEPTH-SCALING';
        scaleFileSuffix = [scaleFileSuffix '_HybridScale'];
    end
    if depthWeight.options.whichWeights == 1
        writeLog('\n%s\n%s TO SMALLNESS WEIGHTS ONLY\n', LINE, str);   
        scaleFileSuffix = [scaleFileSuffix 'Small'];
        % Currently we don't allow smoothness only scaling 
%     elseif depthWeight.options.whichWeights == 2
%         writeLog('\n%s\n%s TO SMOOTHNESS WEIGHTS\n', LINE, str);   
%         scaleFileSuffix = [scaleFileSuffix 'Smth'];
    else
        writeLog('\n%s\n%s TO SMALLNESS & SMOOTHNESS WEIGHTS\n', LINE, str);   
        scaleFileSuffix = [scaleFileSuffix 'SmallSmth'];
    end

    [paintedModel3D.wsRaw, weights3D.raw] = inverseDistanceAndDepthWeights(paintedModel3D.wsRaw, weights3D.raw, dataTypeFlags.refData, [], mesh, depthWeight);

    if doPaint.doBuffers && any(bufferDistances(doPaint.mask) > 0.0) 
        [paintedModel3D.ws, weights3D.buf] = inverseDistanceAndDepthWeights(paintedModel3D.ws, weights3D.buf, dataTypeFlags.refData, dataTypeFlags.refBuffer, mesh, depthWeight);
    end
end

% =========================================================================
% APPLY ASPECT RATIOS TO SMOOTHNESS WEIGHTS
% --------------------------
if doProperty.modelTypes.weights && doPaint.advanced.applyLengthScales
    writeLog('\n%s\nAPPLYING LENGTH SCALES\n', LINE);
    
    lengthScalesX = ((paintedModel3D.lengthScales.lengthX(:,1:(end-1),:) + paintedModel3D.lengthScales.lengthX(:,2:end,:)) ./ 2);
    lengthScalesY = ((paintedModel3D.lengthScales.lengthY(:,:,1:(end-1)) + paintedModel3D.lengthScales.lengthY(:,:,2:end)) ./ 2);
    lengthScalesZ = ((paintedModel3D.lengthScales.lengthZ(1:(end-1),:,:) + paintedModel3D.lengthScales.lengthZ(2:end,:,:)) ./ 2);

    if doPaint.advanced.normaliseWeights
        meanLengthScale = mean([lengthScalesX(:); lengthScalesY(:); lengthScalesZ(:)]) .^ 2;
        writeLog('  Normalising all weights by a factor of: %g\n', meanLengthScale);
    else
        meanLengthScale = 1.0;
    end
    % Normalisation here is done by (meanLengthScale ^ 2), but it could be
    % done with any number so long is it is applied equally to all weights.
    weights3D.raw.wx = weights3D.raw.wx .* (lengthScalesX .^ 2) ./ meanLengthScale;
    weights3D.raw.wy = weights3D.raw.wy .* (lengthScalesY .^ 2) ./ meanLengthScale;
    weights3D.raw.wz = weights3D.raw.wz .* (lengthScalesZ .^ 2) ./ meanLengthScale;
    paintedModel3D.wsRaw = paintedModel3D.wsRaw ./ meanLengthScale;
    
%     w = [ones(nCellsTotal,1); paintedModel3D.aspectRatios.alphaX(:); paintedModel3D.aspectRatios.alphaY(:); paintedModel3D.aspectRatios.alphaZ(:)];
%     fid = fopen('raw_aspect ratios.w','wt');
%     fprintf(fid, '%g\n', w);
%     fclose(fid);
        
    if doPaint.doBuffers && any(bufferDistances > 0.0) 
        weights3D.buf.wx = weights3D.buf.wx .* (lengthScalesX .^ 2) ./ meanLengthScale;
        weights3D.buf.wy = weights3D.buf.wy .* (lengthScalesY .^ 2) ./ meanLengthScale;
        weights3D.buf.wz = weights3D.buf.wz .* (lengthScalesZ .^ 2) ./ meanLengthScale;
        paintedModel3D.ws = paintedModel3D.ws ./ meanLengthScale;

%         w = [ones(nCellsTotal,1); weights3D.buf.wx(:); weights3D.buf.wy(:); weights3D.buf.wz(:)];
%         fid = fopen('buffered_aspect ratios.w','wt');
%         fprintf(fid, '%g\n', w);
%         fclose(fid);
    end
end


% =========================================================================
% SAVE MODELS
% --------------------------
writeLog('\n%s\nSAVING MODELS\n', LINE);
writeLog('\nOUTPUT DIRECTORY: %s\n', currDirectory);
% Quick save -------------------------------------------------------------
% if doProperty.modelTypes.ref
%     refModelFilename_buffers = sprintf('model3D_%s_ref.%s', date, bmPropertyType.nameAbbrev{bmPropertyType.index});
%     modelV = reshape(paintedModel3D.ref, mesh.numZ * mesh.numX * mesh.numY,1);
%     save(refModelFilename_buffers, 'modelV', '-ascii');
%     refModelFilename_buffers = sprintf('model3D_%s_ref.ws', date);
%     modelV = reshape(paintedModel3D.ws, mesh.numZ * mesh.numX * mesh.numY,1);
%     save(refModelFilename_buffers, 'modelV', '-ascii');
% end
% if doProperty.modelTypes.bounds
%     refModelFilename_buffers = sprintf('model3D_%s_bounds.%s', date, bmPropertyType.nameAbbrev{bmPropertyType.index});
%     lbV = reshape(paintedModel3D.lb, mesh.numZ * mesh.numX * mesh.numY,1);
%     ubV = reshape(paintedModel3D.ub, mesh.numZ * mesh.numX * mesh.numY,1);
%     boundsV = [lbV, ubV];
%     save(refModelFilename_buffers, 'boundsV', '-ascii');
%     lbName = strrep(refModelFilename_buffers,'.','_lb.');
%     save(lbName, 'lbV', '-ascii');
%     ubName = strrep(refModelFilename_buffers,'.','_ub.');
%     save(ubName, 'ubV', '-ascii');
% end
% ------------------------------------------------------------------------

% Add buffer information to name, if required
if any(bufferDistances > 0.0)
    bufferString = sprintf('_%dmBuffers', max(bufferDistances(bufferDistances > 0)));
else
    bufferString = sprintf('_noBuffers');
end

% Get date and time stamp
% currDateTime = datestr(now, 'yyyymmmdd_HHMM');

% =========================================================================
% SAVE REFERENCE MODELS AND SMALLNESS WEIGHTS
% --------------------------
writeLog('\nUNBUFFERED REFERENCE PROPERTY MODELS:\n');

% Assign default filenames --------------------------------------------
if strcmpi(doProperty.definition.nameAbbrev, 'den')
    refModelFilename_buffers = sprintf('%s%s_ref_densities.den', dataList, bufferString);
    refModelFilename_noBuffers = sprintf('%s_noBuffers_ref_densities.den', dataList);
    refContrastModelFilename_buffers = sprintf('%s%s_ref_contrasts%s.den', dataList, bufferString, strrep(sprintf('%.2f', doProperty.default.ref), '.', 'p'));
    refContrastModelFilename_noBuffers = sprintf('%s_noBuffers_ref_contrasts%s.den', dataList, strrep(sprintf('%.2f', doProperty.default.ref), '.', 'p'));
else
    refModelFilename_buffers = sprintf('%s%s_ref_%s.mod', dataList, bufferString, doProperty.definition.nameAbbrev);
    refModelFilename_noBuffers = sprintf('%s_noBuffers_ref_%s.mod', dataList, doProperty.definition.nameAbbrev);
end

% Save the UNbuffered versions ----------------------------------------
% Save the reference property model.
modelV = reshape(paintedModel3D.refRaw, mesh.numZ * mesh.numX * mesh.numY,1);
meshtoolsLoad_ref = fullfile(currDirectory,refModelFilename_noBuffers);
saveModelFile(modelV, meshtoolsLoad_ref);
writeLog('  Unbuffered reference %s model: %s\n', doProperty.definition.name, refModelFilename_noBuffers);

% If doing densities, then save the density contrast model too.
if strcmpi(doProperty.definition.nameAbbrev, 'den')
    % Save the density contrast model
    modelV = modelV - doProperty.default.ref;
    saveModelFile(modelV, fullfile(currDirectory,refContrastModelFilename_noBuffers));
    writeLog('  Unbuffered reference density contrast model (densities - %.2f g/cm3): %s\n', doProperty.default.ref, refContrastModelFilename_noBuffers);
end

% Save smallness model
%     [junk, name] = fileparts(refModelFilename_noBuffers);
%     wsfilename = [name, '.ws'];
%     meshtoolsLoad_ws = fullfile(currDirectory,wsfilename);
%     writeLog('  Saving unbuffered smallness (ws) model to:\n    %s\n', wsfilename);
%     modelWsV = reshape(paintedModel3D.wsRaw, mesh.numZ * mesh.numX * mesh.numY,1);
%     saveModelFile(modelWsV, meshtoolsLoad_ws);
%     writeLog('Unbuffered smallness (ws) model: %s\n', meshtoolsLoad_ws);

% Save combined smallness and smoothness weights model
writeLog('\nUNBUFFERED WEIGHTS MODELS:\n');
if strcmp(doPaint.type, 'ubc')
    weightV = [paintedModel3D.wsRaw(:); weights3D.raw.wx(:); weights3D.raw.wy(:); weights3D.raw.wz(:)];
    [~, name] = fileparts(refModelFilename_noBuffers);
    smoothName = [name, '_weights' scaleFileSuffix '.w'];
    weightsfilename = fullfile(currDirectory,smoothName);
    meshtoolsLoad_ws = weightsfilename;
    fid = fopen(weightsfilename,'wt');
    fprintf(fid,'%g\n', weightV);
    fclose(fid);
    fid = fopen(strrep(weightsfilename,'.w','.ws'),'wt');
    fprintf(fid,'%g\n', paintedModel3D.wsRaw(:));
    fclose(fid);
    writeLog('  Unbuffered weights: %s\n', smoothName);
else
    [~, name] = fileparts(refModelFilename_noBuffers);
    smoothName = [name, '_param-weight' scaleFileSuffix '.mod'];
    weightsfilename = fullfile(currDirectory,smoothName);
    meshtoolsLoad_ws = weightsfilename;
    fid = fopen(weightsfilename,'wt');
    fprintf(fid,'%g\n', paintedModel3D.wsRaw(:));
    fclose(fid);
    writeLog('  Unbuffered parameter weights: %s\n', smoothName);

    if doProperty.modelTypes.weights
        [~, name] = fileparts(refModelFilename_noBuffers);
        smoothName = [name, '_EW-weight' scaleFileSuffix '.mod'];
        weightsfilename = fullfile(currDirectory,smoothName);
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', weights3D.raw.wx(:));
        fclose(fid);
        writeLog('  Unbuffered EW gradient weights: %s\n', smoothName);

        [~, name] = fileparts(refModelFilename_noBuffers);
        smoothName = [name, '_NS-weight' scaleFileSuffix '.mod'];
        weightsfilename = fullfile(currDirectory,smoothName);
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', weights3D.raw.wy(:));
        fclose(fid);
        writeLog('  Unbuffered NS gradient weights: %s\n', smoothName);

        [~, name] = fileparts(refModelFilename_noBuffers);
        smoothName = [name, '_vert-weight' scaleFileSuffix '.mod'];
        weightsfilename = fullfile(currDirectory,smoothName);
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', weights3D.raw.wz(:));
        fclose(fid);
        writeLog('  Unbuffered vertical gradient weights: %s\n', smoothName);
    end
end

if outputUnscaled
    writeLog('\nUNBUFFERED & UNSCALED WEIGHTS MODELS:\n');
    if strcmp(doPaint.type, 'ubc')
        weightV = [paintedModel3D.wsRawUnscaled(:); weights3D.rawUnscaled.wx(:); weights3D.rawUnscaled.wy(:); weights3D.rawUnscaled.wz(:)];
        smoothName = [name, '_weights_unscaled.w'];
        weightsfilename = fullfile(currDirectory,smoothName);
        meshtoolsLoad_ws = weightsfilename;
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', weightV);
        fclose(fid);
        fid = fopen(strrep(weightsfilename,'.w','.ws'),'wt');
        fprintf(fid,'%g\n', paintedModel3D.wsRawUnscaled(:));
        fclose(fid);
        writeLog('  Unbuffered & unscaled weights: %s\n', smoothName);
    else
        smoothName = [name, '_param-weight_unscaled.mod'];
        weightsfilename = fullfile(currDirectory,smoothName);
        meshtoolsLoad_ws = weightsfilename;
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', paintedModel3D.wsRawUnscaled(:));
        fclose(fid);
        writeLog('  Unbuffered & unscaled parameter weights: %s\n', smoothName);

        if doProperty.modelTypes.weights
            smoothName = [name, '_EW-weight_unscaled.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.rawUnscaled.wx(:));
            fclose(fid);
            writeLog('  Unbuffered & unscaled EW gradient weights: %s\n', smoothName);

            smoothName = [name, '_NS-weight_unscaled.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.rawUnscaled.wy(:));
            fclose(fid);
            writeLog('  Unbuffered & unscaled NS gradient weights: %s\n', smoothName);

            smoothName = [name, '_vert-weight_unscaled.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.rawUnscaled.wz(:));
            fclose(fid);
            writeLog('  Unbuffered & unscaled vertical gradient weights: %s\n', smoothName);
        end
    end
end

%     if doProperty.modelTypes.weights
%         % Create weights vector with calculated smoothness weights
%         weightV = [paintedModel3D.wsRaw(:); weights3D.actualRaw.wx(:); weights3D.actualRaw.wy(:); weights3D.actualRaw.wz(:)];
%         str = sprintf('Unbuffered full weights (ws, wx, wy, wz) model');
%         smoothName = strrep(wsfilename,'.ws','_actualSmooth.w');
%         writeLog('  Saving unbuffered weights with actual smoothness to:\n    %s\n', smoothName);
%         weightsfilename = fullfile(currDirectory,smoothName);
%         fid = fopen(weightsfilename,'wt');
%         fprintf(fid,'%g\n', weightV);
%         fclose(fid);
%         writeLog('%s: %s\n', str, weightsfilename);
%     end
% 
% Save model of data types used in reference model
writeLog('\nUNBUFFERED DATA TYPE FLAGS:\n');
defaultFlagFilename = sprintf('%s_refDataTypes.mod', dataList);
m = reshape(dataTypeFlags.refData, nCellsTotal, 1);
saveModelFile(m, fullfile(currDirectory,defaultFlagFilename));
writeLog('  Reference model data type flags: %s\n', defaultFlagFilename);

if doPaint.doBuffers && any(bufferDistances > 0.0)
    % Save the buffered versions ----------------------------------------
    writeLog('\nBUFFERED REFERENCE PROPERTY MODELS:\n');

    % Save the reference property model.
    modelV = reshape(paintedModel3D.ref, mesh.numZ * mesh.numX * mesh.numY,1);
    meshtoolsLoad_ref = fullfile(currDirectory,refModelFilename_buffers);
    saveModelFile(modelV, meshtoolsLoad_ref);
    writeLog('  Buffered reference %s model: %s\n', doProperty.definition.name, refModelFilename_buffers);

    % If doing densities, then save the density contrast model too.
    if strcmpi(doProperty.definition.nameAbbrev, 'den')
        % Save the density contrast model
        modelV = modelV - doProperty.default.ref;
        saveModelFile(modelV, fullfile(currDirectory,refContrastModelFilename_buffers));
        writeLog('  Buffered reference density contrast model (densities - %.2f g/cm3): %s\n', doProperty.default.ref, refContrastModelFilename_buffers);
    end

    % Save combined smallness and smoothness weights model
    writeLog('\nBUFFERED WEIGHTS MODELS:\n');
    if strcmp(doPaint.type, 'ubc')
        weightV = [paintedModel3D.ws(:); weights3D.buf.wx(:); weights3D.buf.wy(:); weights3D.buf.wz(:)];
        [~, name] = fileparts(refModelFilename_buffers);
        smoothName = [name, '_weights' scaleFileSuffix '.w'];
        weightsfilename = fullfile(currDirectory,smoothName);
        meshtoolsLoad_ws = weightsfilename;
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', weightV);
        fclose(fid);
        fid = fopen(strrep(weightsfilename,'.w','.ws'),'wt');
        fprintf(fid,'%g\n', paintedModel3D.ws(:));
        fclose(fid);
        writeLog('  Buffered weights: %s\n', smoothName);
    else
        [~, name] = fileparts(refModelFilename_buffers);
        smoothName = [name, '_param-weight' scaleFileSuffix '.mod'];
        weightsfilename = fullfile(currDirectory,smoothName);
        meshtoolsLoad_ws = weightsfilename;
        fid = fopen(weightsfilename,'wt');
        fprintf(fid,'%g\n', paintedModel3D.ws(:));
        fclose(fid);
        writeLog('  Buffered parameter weights: %s\n', smoothName);

        if doProperty.modelTypes.weights
            [~, name] = fileparts(refModelFilename_buffers);
            smoothName = [name, '_EW-weight' scaleFileSuffix '.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.buf.wx(:));
            fclose(fid);
            writeLog('  Buffered EW gradient weights: %s\n', smoothName);

            [~, name] = fileparts(refModelFilename_buffers);
            smoothName = [name, '_NS-weight' scaleFileSuffix '.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.buf.wy(:));
            fclose(fid);
            writeLog('  Buffered NS gradient weights: %s\n', smoothName);

            [~, name] = fileparts(refModelFilename_buffers);
            smoothName = [name, '_vert-weight' scaleFileSuffix '.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weights3D.buf.wz(:));
            fclose(fid);
            writeLog('  Buffered vertical gradient weight: %s\n', smoothName);
        end
    end

    if outputUnscaled
        writeLog('\nBUFFERED & UNSCALED WEIGHTS MODELS:\n');
        if strcmp(doPaint.type, 'ubc')
            weightV = [paintedModel3D.wsUnscaled(:); weights3D.bufUnscaled.wx(:); weights3D.bufUnscaled.wy(:); weights3D.bufUnscaled.wz(:)];
            smoothName = [name, '_weights_unscaled.w'];
            weightsfilename = fullfile(currDirectory,smoothName);
            meshtoolsLoad_ws = weightsfilename;
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', weightV);
            fclose(fid);
            fid = fopen(strrep(weightsfilename,'.w','.ws'),'wt');
            fprintf(fid,'%g\n', paintedModel3D.wsUnscaled(:));
            fclose(fid);
            writeLog('  Buffered & unscaled weights: %s\n', smoothName);
        else
            smoothName = [name, '_param-weight_unscaled.mod'];
            weightsfilename = fullfile(currDirectory,smoothName);
            meshtoolsLoad_ws = weightsfilename;
            fid = fopen(weightsfilename,'wt');
            fprintf(fid,'%g\n', paintedModel3D.wsUnscaled(:));
            fclose(fid);
            writeLog('  Buffered & unscaled parameter weight: %s\n', smoothName);

            if doProperty.modelTypes.weights
                smoothName = [name, '_EW-weight_unscaled.mod'];
                weightsfilename = fullfile(currDirectory,smoothName);
                fid = fopen(weightsfilename,'wt');
                fprintf(fid,'%g\n', weights3D.bufUnscaled.wx(:));
                fclose(fid);
                writeLog('  Buffered & unscaled EW gradient weights: %s\n', smoothName);

                smoothName = [name, '_NS-weight_unscaled.mod'];
                weightsfilename = fullfile(currDirectory,smoothName);
                fid = fopen(weightsfilename,'wt');
                fprintf(fid,'%g\n', weights3D.bufUnscaled.wy(:));
                fclose(fid);
                writeLog('  Buffered & unscaled NS gradient weight: %s\n', smoothName);

                smoothName = [name, '_vert-weight_unscaled.mod'];
                weightsfilename = fullfile(currDirectory,smoothName);
                fid = fopen(weightsfilename,'wt');
                fprintf(fid,'%g\n', weights3D.bufUnscaled.wz(:));
                fclose(fid);
                writeLog('  Buffered & unscaled vertical gradient weight: %s\n', smoothName);
            end
        end
    end

    % Save model of data types used for buffers in reference model
    writeLog('\nBUFFERED DATA TYPE FLAGS:\n');
    defaultFlagFilename = sprintf('%s%s_refBufferDataTypes.mod', dataList, bufferString);
    m = reshape(dataTypeFlags.refBuffer, nCellsTotal, 1);
    saveModelFile(m, fullfile(currDirectory,defaultFlagFilename));
    writeLog('  Reference model buffer data type flags: %s\n', defaultFlagFilename);
end

% =========================================================================
% SAVE BOUNDS MODEL
% --------------------------
if doProperty.modelTypes.bounds
    writeLog('\nUNBUFFERED BOUNDS MODELS:\n');
    % Assign default filenames
    if strcmpi(doProperty.definition.nameAbbrev, 'den')
        boundsFilename_buffers = sprintf('%s%s_bounds_densities.den', dataList, bufferString);
        boundsFilename_noBuffers = sprintf('%s_noBuffers_bounds_densities.den', dataList);
        boundsContrastFilename_buffers = sprintf('%s%s_bounds_contrasts%s.den', dataList, bufferString, strrep(sprintf('%.2f', doProperty.default.ref), '.', 'p'));
        boundsContrastFilename_noBuffers = sprintf('%s_noBuffers_bounds_contrasts%s.den', dataList, strrep(sprintf('%.2f', doProperty.default.ref), '.', 'p'));
    else
        boundsFilename_buffers = sprintf('%s%s_bounds_%s.mod', dataList, bufferString, doProperty.definition.nameAbbrev);
        boundsFilename_noBuffers = sprintf('%s_noBuffers_bounds_%s.mod', dataList, doProperty.definition.nameAbbrev);
    end        
    
    % Save the UNbuffered versions ----------------------------------------
    % Save bounds model
    % Make sure bounds out outside ref
    lbV = reshape(min(paintedModel3D.lbRaw, paintedModel3D.refRaw), mesh.numZ * mesh.numX * mesh.numY,1);
    ubV = reshape(max(paintedModel3D.ubRaw, paintedModel3D.refRaw), mesh.numZ * mesh.numX * mesh.numY,1);
    boundsV = [lbV, ubV];
    saveBoundsFile(boundsV, fullfile(currDirectory,boundsFilename_noBuffers));
    writeLog('  Unbuffered bounds %s model: %s\n', doProperty.definition.name, boundsFilename_noBuffers);

    % Note: Meshtools currently can't load a bounds file in one go, so
    % save individual model files for lower and upper bounds
    lbName = strrep(boundsFilename_noBuffers,'.','_lb.');
    meshtoolsLoad_lb = fullfile(currDirectory,lbName);
    saveModelFile(lbV, meshtoolsLoad_lb);
    writeLog('  Unbuffered lower bounds %s model: %s\n', doProperty.definition.name, lbName);
    ubName = strrep(boundsFilename_noBuffers,'.','_ub.');
    meshtoolsLoad_ub = fullfile(currDirectory,ubName);
    saveModelFile(ubV, meshtoolsLoad_ub);
    writeLog('  Unbuffered upper bounds %s model: %s\n', doProperty.definition.name, ubName);

    % If doing densities, then save the density bounds contrast models too
    if strcmpi(doProperty.definition.nameAbbrev, 'den')
        % Save the density bounds contrast model
        saveBoundsFile(boundsV - doProperty.default.ref, fullfile(currDirectory,boundsContrastFilename_noBuffers));
        writeLog('  Unbuffered bounds density contrast model (densities - %.2f g/cm3): %s\n', doProperty.default.ref, boundsContrastFilename_noBuffers);

        % save individual model files for lower and upper bounds contrasts
        lbName = strrep(boundsContrastFilename_noBuffers,'.','_lb.');
%         meshtoolsLoad_lb = fullfile(currDirectory,lbName);
        saveModelFile(lbV - doProperty.default.ref, fullfile(currDirectory,lbName));
        writeLog('  Unbuffered lower bounds %s contrast model: %s\n', doProperty.definition.name, lbName);
        ubName = strrep(boundsContrastFilename_noBuffers,'.','_ub.');
%         meshtoolsLoad_ub = fullfile(currDirectory,ubName);
        saveModelFile(ubV - doProperty.default.ref, fullfile(currDirectory,ubName));
        writeLog('  Unbuffered upper bounds %s contrast model: %s\n', doProperty.definition.name, ubName);
    end

    % Save the data type flags
    writeLog('\nUNBUFFERED BOUNDS DATA TYPE FLAGS:\n');
    defaultFlagFilename = sprintf('%s_boundsDataTypes.mod', dataList);
    m = double(reshape(dataTypeFlags.boundsData, nCellsTotal, 1));
    saveModelFile(m, fullfile(currDirectory,defaultFlagFilename));
    writeLog('  Bounds model data type flags: %s\n', defaultFlagFilename);

    if doPaint.doBuffers && any(bufferDistances > 0.0)
        % Save the buffered versions ----------------------------------------
        writeLog('\nBUFFERED BOUNDS MODELS:\n');
        % Save full bounds model
        % Make sure bounds out outside ref
        lbV = reshape(min(paintedModel3D.lb, paintedModel3D.ref), mesh.numZ * mesh.numX * mesh.numY,1);
        ubV = reshape(max(paintedModel3D.ub, paintedModel3D.ref), mesh.numZ * mesh.numX * mesh.numY,1);
        boundsV = [lbV, ubV];
        saveBoundsFile(boundsV, fullfile(currDirectory,boundsFilename_buffers));
        writeLog('  Buffered bounds %s model: %s\n', doProperty.definition.name, boundsFilename_buffers);
        
        % Note: Meshtools currently can't load a bounds file in one go, so
        % save individual model files for lower and upper bounds
        lbName = strrep(boundsFilename_buffers,'.','_lb.');
        meshtoolsLoad_lb = fullfile(currDirectory,lbName);
        saveModelFile(lbV, meshtoolsLoad_lb);
        writeLog('  Buffered lower bounds %s model: %s\n', doProperty.definition.name, lbName);
        ubName = strrep(boundsFilename_buffers,'.','_ub.');
        meshtoolsLoad_ub = fullfile(currDirectory,ubName);
        saveModelFile(ubV, meshtoolsLoad_ub);
        writeLog('  Buffered upper bounds %s model: %s\n', doProperty.definition.name, ubName);

        % If doing densities, then save the density bounds contrast models too
        if strcmpi(doProperty.definition.nameAbbrev, 'den')
            % Save the density bounds contrast model
            saveBoundsFile(boundsV - doProperty.default.ref, fullfile(currDirectory,boundsContrastFilename_buffers));
            writeLog('  Buffered bounds density contrast model (densities - %.2f g/cm3): %s\n', doProperty.default.ref, boundsContrastFilename_buffers);

            % save individual model files for lower and upper bounds contrasts
            lbName = strrep(boundsContrastFilename_buffers,'.','_lb.');
    %         meshtoolsLoad_lb = fullfile(currDirectory,lbName);
            saveModelFile(lbV - doProperty.default.ref, fullfile(currDirectory,lbName));
            writeLog('  Buffered lower bounds %s contrast model: %s\n', doProperty.definition.name, lbName);
            ubName = strrep(boundsContrastFilename_buffers,'.','_ub.');
    %         meshtoolsLoad_ub = fullfile(currDirectory,ubName);
            saveModelFile(ubV - doProperty.default.ref, fullfile(currDirectory,ubName));
            writeLog('  Buffered upper bounds %s contrast model: %s\n', doProperty.definition.name, ubName);
        end

        % Save the buffer data type flags
        writeLog('\nBUFFERED BOUNDS DATA TYPE FLAGS:\n');
        defaultFlagFilename = sprintf('%s%s_boundsBufferDataTypes.mod', dataList, bufferString);
        m = double(reshape(dataTypeFlags.boundsBuffer, nCellsTotal, 1));
        saveModelFile(m, fullfile(currDirectory,defaultFlagFilename));
        writeLog('  Bounds model buffer data type flags: %s\n', defaultFlagFilename);
    end
end    

% =========================================================================
% LOAD MODELS IN MESHTOOLS IF AVAILABLE
% --------------------------
if (exist('meshtools3d.exe', 'file') == 2)
    writeLog('\n%s\nLOADING MODELS\n', LINE);
    if doProperty.modelTypes.ref
        writeLog('Loading reference model in Meshtools...');
        str = sprintf('meshtools3d.exe "%s" "%s++%s" &',fullfile(mesh.pathname,mesh.filename), ...
            meshtoolsLoad_ref, meshtoolsLoad_ws);
        dos(str);
    end
    if doProperty.modelTypes.bounds
        writeLog('Loading bounds in Meshtools...');
        str = sprintf('meshtools3d.exe "%s" "%s++%s" &',fullfile(mesh.pathname,mesh.filename), ...
            meshtoolsLoad_lb, meshtoolsLoad_ub);
        dos(str);
    end
% elseif (exist('meshtools3d.exe', 'file') ~= 2)
%     writeLog('Meshtools not found.');
end

totalTime = etime(clock, startTime);
totalTimeFormat = sec2struct(totalTime);
writeLog('\n%s\nMODELBUILDER FINISHED!\n', LINE);
str = sprintf('Elapsed time: %s\n', totalTimeFormat.str);
writeLog(str);

fclose('all');

h = msgbox({'Your constraint models have been built successfully!';sprintf('The outputs are in this folder: %s', currDirectory);' ';str},'Complete','custom',imread('icon.png'));
uiwait(h)


% =========================================================================
% LOAD MANUALLY-DEFINED PROPERTIES
% --------------------------
function [ok, MB_state, doProperty, manualProperties] = readManualPropertyFile(MB_state, doProperty)
    ok = true;
    
%     writeLog('Open manual property file...');
    if(exist(doProperty.estimates.manualPropertyFile, 'file') ~= 2),
        [samplefilename,samplepathname] = uigetfile({'*.txt','*.csv'},'Select geology log file');
        if(isequal(samplefilename,0))
            manualProperties = [];
            ok = false;
            return;
        end
        MB_state.propEstimates.sources.manualFile = fullfile(samplepathname, samplefilename);
        doProperty.estimates.manualPropertyFile = MB_state.propEstimates.sources.manualFile;
        save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
    else
        [samplepathname, name, ext] = fileparts(doProperty.estimates.manualPropertyFile);
        samplefilename = [name, ext];
    end

%     writeLog('Read manually-defined properties...');
    fid = fopen(fullfile(samplepathname,samplefilename),'r');
    C = textscan(fid, '%s%f%f%f','delimiter','\t\b','headerlines',1,'commentstyle','%');
    fclose(fid);
    
    readCounts = cellfun(@numel,C(:));
    if isempty(readCounts) || ~all(readCounts == readCounts(1))
        button = questdlg('A problem occurred when reading the manual property estimates file. It might be empty or have the wrong file format.', 'File error', 'Change file', 'Skip', 'Quit', 'Skip');
        switch button
            case 'Quit'
                manualProperties = [];
                ok = false;
                return;
            case 'Change file'
                doProperty.estimates.manualPropertyFile = [];
                [ok, MB_state, doProperty, manualProperties] = readManualPropertyFile(MB_state, doProperty);
                if ~ok
                    return;
                end
            otherwise
                doProperty.estimates.manualPropertyFile = [];
                MB_state.propEstimates.sources.manual = false;
                MB_state.propEstimates.sources.manualFile = [];
                save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
                manualProperties = [];
        end
    else
        manualProperties.geologyCodes = C{1};
        % Convert properties if required
        manualProperties.lb = C{2} .* doProperty.definition.conversionFactor;
        manualProperties.ref = C{3} .* doProperty.definition.conversionFactor;
        manualProperties.ub = C{4} .* doProperty.definition.conversionFactor;
    end
    
    
% =========================================================================
% SELECT WHICH AGGREGATE PROPERTIES TO USE
% --------------------------
% Reference property is currently fixed as the arithmatic mean, but bounds are user selectable 
function [aggregateProperties] = selectAggregatePropertiesList(rawAggregateProperties, doProperty)
    writeLog('Aggregated property choices:');
    
    aggregateProperties.geologyCodes = rawAggregateProperties.geologyCodes;
    if doProperty.modelTypes.ref
        % MEAN (INDEX = 1) IS NOW FIXED AS ONLY REFERENCE PROPERTY)
%         aggregateProperties.ref = rawAggregateProperties.('Mean')';
%         writeLog('  Reference property defined by: Mean.\n');
        aggregateProperties.ref = rawAggregateProperties.('Median')';
        writeLog('  Reference property defined by: Median.\n');
    end
    
    if doProperty.modelTypes.bounds
%         listdlg_title = '3.3.0: Geology label bounds assignment:';
        aggregateProperties.lb = rawAggregateProperties.(rawAggregateProperties.lbProps{doProperty.estimates.boundsStat})';
        aggregateProperties.ub = rawAggregateProperties.(rawAggregateProperties.ubProps{doProperty.estimates.boundsStat})';

        writeLog('Property bounds defined by: %s', rawAggregateProperties.boundsPropGroups{doProperty.estimates.boundsStat});
    end
    

% =========================================================================
% BASIC FUNCTIONS TO SAVE MODEL AND BOUNDS FILES
% --------------------------
function [] = saveModelFile(model, filename)
    fid = fopen(filename,'wt');
    if fid == -1
        writeLog('    Could not open file for writing');
    else
        fprintf(fid, '%g\n', model);
    end
    fclose(fid);
    
function [] = saveBoundsFile(model, filename)
    fid = fopen(filename,'wt');
    if fid == -1
        writeLog('    Could not open file for writing');
    else
        fprintf(fid, '%g %g\n', model');
    end
    fclose(fid);

    
% =========================================================================
% LOGGING FUNCTIONS
% --------------------------
% Create options log file and write header information
function [] = createOptionsLog(headerString)
    global optionsLogFid
    
    % Get current time and date
    currDateTime = now;
    % Create log file name
    logFileName = sprintf('GIFtools_options_%s.log',datestr(currDateTime, 'yyyymmmdd_HHMMSS'));
    % Open file
    optionsLogFid = fopen(logFileName,'wt');
    
    % Print header information
    for i = 1:length(headerString)
        fprintf(optionsLogFid, '%s\n', headerString{i});
    end
    
    writeLog('\nModelBuilder started on:   %s', datestr(currDateTime));
%     writeLog('Running with the following parameters:\n');
    

% =========================================================================
% PROCESS MAIN INPUT DIALOG
% --------------------------
function [ok, MB_state, sessionfile, meshfile, doPaint, doProperty, wsValues] = userInput_processMainDialog(MB_state, EXPIRY_DATE)
    [ok, MB_state.main, lengthScaleWarning] = dialogBox_main(MB_state.main, EXPIRY_DATE);
    if ~ok,
        sessionfile = [];
        meshfile = [];
        doPaint = [];
        doProperty = [];
        wsValues = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');
    
    if MB_state.main.useSessionfile
        sessionfile = MB_state.main.sessionfile;
        writeLog('Using session file: %s\n', sessionfile);
    else
        sessionfile = [];
        writeLog('No session file used\n', sessionfile);
    end
    meshfile = MB_state.main.meshfile;
    writeLog('Using mesh file: %s\n', meshfile);
    doPaint.surfaceSamples = MB_state.main.dataTypes.surfSamp;
    doPaint.drillingSamples = MB_state.main.dataTypes.drillProps;
    doPaint.drillingLogs = MB_state.main.dataTypes.drillGeol;
    doPaint.outcropMap = MB_state.main.dataTypes.outcrop;
    doPaint.basementMap = MB_state.main.dataTypes.basement;
    doPaint.seismic = MB_state.main.dataTypes.xsection;
    doPaint.geologyModel = MB_state.main.dataTypes.geol3D;
    doPaint.domainModel = MB_state.main.dataTypes.domain3D;
    
    if doPaint.domainModel
        doPaint.geologyLogsInCoverDomain = false;
    else
        doPaint.geologyLogsInCoverDomain = true;
    end
    
    % A logical mask on which paint methods to use
    doPaint.mask = logical([doPaint.surfaceSamples;
                            doPaint.drillingSamples;
                            doPaint.drillingLogs;
                            doPaint.outcropMap;
                            doPaint.basementMap;
                            doPaint.seismic]);

    wsValues = [str2double(MB_state.main.dataTypes.surfSampWs);
                str2double(MB_state.main.dataTypes.drillPropsWs);
                str2double(MB_state.main.dataTypes.drillGeolWs);
                str2double(MB_state.main.dataTypes.outcropWs);
                str2double(MB_state.main.dataTypes.basementWs);
                str2double(MB_state.main.dataTypes.xsectionWs)];

    writeLog('Using the following data types and smallness/parameter weights:\n');
    if doPaint.surfaceSamples
        writeLog('  Surface sample measurements, maximum smallness weight = %.2f\n', wsValues(1));
    end
    if doPaint.drillingSamples
        writeLog('  Drilling property measurements, maximum smallness weight = %.2f\n', wsValues(2));
    end
    if doPaint.drillingLogs
        writeLog('  Drilling geology logs, maximum smallness weight = %.2f\n', wsValues(3));
    end
    if doPaint.outcropMap
        writeLog('  Outcrop geology map, smallness weight = %.2f\n', wsValues(4));
    end
    if doPaint.basementMap
        writeLog('  Basement geology map, smallness weight = %.2f\n', wsValues(5));
    end
    if doPaint.seismic
        writeLog('  Cross-section or seismic interpretation, smallness weight = %.2f\n', wsValues(6));
    end
    if doPaint.geologyModel
        writeLog('  3D geology model\n');
    end
    if doPaint.domainModel
        writeLog('  3D domain model\n');
    end
            
    doPaint.type = MB_state.main.type;
    if strcmp(doPaint.type, 'voxi');
        writeLog('Creating models for: Geosoft VOXI.\n');
    else
        writeLog('Creating models for: UBC-GIF.\n');
    end

    writeLog('Building:\n');
    doProperty.modelTypes.ref = MB_state.main.modelTypes.ref;
    if doProperty.modelTypes.ref
        writeLog('  Reference model\n');
    end
    doProperty.modelTypes.bounds = MB_state.main.modelTypes.bounds;
    if doProperty.modelTypes.bounds
        writeLog('  Bounds model\n');
    end
    doProperty.modelTypes.weights = MB_state.main.modelTypes.weights;
    if doProperty.modelTypes.weights
        writeLog('  Smoothness weights\n');
    end
    
    % Get property attributes
    doProperty.definition.name = MB_state.main.property.namesList{MB_state.main.property.index};
    doProperty.definition.nameAbbrev = MB_state.main.property.namesListAbbrev{MB_state.main.property.index};
    doProperty.definition.units = MB_state.main.property.units{MB_state.main.property.index};
    writeLog('Property: %s (%s)\n', doProperty.definition.name, doProperty.definition.units);

    % Get extreme value cutoffs for data validation
    doProperty.definition.minCutoff = str2double(MB_state.main.property.minCutoff{MB_state.main.property.index});
    doProperty.definition.maxCutoff = str2double(MB_state.main.property.maxCutoff{MB_state.main.property.index});
    doProperty.definition.conversionFactor = str2double(MB_state.main.property.conversionFactor{MB_state.main.property.index});
    if doProperty.definition.conversionFactor ~= 1.0
        writeLog('  Input property values will be converted using a factor of: %g\n', doProperty.definition.conversionFactor);
        writeLog('  Maximum allowed input property range (after unit conversion): %g to %g\n', doProperty.definition.minCutoff, doProperty.definition.maxCutoff);
    else
        writeLog('  Maximum allowed input property range (no unit conversion required): %g to %g\n', doProperty.definition.minCutoff, doProperty.definition.maxCutoff);
    end
    
    writeLog('Default property values:\n', doProperty.definition.name, doProperty.definition.units);
    % Get the reference model and ws defaults
    doProperty.default.ref = str2double(MB_state.main.property.background{MB_state.main.property.index});
    doProperty.default.ws = str2double(MB_state.main.property.defaultWs);
    % Check if a default prior model is desired
    if MB_state.main.property.usePriorModel,
        doProperty.default.doPriorRef = true;
        doProperty.default.priorModelName = MB_state.main.property.priorModelName;
        writeLog('  Reference model defined using existing file: %s\n    or a value (if needed) of: %g', doProperty.default.priorModelName, doProperty.default.ref);
    else
        doProperty.default.doPriorRef = false;
        doProperty.default.priorModelName = '';
        writeLog('  Reference property: %g\n', doProperty.default.ref);
    end
    writeLog('  Smallness/parameter weight: %g\n', doProperty.default.ws);

    % Get the bounds defaults
    doProperty.default.lb = str2double(MB_state.main.property.lowerBound{MB_state.main.property.index});
    doProperty.default.ub = str2double(MB_state.main.property.upperBound{MB_state.main.property.index});
    if doProperty.modelTypes.bounds
        writeLog('  Lower property bound: %g\n', doProperty.default.lb);
        writeLog('  Upper property bound: %g\n', doProperty.default.ub);
    end
    
    writeLog('Advanced options:\n');
    doPaint.advanced.doCrop = MB_state.main.advanced.doCrop;
    if doPaint.advanced.doCrop
        writeLog('  The model will be cropped\n');
    end
    doPaint.advanced.lengthScaleCompensation = MB_state.main.advanced.lengthScaleCompensation;
    if doPaint.advanced.lengthScaleCompensation
        writeLog('  Smallness/parameter weights will be scaled to compensate for length scales\n');
    end
    doPaint.advanced.applyLengthScales = MB_state.main.advanced.applyLengthScales;
    if doPaint.advanced.applyLengthScales
        writeLog('  Smoothness weights will be used to implement length scales\n');
    end
    doPaint.advanced.depthCompensation = MB_state.main.advanced.depthCompensation;
    if doPaint.advanced.depthCompensation
        writeLog('  Weights will be scaled to compensate for depth/distance weighting\n');
    end
    doPaint.advanced.normaliseWeights = MB_state.main.advanced.normaliseWeights;
    if doPaint.advanced.normaliseWeights
        writeLog('  Weights will be normalised to prevent numerical precision errors\n');
    end
    doPaint.doBuffers = MB_state.main.advanced.doBuffers;
    if doPaint.doBuffers
        writeLog('  Buffers will be applied.\n');
    end
    
    if ~isempty(lengthScaleWarning)
        writeLog('\nSPECIFIED LENGTH SCALES:\n');
        for i = 1:length(lengthScaleWarning),
            writeLog(lengthScaleWarning{i});
        end
    end
    

% =========================================================================
% PROCESS MAIN INPUT DIALOG
% --------------------------
function [ok, MB_state, doProperty, drilling] = userInput_processPropEstimatesDialog(MB_state, doProperty)

    [ok, MB_state] = dialogBox_propEstimates1(MB_state, doProperty.modelTypes.bounds);
    if ~ok,
        drilling = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    doProperty.estimates.manual = MB_state.propEstimates.sources.manual;
    doProperty.estimates.manualPropertyFile = MB_state.propEstimates.sources.manualFile;
    if doProperty.estimates.manual
        writeLog('Manual property estimates will be loaded from: %s\n', doProperty.estimates.manualPropertyFile);
    end
    doProperty.estimates.aggregate = MB_state.propEstimates.sources.auto;
    doProperty.estimates.refineList = MB_state.propEstimates.sources.refineList;
    doProperty.estimates.aggregateCalculate = ~MB_state.propEstimates.sources.prior;
    doProperty.estimates.refStat = MB_state.propEstimates.sources.refStat;
    if doProperty.modelTypes.bounds
        doProperty.estimates.boundsStat = MB_state.propEstimates.sources.boundsStat;
    else
        doProperty.estimates.boundsStat = [];
    end
    doProperty.estimates.matlabPropertyfile = MB_state.propEstimates.sources.priorFile;

    doProperty.estimates.dataTypeFlags.doSamples = MB_state.propEstimates.sources.surfSamp;
    doProperty.estimates.dataTypeFlags.doDrilling = MB_state.propEstimates.sources.drilling;
    doProperty.estimates.dataTypeFlags.doTranslation = MB_state.propEstimates.sources.doTranslation;
    doProperty.estimates.dataTypeFiles.samplefile = MB_state.propEstimates.sources.surfSampFile;
    doProperty.estimates.dataTypeFiles.drilling.geologyfile = MB_state.propEstimates.sources.drillGeolFile;
    doProperty.estimates.dataTypeFiles.drilling.propertyfile = MB_state.propEstimates.sources.drillPropFile;
    doProperty.estimates.dataTypeFiles.translationfile = MB_state.propEstimates.sources.translationFile;
    
    drilling.interval = str2double(MB_state.propEstimates.sources.drillingInterval);

    if doProperty.estimates.aggregate
        if doProperty.estimates.aggregateCalculate
            writeLog('Automatic property estimates will be calculated using:\n');
            if doProperty.estimates.dataTypeFlags.doSamples
                writeLog('  Surface samples from: %s\n', doProperty.estimates.dataTypeFiles.samplefile);
            end
            if doProperty.estimates.dataTypeFlags.doDrilling
                writeLog('  Drilling property measurements from: %s\n', doProperty.estimates.dataTypeFiles.drilling.propertyfile);
                writeLog('  Drilling geology logs from: %s\n', doProperty.estimates.dataTypeFiles.drilling.geologyfile);
                writeLog('    Resampled at: %g m intervals\n', drilling.interval);
            end
            if doProperty.estimates.dataTypeFlags.doTranslation
                writeLog('  Using translations from: %s\n', doProperty.estimates.dataTypeFiles.translationfile);
            end
        else
            writeLog('Automatic property estimates will be loaded from: %s\n', doProperty.estimates.matlabPropertyfile);
        end
%         writeLog('\nAutomatic reference property estimated by: Mean\n');
%         if doProperty.modelTypes.bounds
%             writeLog('Automatic bounds estimated by: %s\n', boundsList{doProperty.estimates.boundsStat});
%         end
    end
    
    
function [ok, MB_state, rawAggregateProperties] = userInput_processPropEstimateSelectionDialog(MB_state, rawAggregateProperties)

    [ok, MB_state] = dialogBox_selectPropEstimates(MB_state, rawAggregateProperties);
    if ~ok,
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    if MB_state.propEstimates.selection.exclude
        [excludedList, toExclude] = intersect(rawAggregateProperties.geologyCodes, MB_state.propEstimates.selection.selectedCodes);
    else
        % List of codes is to include so we need to switc the selection
        [excludedList, toExclude] = setdiff(rawAggregateProperties.geologyCodes, MB_state.propEstimates.selection.selectedCodes);
    end

    nExclude = length(toExclude);
    
    if isempty(toExclude)
        return;
    elseif nExclude >= length(rawAggregateProperties.geologyCodes)
        rawAggregateProperties = [];
        MB_state.propEstimates.sources.auto = false;
        writeLog('All automatic property estimates were excluded.\n');
    else
        allfields = fields(rawAggregateProperties);
        for i = 1:length(allfields),
            if strncmpi(allfields(i),'Central_',8) || strncmpi(allfields(i),'CI_',3) || strncmpi(allfields(i),'Median',4) || strncmpi(allfields(i),'Mean',4) || strncmpi(allfields(i),'Stdev',5) || strcmpi(allfields(i),'Number') || strncmpi(allfields(i),'geology',7)
                rawAggregateProperties.(allfields{i})(toExclude) = [];
            end
        end
        
        for i = 1:nExclude
            if i > 1
                str = sprintf('%s; %s', str, excludedList{i});
            else
                str = sprintf('  %s', excludedList{i});
            end
        end
        writeLog('The following %d automatic property estimates were excluded:\n%s\n\n', nExclude, str);
    end
    
    
% =========================================================================
% PROCESS SAMPLING REQUIREMENTS
% --------------------------
function [ok, MB_state, sampling] = userInput_processSamplingDialog(MB_state, doPaint, doBounds, mesh)
    global LINE

    % Hardwire confidence interval percentages for 1, 2, 3, and 4 sigma. This
    % is used for calculating bounds from physical property measurements
    P_VALS_TWO_TAIL = [0.682689492137086; 0.954499736103642; 0.997300203936740; 0.999936657516334];
    
    [x z y] = meshgrid(mesh.widthsX, mesh.widthsZ, mesh.widthsY);
    cellSizeMode = mode([x(:); y(:); z(:)]);
    cellSize3D = median([x(:), y(:), z(:)]);
    
    if isempty(MB_state.sampling.blockWidth)
        % estimate the block size required to give > 30 blocks per cell
        newWidth = (prod(cellSize3D) / 30) .^ (1/3);
        % Round the new width to 2 decimal points, make sure it is above
        % 0.03 m (a physical point measurements), and make sure it is less
        % than 5 m (maximum realistic point measurement)
        newWidth = min(5, max(0.03, floor(newWidth * 100) / 100));
        MB_state.sampling.blockWidth = sprintf('%.2f', newWidth);
    end
    
    [ok, MB_state, mergeList, nBlocks] = dialogBox_sampling(MB_state, doPaint, doBounds, cellSizeMode, cellSize3D);
    if ~ok,
        sampling = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    writeLog('%s\nSAMPLING OPTIONS\n', LINE);

    sampling.mergePointsMethod = MB_state.sampling.mergePointsMethod;
    writeLog('Points will be merged using:\n  %s\n', mergeList{sampling.mergePointsMethod});

    sampling.boundsConf.index = MB_state.sampling.boundsConf;
    sampling.boundsConf.sigma = sampling.boundsConf.index;
    writeLog('Reference property will be calculated using: Mean\n');
    if doBounds
        writeLog('Bounds will be calculated at a: %d sigma confidence interval\n', sampling.boundsConf.sigma);
    end
    % Convert to one-tailed P values for Matlab
    sampling.boundsConf.Pval = P_VALS_TWO_TAIL(sampling.boundsConf.sigma) + ((1 - P_VALS_TWO_TAIL(sampling.boundsConf.sigma)) ./ 2);
    
    sampling.blockSize = repmat(str2double(MB_state.sampling.blockWidth), [1,3]);
    writeLog('Each cell will be divided into: %g m blocks (~%d per cell)\n', sampling.blockSize(1), nBlocks);

    sampling.blockThresh = str2double(MB_state.sampling.blockThreshold) / 100;
    if doBounds
        writeLog('Bounds will be assigned if: >%.2f %% of a cell''s blocks contain samples (~%d blocks per cell)\n', sampling.blockThresh * 100, max(round(nBlocks * sampling.blockThresh), 1));
    end

    
        
% =========================================================================
% GET CROPPING OPTIONS
% --------------------------
function [crop] = userInput_getCroppingOptions(bmCropOptions)
    % Define default dialog box options
    dlgOptions.Resize='on';
    dlgOptions.WindowStyle='normal';
    dlgOptions.Interpreter='tex';

    writeLog('Get cropping options...');
    listdlg_title = '4.0.0: Select a constraint model cropping method';
    listdlg_prompts = {'Crop model to bowl region';...
        'Crop model to lateral data extent';...
        'Do not crop model'};
    [bmCropOptions.index,ok] = listdlg('ListString',listdlg_prompts,...
                             'SelectionMode','single',...
                             'ListSize',[300 150],...
                             'InitialValue',bmCropOptions.index,...
                             'Name',listdlg_title,...
                             'PromptString',{'Choose a method for cropping the model constraints.';'Cropping removes constraints that cannot be supported';'by the available geophysical data.'});
    if ~ok || isempty(bmCropOptions.index)
        error('MATLAB:buildModel:UserCancelled','User cancelled.');
    end
    writeLog('-----------------------------------\nLIST BOX %s\n', listdlg_title);
    writeLog('Selected cropping method: %s\n', listdlg_prompts{bmCropOptions.index});

    switch bmCropOptions.index
        case 1
            % Crop to bowl
            crop.flags.withBowl = 1;
            crop.flags.withData = 0;
            crop.flags.none = 0;
        case 2
            % Crop to mesh
            crop.flags.withBowl = 0;
            crop.flags.withData = 1;
            crop.flags.none = 0;
        case 3
            % No cropping
            crop.flags.withBowl = 0;
            crop.flags.withData = 0;
            crop.flags.none = 1;
        otherwise
            error('MATLAB:buildModel','Unexpected cropping method selection.');
    end
    
    % Prompt for and process options for cropping with each of the
    % different methods
    if crop.flags.withData || crop.flags.withBowl
        writeLog('Get user options...');
        
        mask = logical([1; crop.flags.withBowl]);
        inputdlg_title = '4.1.0: Crop options';
        inputdlg_prompts = {'{\bfPath to UBC-GIF geophysical data file}. Constraints will only be derived for cells within the lateral extent of the data at surface:';...
            '{\bfPath to mesh file over the core volume}. At depth, constraints will only be derived for cells within the lateral extent of this mesh (ie, bottom of a bowl):'};
        values = inputdlg(inputdlg_prompts(mask),inputdlg_title,1,bmCropOptions.defaults(mask),dlgOptions);
        if isempty(values)
            error('User cancelled, no input options defined.')
        end
        % Print options to log file
        writeDialogtoLogFile(inputdlg_title, inputdlg_prompts(mask), values)

        bmCropOptions.defaults(mask) = values; 
        
        % Meshfile
        crop.files.dataFile = bmCropOptions.defaults{1};
        crop.files.bowlCoreMeshFile = bmCropOptions.defaults{2};
    else
        crop.files.dataFile = 'data.grv';
        crop.files.bowlCoreMeshFile = 'mesh.msh';
    end

    % Save these options for next time
    save bmBuildModel.mat bmCropOptions -append
    


function [ok, MB_state, doAntiDepthWeighting, depthWeight] = userInput_processWeightScalingDialog(MB_state, depthWeight, doSmoothnessWeights, doBuffers, nCellsTotal)
    global LINE

    writeLog('\n%s\nANTI-DEPTH/DISTANCE WEIGHTING OPTIONS\n', LINE);
    
    lists.inBuffers = {'Full weight scaling (high confidence in buffer properties)';
        'Half-power weight scaling (medium confidence in buffer properties)';
        'No weight scaling in buffers (low confidence in buffer properties)'};
    lists.whichWeights = {'Nothing';
        'Smallness weights only';
        'Smallness and smoothness weights'};
    lists.type = {'Distance weighting only';
        'Depth weighting only';
        'Hybrid: distance for smallness; depth for smoothness'};
    if ~doSmoothnessWeights
        lists.whichWeights(3) = [];
    end

    [ok, MB_state, weights] = dialogBox_depthWeightScaling(MB_state, doBuffers, lists, nCellsTotal);
    if ~ok,
        doAntiDepthWeighting = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');
    
    if MB_state.weigthScaling.whichWeights == 1
        % No scaling
        doAntiDepthWeighting = false;
        depthWeight.options.whichWeights = 1;
        depthWeight.options.method = 1;

        writeLog('Distance or depth scaling will NOT be applied.\n');
        return
    else
        % Subtract 1 from scalingType to determine scaling method
        doAntiDepthWeighting = true;
        depthWeight.options.whichWeights = MB_state.weigthScaling.whichWeights - 1;

        writeLog('Distance or depth scaling will be applied to: %s\n', lists.whichWeights{MB_state.weigthScaling.whichWeights});
    end
    
    if doBuffers
        depthWeight.options.inBuffers = MB_state.weigthScaling.inBuffers;
        writeLog('Buffers will have: %s\n', lists.inBuffers{MB_state.weigthScaling.inBuffers});
    else
        depthWeight.options.inBuffers = 3; % No weights in buffers
    end
        
    depthWeight.options.method = MB_state.weigthScaling.type;
    writeLog('Scaling will be based on: %s\n', lists.type{MB_state.weigthScaling.type});    
    switch (depthWeight.options.method)
        case 1
            % Distance weighting
%             scaleFileSuffix = [scaleFileSuffix 'Dist'];
            depthWeight.files.depthWeightsFile = [];
            depthWeight.files.distWeightsFile = MB_state.weigthScaling.distFile;
            depthWeight.depth.depthWtz = [];
            depthWeight.distance.distWtz = weights.distWtz;
        case 2
            % Depth weighting
%             scaleFileSuffix = [scaleFileSuffix 'Depth'];
            depthWeight.files.depthWeightsFile = MB_state.weigthScaling.depthFile;
            depthWeight.files.distWeightsFile = [];
            depthWeight.depth.depthWtz = weights.depthWtz;
            depthWeight.distance.distWtz = [];
        otherwise
            % Hybrid weighting
%             scaleFileSuffix = [scaleFileSuffix 'Hybrid'];
            depthWeight.files.depthWeightsFile = MB_state.weigthScaling.depthFile;
            depthWeight.files.distWeightsFile = MB_state.weigthScaling.distFile;
            depthWeight.depth.depthWtz = weights.depthWtz;
            depthWeight.distance.distWtz = weights.distWtz;
    end                    
    
    % Hardwire to load files, the only option in the GUI at this stage
    depthWeight.options.loadOrCalculate = 0;    
    if ~isempty(depthWeight.files.depthWeightsFile)
        writeLog('Depth weights loaded from: %s\n', depthWeight.files.depthWeightsFile);    
    else
        writeLog('Depth weights were not required.\n');    
    end
    if ~isempty(depthWeight.files.distWeightsFile)
        writeLog('Distance weights loaded from: %s\n', depthWeight.files.distWeightsFile);    
    else
        writeLog('Distance weights were not required.\n');    
    end


    
% =========================================================================
% PROCESS BUFFER INPUT DIALOG
% --------------------------
function [ok, MB_state, smoothness] = userInput_processSmoothnessDialog(MB_state, doPriorRef, doPaint, isChargeability)
    global LINE

    writeLog('\n%s\nSMOOTHNESS WEIGHT OPTIONS\n', LINE);

    [ok, MB_state, layerWeights] = dialogBox_smoothness(MB_state, doPriorRef, doPaint.geologyModel, doPaint.domainModel & doPaint.cover, doPaint.doBuffers, isChargeability);
    if ~ok,
        smoothness = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    smoothness.magnitude = MB_state.smoothness.gradientMag;
    if doPriorRef
        smoothness.includePrior = MB_state.smoothness.priorRef;
    else
        smoothness.includePrior = false;
    end
    if doPaint.doBuffers && ~smoothness.includePrior
        smoothness.onBuffers = MB_state.smoothness.inBuffers;
    else
        smoothness.onBuffers = false;
    end
    if smoothness.magnitude > 0
        writeLog('Property gradients will be used to define smoothness weights in the range: %g to %g\n', 10.^(-smoothness.magnitude), 10.^smoothness.magnitude);
        if doPriorRef && smoothness.includePrior
            writeLog('Property gradients will include the prior reference model\n');
        elseif doPriorRef
            writeLog('Property gradients will NOT include the prior reference model\n');
        end       
        if doPaint.doBuffers
            if smoothness.onBuffers
                writeLog('Property gradients will include the buffers\n');
            else
                writeLog('Property gradients will NOT include the buffers\n');
            end
        end
    else
        writeLog('Property gradients will NOT be used to define smoothness weights\n');
    end
    
    smoothness.weightAtEdges = str2double(MB_state.smoothness.smthData);
    writeLog('\nSmoothness weight at edge of data constraints: %g\n', smoothness.weightAtEdges);
    
    if doPaint.doBuffers
        smoothness.weightAtBufferEdges = str2double(MB_state.smoothness.smthBuffer);
        writeLog('Smoothness weight at edge of buffer constraints: %g\n', smoothness.weightAtBufferEdges);
    else
        smoothness.weightAtBufferEdges = 1;
    end
    
    if doPaint.geologyModel
        smoothness.geolContactW = str2double(MB_state.smoothness.smthGeolContact);
        writeLog('Smoothness weight on 3D geological model contacts: %g\n', smoothness.geolContactW);
    else
        smoothness.geolContactW = 1e6;
    end
        
    if doPaint.cover
        smoothness.coverContactW = str2double(MB_state.smoothness.smthCover);
        writeLog('Smoothness weight at the base of the cover domain: %g\n', smoothness.coverContactW);
    else
        smoothness.coverContactW = 1e6;
    end

    smoothness.charge.doWeights = false;
    smoothness.charge.layerWeights = [];
    smoothness.charge.topo = [];
    if isChargeability
        smoothness.charge.doWeights = MB_state.smoothness.charge.doWeights;
        % If not using weights, layerWeights will be a 1 element vector
        % with the value 1
        smoothness.charge.layerWeights = layerWeights;
        if smoothness.charge.doWeights
            writeLog('\nChargeability smoothness layer weights will be used on the top %d layers:\n', length(smoothness.charge.layerWeights));
            for i = 1:length(smoothness.charge.layerWeights)
                if i == 1
                    str = sprintf('  Weights: %.1f', smoothness.charge.layerWeights(i));
                else
                    str = sprintf('%s, %.1f', smoothness.charge.layerWeights(i));
                end
            end
            writeLog(str);
            
            smoothness.charge.topo.index = MB_state.smoothness.charge.topoModelIndex;
            smoothness.charge.topo.filename = MB_state.topo.models(MB_state.smoothness.charge.topoModelIndex).filename;
            smoothness.charge.topo.NDV = MB_state.topo.models(MB_state.smoothness.charge.topoModelIndex).NDV;
            writeLog('  Topography model: %s\n  Topography no-data-value: %g\n', smoothness.charge.topo.filename, smoothness.charge.topo.NDV);
        else
            writeLog('\nChargeability smoothness layer weights will NOT be used\n');
        end
    end
    
    
    
% =========================================================================
% PROCESS BUFFER INPUT DIALOG
% --------------------------
function [ok, MB_state, bufferMethod, bufferDistances, ellipsoids] = userInput_processBuffersDialog(MB_state, doPaint, doBounds, ellipsoids)

    [ok, MB_state, refList, boundsList] = dialogBox_buffers(MB_state, doPaint, doBounds, ellipsoids.needDefaultEllipsoid);
    if ~ok,
        bufferMethod = [];
        bufferDistances = [];
        ellipsoids = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    bufferMethod.ref = MB_state.buffer.refMethod;
    writeLog('Reference model buffer method:\n  %s\n', refList{bufferMethod.ref});
    
    bufferMethod.useDefaultWs = MB_state.buffer.useDefaultWs;
    if bufferMethod.useDefaultWs
        writeLog('Smallness weights model buffer method:\n  Default smallness/parameter weights inside buffers\n');
    else
        writeLog('Smallness weights model buffer method:\n  %s\n', refList{bufferMethod.ref});
    end
    
    if doBounds
        bufferMethod.bounds = MB_state.buffer.boundsMethod;
        writeLog('Bounds model buffer method:\n  %s\n', boundsList{bufferMethod.bounds});
    else
        bufferMethod.bounds = 4; % Default bounds only
    end
    
    bufferDistances = zeros(length(doPaint.mask),1);
    
    writeLog('\nMAXIMUM BUFFER RADII:\n');
    
    if doPaint.surfaceSamples
        bufferDistances(1) = str2double(MB_state.buffer.size.surfaceSamps);
        writeLog('  Surface sample measurements:    %7.1f m\n', bufferDistances(1));
    end
    if doPaint.drillingSamples
        bufferDistances(2) = str2double(MB_state.buffer.size.drillingProps);
        writeLog('  Drilling property measurements: %7.1f m\n', bufferDistances(2));
    end
    if doPaint.drillingLogs
        bufferDistances(3) = str2double(MB_state.buffer.size.drillingLogs);
        writeLog('  Drilling geology logs:          %7.1f m\n', bufferDistances(3));
    end
    if doPaint.outcropMap
        bufferDistances(4) = str2double(MB_state.buffer.size.outcropMap);
        writeLog('  Outcrop maps:                   %7.1f m\n', bufferDistances(4));
    end
    if doPaint.basementMap
        bufferDistances(5) = str2double(MB_state.buffer.size.basementMap);
        writeLog('  Basement maps:                  %7.1f m\n', bufferDistances(5));
    end
    if doPaint.seismic
        bufferDistances(6) = str2double(MB_state.buffer.size.crossSections);
        writeLog('  Cross section interps:          %7.1f m\n', bufferDistances(6));
    end
    
    if ellipsoids.needDefaultEllipsoid
        % NOTE: ellipsoids storage is allocated when the domain model is
        % processed because of the option to assign different buffer
        % orientations in different domains. If no domain model is assigned
        % then a default sphere is stored as the ellipsoid. That gets
        % replaced here by whatever the user decides. If a domain model
        % and/or cover unit is defined, then this section only replaces the
        % default ellipsoid values stored as index 1.
        % Define ellipsoid proportional axes lengths
        strike = str2double(MB_state.buffer.strike);
        dip = str2double(MB_state.buffer.dip);
        pitch = str2double(MB_state.buffer.pitch);
        ellipsoids.bLengthInterAxis(1) = str2double(MB_state.buffer.intAxis);
        ellipsoids.cLengthMinorAxis(1) = str2double(MB_state.buffer.minorAxis);
        writeLog('\nDEFAULT BUFFER ELLIPSOID:\n', bufferDistances(6));
        writeLog('  Strike: %5.1f\n', strike);
        writeLog('  Dip:    %5.1f\n', dip);
        writeLog('  Pitch:  %5.1f\n', pitch);
        writeLog('  Intermediate axis ratio: %4.2f (range of %.1f to %.1f m)\n', ellipsoids.bLengthInterAxis(1), ellipsoids.bLengthInterAxis(1) .* min(bufferDistances(doPaint.mask)), ellipsoids.bLengthInterAxis(1) .* max(bufferDistances(doPaint.mask)));
        writeLog('  Minor axis ratio:        %4.2f (range of %.1f to %.1f m)\n', ellipsoids.cLengthMinorAxis(1), ellipsoids.cLengthMinorAxis(1) .* min(bufferDistances(doPaint.mask)), ellipsoids.cLengthMinorAxis(1) .* max(bufferDistances(doPaint.mask)));
        
        % Calculate default ellipsoid definition
%         [ellipsoids.ellipsoidAxes_in_cartesianSpace(:,:,1), ellipsoids.rotationMatrix(:,:,1)] = ...
%             defineEllipsoid(str2double(values{1}), str2double(values{2}), str2double(values{3}), ellipsoids.bLengthInterAxis(1), ellipsoids.cLengthMinorAxis(1));
        ellipsoids.ellipsoidAxes_in_cartesianSpace(:,:,1) = ...
            defineEllipsoid(strike, dip, pitch, ellipsoids.bLengthInterAxis(1), ellipsoids.cLengthMinorAxis(1));
    end
    

% =========================================================================
% SET DEFAULTS
% -------------------------
function [MB_state] = userInput_createState(MB_session_state, sessionfile, currDirectory)
    CURR_VERSION = 201100812.0;

    % Check settings file exists, and is valid for the current version
    isOld = false;
    freshStart = true;
    
    if exist([currDirectory 'bmBuildModel.mat'], 'file') == 2
        varlist = whos('-file','bmBuildModel.mat');
        if ismember('MB_state', {varlist.name})
            load([currDirectory 'bmBuildModel.mat'], 'MB_state');
            MB_old_state = MB_state;
            clear MB_state
            if isfield(MB_old_state, 'version') && MB_old_state.version == CURR_VERSION
                freshStart = false;
            else
                clear MB_old_state
                isOld = true;
            end
        else
            isOld = true;
        end
    end

    if ~isempty(MB_session_state) && ~isempty(sessionfile)
        useSession = true;
    else
        useSession = false;
    end

    % Show warning if settings are superceeded
    if isOld
        h = warndlg('A previous settings file is present but is for an old version of ModelBuilder. Will start all settings from scratch.','Old version of settings file','modal');
        uiwait(h);
        writeLog('\nUSING DEFAULT OPTIONS\n');
    else
        writeLog('\nUSING PREVIOUSLY DEFINED OPTIONS AS DEFAULTS\n');
    end
    
    %  Set current version
    MB_state.version = CURR_VERSION;
    MB_state.currDirectory = currDirectory;
    
    if ~freshStart
        hasMain = isfield(MB_old_state, 'main');
        hasPropEstimates = isfield(MB_old_state, 'propEstimates');
        hasData = isfield(MB_old_state, 'data');
%         hasBuffer = isfield(MB_old_state, 'buffer');
    else
        hasMain = false;
        hasPropEstimates = false;
        hasData = false;
%         hasBuffer = false;
    end
    
    if ~useSession
        % Check meshfile group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'sessionfile')
            MB_state.main.sessionfile = MB_old_state.main.sessionfile;
        else
            MB_state.main.sessionfile = '';
        end

        % Check meshfile group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'useSessionfile')
            MB_state.main.useSessionfile = MB_old_state.main.useSessionfile;
        else
            MB_state.main.useSessionfile = false;
        end
        
        % Check meshfile group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'meshfile')
            MB_state.main.meshfile = MB_old_state.main.meshfile;
        else
            MB_state.main.meshfile = 'mesh.msh';
        end

        % Check datatype group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'dataTypes')
            MB_state.main.dataTypes = MB_old_state.main.dataTypes;
        else
            MB_state.main.dataTypes.surfSamp = false;
            MB_state.main.dataTypes.drillProps = false;
            MB_state.main.dataTypes.drillGeol = false;
            MB_state.main.dataTypes.outcrop = false;
            MB_state.main.dataTypes.basement = false;
            MB_state.main.dataTypes.xsection = false;
            MB_state.main.dataTypes.geol3D = false;
            MB_state.main.dataTypes.domain3D = false;

            MB_state.main.dataTypes.surfSampWs = '10';
            MB_state.main.dataTypes.drillPropsWs = '10';
            MB_state.main.dataTypes.drillGeolWs = '5';
            MB_state.main.dataTypes.outcropWs = '5';
            MB_state.main.dataTypes.basementWs = '2';
            MB_state.main.dataTypes.xsectionWs = '2';
        end

        % Check property group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'property')
            MB_state.main.property = MB_old_state.main.property;
        else
            MB_state.main.property.index = 1;
            MB_state.main.property.namesList = {'Density';'Magnetic Susceptibility';'Magnetic Vector';'Chargeability'};
            MB_state.main.property.namesListAbbrev = {'den';'magsus';'magvec';'charge'};
            MB_state.main.property.units = {'g/cm^3';'SI';'SI or A/m';'Chargeability'};
            MB_state.main.property.minCutoff = {'1.0';'0.0';'0.0';'0.0'};
            MB_state.main.property.maxCutoff = {'5.5';'3.0';'3.0';'1000'};
            MB_state.main.property.conversionFactor = {'1.0';'1e-3';'1e-3';'1.0'};
            MB_state.main.property.background = {'2.7';'0.0';'0.0';'0.0'};
            MB_state.main.property.lowerBound = {'1.5';'0.0';'-10';'0.0'};
            MB_state.main.property.upperBound = {'4.5';'1.0';'10';'100'};
            MB_state.main.property.upperBound = {'4.5';'1.0';'10';'100'};
            MB_state.main.property.defaultWs = '1.0';
            MB_state.main.property.usePriorModel = false;
            MB_state.main.property.priorModelName = [];
        end

        % Check property group exists & update if needed
        if ~freshStart && hasMain && isfield(MB_old_state.main, 'modelTypes')
            MB_state.main.modelTypes = MB_old_state.main.modelTypes;
        else
            MB_state.main.modelTypes.ref  = true; % Do reference model?
            MB_state.main.modelTypes.bounds = true; % Do bounds model?
            MB_state.main.modelTypes.weights = true; % Do smoothness weights model?
        end
        
        % Check meshfile group exists & update if needed
        if ~freshStart && hasPropEstimates && isfield(MB_old_state.propEstimates, 'sources')
            MB_state.propEstimates.sources = MB_old_state.propEstimates.sources;
            if ~isfield(MB_state.propEstimates.sources, 'refineList')
                MB_state.propEstimates.sources.refineList = false;
            end        
        else
            MB_state.propEstimates.sources.manual = false;
            MB_state.propEstimates.sources.manualFile = [];
            MB_state.propEstimates.sources.auto = false;
            MB_state.propEstimates.sources.refineList = false;
            MB_state.propEstimates.sources.prior = false;
            MB_state.propEstimates.sources.refStat = 1;
            MB_state.propEstimates.sources.boundsStat = 5;
            MB_state.propEstimates.sources.priorFile = [];
            MB_state.propEstimates.sources.surfSamp = false;
            MB_state.propEstimates.sources.surfSampFile = [];
            MB_state.propEstimates.sources.drilling = false;
            MB_state.propEstimates.sources.drillPropFile = [];
            MB_state.propEstimates.sources.drillGeolFile = [];
            MB_state.propEstimates.sources.drillingInterval = '0.1';
            MB_state.propEstimates.sources.doTranslation = false;
            MB_state.propEstimates.sources.translationFile = [];
        end

        % Check meshfile group exists & update if needed
        if ~freshStart && hasPropEstimates && isfield(MB_old_state.propEstimates, 'selection')
            MB_state.propEstimates.selection = MB_old_state.propEstimates.selection;
        else
            MB_state.propEstimates.selection.sortBy = 'geologyCodes';
            MB_state.propEstimates.selection.selectedCodes = [];
            MB_state.propEstimates.selection.exclude = true;
        end

        % Check surface samples group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'surfSamps')
            MB_state.data.surfSamps = MB_old_state.data.surfSamps;
        else
            MB_state.data.surfSamps.filename = [];
            MB_state.data.surfSamps.doForceToTopo = true;
            MB_state.data.surfSamps.topoModelIndex = 1;
        end

        % Check domains group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'domains')
            MB_state.data.domains = MB_old_state.data.domains;
        else
            MB_state.data.domains.modelFilename = [];
            MB_state.data.domains.defFilename = [];
            MB_state.data.domains.orientFilename = [];
            MB_state.data.domains.doCover = false;
            MB_state.data.domains.cover.topoModelIndex = 1;
            MB_state.data.domains.cover.depth = '0.0';
            % Many of these specific parameters will get set to appropriate
            % defaults in the defineDomainModel function once we know which
            % property we are using and what the mesh is.
            MB_state.data.domains.cover.ref = [];
            MB_state.data.domains.cover.ws = [];
            MB_state.data.domains.cover.lb = [];
            MB_state.data.domains.cover.ub = [];
            MB_state.data.domains.cover.LS_EW = [];
            MB_state.data.domains.cover.LS_NS = [];
            MB_state.data.domains.cover.LS_vert = [];
            MB_state.data.domains.cover.trustGeology = false;
            MB_state.data.domains.cover.strike = '0';
            MB_state.data.domains.cover.dip = '0';
            MB_state.data.domains.cover.pitch = '0';
            MB_state.data.domains.cover.intAxis = '1.0';
            MB_state.data.domains.cover.minorAxis = '0.3';
        end

        % Check domains group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'geology')
            MB_state.data.geology = MB_old_state.data.geology;
        else
            MB_state.data.geology.modelFilename = [];
            MB_state.data.geology.defFilename = [];
        end

        % Check surface samples group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'drilling')
            MB_state.data.drilling = MB_old_state.data.drilling;
        else
            MB_state.data.drilling.interval = '0.1';
            MB_state.data.drilling.priorTracesfile = [];
            MB_state.data.drilling.collarfile = [];
            MB_state.data.drilling.surveyfile = [];
            MB_state.data.drilling.saveTraces = true;
            MB_state.data.drilling.propertyfile = [];
            MB_state.data.drilling.geologyfile = [];
            MB_state.data.drilling.plotTraces = false;
            MB_state.data.drilling.saveTraces = true;
            % Will be define to include date at runtime
            MB_state.data.drilling.saveTracesFile = [];
            MB_state.data.drilling.usePriorTraces = false;
        end

        % Check surface samples group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'outcropmap')
            MB_state.data.outcropmap = MB_old_state.data.outcropmap;
        else
            MB_state.data.outcropmap.topoModelIndex = 1;
            MB_state.data.outcropmap.depth = '0.0';
            MB_state.data.outcropmap.sampling = 1;
            MB_state.data.outcropmap.displayMaps = false;
            MB_state.data.outcropmap.assignWhitespace = false;
            MB_state.data.outcropmap.whitespaceRef = [];
            MB_state.data.outcropmap.whitespaceLb = [];
            MB_state.data.outcropmap.whitespaceUb = [];
            MB_state.data.outcropmap.maplist = [];
        end

        % Check surface samples group exists & update if needed
        if ~freshStart && hasData && isfield(MB_old_state.data, 'basementmap')
            MB_state.data.basementmap = MB_old_state.data.basementmap;
        else
            MB_state.data.basementmap.topoModelIndex = 1;
            MB_state.data.basementmap.depth = '0.0';
            MB_state.data.basementmap.sampling = 1;
            MB_state.data.basementmap.displayMaps = false;
            MB_state.data.basementmap.assignWhitespace = false;
            MB_state.data.basementmap.whitespaceRef = [];
            MB_state.data.basementmap.whitespaceLb = [];
            MB_state.data.basementmap.whitespaceUb = [];
            MB_state.data.basementmap.maplist = [];
        end

    else
        % Get pre-defined params from MB_state in the session file
        MB_state = MB_session_state;
        % Add new sessionfile info
        MB_state.main.useSessionfile = true;
        MB_state.main.sessionfile = sessionfile;
    end
    
    % Check type group exists & update if needed
    if ~freshStart && hasMain && isfield(MB_old_state.main, 'type')
        MB_state.main.type = MB_old_state.main.type;
    else
        MB_state.main.type = 'ubc'; % 'ubc'
    end
    
    % Check type group exists & update if needed
    if ~freshStart && hasMain && isfield(MB_old_state.main, 'weights')
        MB_state.main.weights = MB_old_state.main.weights;
    else
        MB_state.main.weights.voxi.param = '0.0001'; % global parameter/ws weight
        MB_state.main.weights.voxi.dx = '1'; % global dx weight
        MB_state.main.weights.voxi.dy = '1'; % global dy weight
        MB_state.main.weights.voxi.dz = '1'; % global dz weight
        MB_state.main.weights.ubc.dx = '100'; % global Lx
        MB_state.main.weights.ubc.dy = '100'; % global Ly
        MB_state.main.weights.ubc.dz = '100'; % global Lz
    end
    
    % Check property group exists & update if needed
    if ~freshStart && hasMain && isfield(MB_old_state.main, 'advanced')
        MB_state.main.advanced = MB_old_state.main.advanced;
    else
        MB_state.main.advanced.doCrop = false;
        MB_state.main.advanced.lengthScaleCompensation = true;
        MB_state.main.advanced.applyLengthScales = false;
        MB_state.main.advanced.normaliseWeights = false;
        MB_state.main.advanced.depthCompensation = false;
        MB_state.main.advanced.doBuffers = false;
    end

    % Check topo group exists & update if needed
    if ~freshStart && isfield(MB_old_state, 'topo')
        MB_state.topo = MB_old_state.topo;
    else
        MB_state.topo.num = 0;
        MB_state.topo.models(1).name = {''};
        MB_state.topo.models(1).NDV = [];
        MB_state.topo.models(1).filename = {''};
    end

    % Check surface samples group exists & update if needed
    if ~freshStart && isfield(MB_old_state, 'buffer')
        MB_state.buffer = MB_old_state.buffer;
    else
        MB_state.buffer.refMethod = 1;
        MB_state.buffer.useDefaultWs = false;
        MB_state.buffer.boundsMethod = 1;
        MB_state.buffer.strike = '045';
        MB_state.buffer.dip = '45';
        MB_state.buffer.pitch = '45';
        MB_state.buffer.intAxis = '1.0';
        MB_state.buffer.minorAxis = '1.0';
        MB_state.buffer.size.surfaceSamps = '100';
        MB_state.buffer.size.drillingProps = '100';
        MB_state.buffer.size.drillingLogs = '100';
        MB_state.buffer.size.outcropMap = '100';
        MB_state.buffer.size.basementMap = '100';
        MB_state.buffer.size.crossSections = '100';
    end

    % Check sampling group exists & update if needed
    if ~freshStart && isfield(MB_old_state, 'sampling')
        MB_state.sampling = MB_old_state.sampling;
    else
        MB_state.sampling.mergePointsMethod = 1;
        MB_state.sampling.boundsConf = 2;
        MB_state.sampling.blockWidth = [];
        MB_state.sampling.blockThreshold = '75';
    end
    
    % Check sampling group exists & update if needed
    if ~freshStart && isfield(MB_old_state, 'weigthScaling')
        MB_state.weigthScaling = MB_old_state.weigthScaling;
    else
        MB_state.weigthScaling.inBuffers = 3;
        MB_state.weigthScaling.whichWeights = 2;
        MB_state.weigthScaling.type = 3;
        MB_state.weigthScaling.depthFile = [];
        MB_state.weigthScaling.distFile = [];
    end
    
    % Check sampling group exists & update if needed
    if ~freshStart && isfield(MB_old_state, 'smoothness')
        MB_state.smoothness = MB_old_state.smoothness;
        if ~isfield(MB_state.smoothness, 'charge')
            MB_state.smoothness.charge.doWeights = true;
            MB_state.smoothness.charge.topWeight = '64';
            MB_state.smoothness.charge.decay = '2';
            MB_state.smoothness.charge.topoModelIndex = 1;
        end        
    else
        MB_state.smoothness.gradientMag = 1;
        MB_state.smoothness.inBuffers = false;
        MB_state.smoothness.priorRef = false;
        MB_state.smoothness.smthData = '10';
        MB_state.smoothness.smthBuffer = '2';
        MB_state.smoothness.smthGeolContact = '0.1';
        MB_state.smoothness.smthCover = '1';
        MB_state.smoothness.charge.doWeights = true;
        MB_state.smoothness.charge.topWeight = '64';
        MB_state.smoothness.charge.decay = '2';
        MB_state.smoothness.charge.topoModelIndex = 1;
    end
    
    save([currDirectory 'bmBuildModel.mat'], 'MB_state');