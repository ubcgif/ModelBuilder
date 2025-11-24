function out = pete2nick(controller,in)
% This function is used in Nick's buildModel function in place of user
% dialogs. Hence, if buildModel is written correctly, all the GUI elements
% in that function will be by passed.
%
% Authors: Peter Lelievre and Nick Williams

%error('not ready yet')
mb = controller.mb; % to avoid typing 'controller' multiple times below

switch(in)
    
    case('main mesh file name')
        out = mb.meshFile;
        
    case('main topography file name')
        out = mb.topographyFile;
        
    case('main topography no data value')
        out = mb.noDataValue;
        
    case('previous session data file name')
        error('case ''previous session data file name'' in function pete2nick is not supported')
        %out = mb.existingProjectFile; % TODO: not supported in the GUI
        
    case('use buffers flag')
        % Boolean flag indicating whether to apply buffers
        %           doPaint.doBuffers - flag to process buffer extrapolation
%         out = struct('doBuffers',mb.additionalOptions.buffering.useBuffers);
        % NW 17Aug:
        out = mb.additionalOptions.buffering.useBuffers;
        
    case('data type painting choices')
        % Structure of boolean flags indicating whether a data type is used or not
        %   doPaint: Structure of boolean flags indicating data types and some options
        %       DataType flags
        %           doPaint.surfaceSamples
        %           doPaint.drillingProperties - drilling property measurements
        %           doPaint.drillingLogs - drilling geology logs
        %           doPaint.outcropMap
        %           doPaint.basementMap
        %           doPaint.seismic - seismic interpretations
        %           doPaint.geologyModel - 3D geology model
        %           doPaint.domainModel - 3D domain model
        %           doPaint.mask - a logical vector indicating the first 6 data type choices above
        out = struct(...
            'surfaceSamples',mb.dataTypes.surfaceProperties.include,...
            'drillingSamples',mb.dataTypes.drillingProperties.include,...
            'drillingLogs',mb.dataTypes.drillingGeology.include,...
            'outcropMap',mb.dataTypes.outcropMap.include,...
            'basementMap',mb.dataTypes.basementMap.include,...
            'seismic',mb.dataTypes.seismicInterp.include,...
            'geologyModel',mb.dataTypes.geologyModel.include,...
            'domainModel',mb.dataTypes.domainModel.include,...
            'mask',[]);
%             'cover',[],... (NW: handled elsewhere)
%             'geologyLogsInCoverDomain',[]); (NW: handled elsewhere)
        out.mask = logical([out.surfaceSamples;out.drillingSamples;out.drillingLogs;out.outcropMap;out.basementMap;out.seismic]);
%         out.cover = ( out.drillingLogs & mb.dataTypes.domainModel.autoCover );
%         out.geologyLogsInCoverDomain = ( out.drillingLogs & mb.dataTypes.domainModel.coverTrustDrillingGeologyLogs ); % TODO: check this is correct
        
    case('output model types')
        %   Structure of boolean flags for the models to be created
        %       Model type flags
        %           doProperty.modelTypes.ref - Do reference model?
        %           doProperty.modelTypes.bounds - Do bounds model?
        %           doProperty.modelTypes.weights - Do smoothness weights model?
%         out = struct('modelTypes',[]);
%         out.modelTypes = struct(...
        % NW 17Aug:
        out = struct(...
            'ref',mb.constraintTypes.useRef,...
            'bounds',mb.constraintTypes.useBounds,...
            'weights',mb.constraintTypes.useWxyz);
        
    case('property choice')
        % Metadata for properties
        %       Property info
        %           doProperty.definition.name - Name of physical property ('Density' or 'Magnetic Susceptibility')
        %           doProperty.definition.nameAbbrev - Abbreviated name of physical property ('den' or 'magsus')
        %           doProperty.definition.units - Measurement units ('g/cm^3' or 'SI')
        %           doProperty.definition.minCutoff - Value of absolute minimum allowed value
        %           doProperty.definition.maxCutoff - Value of absolute maximum allowed value
        %           doProperty.definition.conversionFactor - Multiplicative factor to convert units (eg. '1e3' to convert 1e-3 SI to SI)
        name = mb.physPropParameters.getName;
        units = mb.physPropParameters.getUnits;
        fact = mb.physPropParameters.getFactor;
        maxVal = mb.physPropParameters.getInfo.max * fact;
        minVal = mb.physPropParameters.getInfo.min * fact;
%         out = struct('definition',[]);
%         out.definition = struct(...
        % NW 17Aug:
        out = struct(...
            'name',name,...
            'nameAbbrev',[],...
            'units','',...
            'minCutoff',minVal,...
            'maxCutoff',maxVal,...
            'conversionFactor',fact);
        switch(name)
            case('Density')
%                 out.definition.nameAbbrev = 'den';
%                 out.defintion.units = 'g/cm^3';
                % NW 17Aug:
                out.nameAbbrev = 'den';
                out.units = 'g/cm^3';
            case('Magnetic susceptibility')
%                 out.definition.nameAbbrev = 'magsus';
                % NW 17Aug:
                out.nameAbbrev = 'magsus';
                switch(units)
                    case('x10^-3 (SI)')
%                         out.defintion.units = '1e-3 SI';
                        % NW 17Aug:
                        out.units = '1e-3 SI';
                    case('(SI)')
%                         out.defintion.units = 'SI';
                        % NW 17Aug:
                        out.units = 'SI';
                    otherwise
                        error('Unknown physical property units in case ''property choice'' in function pete2nick.')
                end
            otherwise
                error('Unknown physical property name in case ''property choice'' in function pete2nick.')
        end
        
    case('property default values')
        % Floating point values indicating default properties
        %       Default values
        %           doProperty.default.ref - default reference property value
        %           doProperty.default.ws - default smallness weight
        %           doProperty.default.lb - default lower bound
        %           doProperty.default.ub - default upper bound
        %           doProperty.default.doPriorRef - flag to load a prior model as a default reference model;
        %           doProperty.default.priorModelName = file name for the prior model;
        fact = mb.physPropParameters.getFactor;
        info = mb.physPropParameters.getInfo;
%         out = struct('default',[]);
%         out.default = struct(...
        % NW 17Aug:
        doPriorRef = mb.physPropParameters.usePriorRef;
        if doPriorRef
            priorModelName = mb.physPropParameters.priorRefFile;
        else
            priorModelName = '';
        end
        out = struct(...
            'ref',info.ref * fact,...
            'ws',info.ws,...
            'lb',info.lower * fact,...
            'ub',info.upper * fact,...
            'doPriorRef',doPriorRef,...
            'priorModelName',priorModelName);
        
    case('make property estimate choices')
        % Boolean flags indicating property choices
        %       Property calculation choice flags
        %           doProperty.estimates.manual - use manual property estimates (from file)
        %           doProperty.estimates.aggregate - calculate property estimates
%         out = struct('estimates',[]);
%         out.estimates(...
        % NW 17Aug:
        out = struct(...
            'manual',mb.physPropEstimates.manualInclude,...
            'aggregate',mb.physPropEstimates.autoInclude);
        
    case('manual property estimate file name')
        if mb.physPropEstimates.manualInclude
            out = mb.physPropEstimates.manualFile;
        else
            out = '';
        end
        
    case('load or calculate property estimates')
        % Boolean flag
        %       Property calculation choice flags
        %           doProperty.estimates.aggregateCalculate - load (0) or calculate (1) the automatic property estimates
%         out = struct('estimates',[]);
%         out.estimates = struct('aggregateCalculate',mb.physPropEstimates.autoCalculate);
        % NW 17Aug:
        if mb.physPropEstimates.autoInclude
            out = mb.physPropEstimates.autoCalculate;
        else
            out = false;
        end
        
    case('matlab property estimate filename')
        if ~mb.physPropEstimates.autoCalculate && mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoFileInclude
            out = mb.physPropEstimates.autoFile;
        else
            out = '';
        end
        
    case('pick which aggregate statistics to use for bounds')
        % Indices into the matrix of property estimates (rawAggregateProperties)
        % loaded from 'priorprops.mat'.
        %           bmStatisticSelection.ref = 1 (hardwired).
        %           bmStatisticSelection.bounds - Choice of following 6 options (NOTE NEW DESCRIPTION 17AUG):
        %                 '68% Confidence Interval (-> 1 sigma)'
        %                 '95% Confidence Interval (-> 2 sigma)'
        %                 '99.7% Confidence Interval (-> 3 sigma)'
        %                 'Central 80% of data'
        %                 'Central 90% of data'
        %                 'Central 95% of data' **default
        out = mb.physPropEstimates.confidenceIndex;
        
    case('crop methods')
        %   Flags indicating which crop method to use.
        %   Note, this are mutually exculsive; only one should be true.
        %       crop.flags.withBowl - define a bowl shaped region. This is the best option is cropping is required
        %       crop.flags.withData - chop the constraints at the edge of the data
        %       crop.flags.none - (default). Do nothing.
        none = false;
        withBowl = false;
        withData = false;
        switch(mb.additionalOptions.modelVolume.getCropMethod)
            case('none')
                none = true;
            case('bowl')
                withBowl = true;
            case('data')
                withData = true;
            otherwise
                error('Unknown crop method in case ''crop methods'' in function pete2nick.')
        end
        out = struct('withBowl',withBowl,'withData',withData,'none',none);
        
    case('crop file names')
        %   File names
        %       crop.files.dataFile - file name of a UBC-GIF grav/mag data file. Used to define the lateral extent of data
        %       crop.files.bowlCoreMeshFile - file name for a core volume that will always contain constraints
        switch(mb.additionalOptions.modelVolume.getCropMethod)
            case('none')
                dataFile = '';
                meshFile = '';
            case('bowl')
                dataFile = mb.additionalOptions.modelVolume.cropDataFile;
				meshFile = mb.additionalOptions.modelVolume.cropMeshFile;
            case('data')
                dataFile = mb.additionalOptions.modelVolume.cropDataFile;
                meshFile = '';
            otherwise
                error('Unknown crop method in case ''crop methods'' in function pete2nick.')
        end
        out = struct(...
            'dataFile',dataFile,...
            'bowlCoreMeshFile',meshFile);
        
    case('surface samples filename')
        % file name of a surface sample data file
        if mb.dataTypes.surfaceProperties.include
            out = mb.dataTypes.surfaceProperties.samplesFile;
        else
            out = '';
        end
        
    case('force drape samples on topography')
        % Boolean flag indicating whether to fix sample heights onto topo surface
        if mb.dataTypes.surfaceProperties.include
            out = mb.dataTypes.surfaceProperties.drape;
        else
            out = false;
        end
    
    % NW 17Aug: HERE ARE ALL THE POSSIBLE CALLS TO FIND A TOPOGRAPHY FILE ==========================
    % Surface samples --------------------
    case('topography model filename: surface samples')
        % Filename for a topography model file (any UBC-GIF model with No Data air cells)
        if mb.dataTypes.surfaceProperties.include
            if mb.dataTypes.surfaceProperties.reuseTopo
                out = mb.topographyFile;
            else
                out = mb.dataTypes.surfaceProperties.topographyFile;
            end
        else
            out = '';
        end
        
    case('topography model no data value: surface samples')
        % Value assigned to air cells in the model
        if mb.dataTypes.surfaceProperties.reuseTopo
            out = mb.noDataValue;
        else
            out = mb.dataTypes.surfaceProperties.noDataValue;
        end
        
    % Cover Domain Model --------------------
    case('topography model filename: cover domain')
        % Filename for a topography model file (any UBC-GIF model with No Data air cells)
        if mb.dataTypes.domainModel.include
            if mb.dataTypes.domainModel.reuseTopo
                out = mb.topographyFile;
            else
                out = mb.dataTypes.domainModel.topographyFile;
            end
        else
            out = '';
        end
        
    case('topography model no data value: cover domain')
        % Value assigned to air cells in the model
        if mb.dataTypes.domainModel.reuseTopo
            out = mb.noDataValue;
        else
            out = mb.dataTypes.domainModel.noDataValue;
        end

    % Outcrop map --------------------
    case('topography model filename: Outcrop map')
        % Filename for a topography model file (any UBC-GIF model with No Data air cells)
        if mb.dataTypes.outcropMap.include
            if mb.dataTypes.outcropMap.reuseTopo
                out = mb.topographyFile;
            else
                out = mb.dataTypes.outcropMap.topographyFile;
            end
        else
            out = '';
        end
        
    case('topography model no data value: Outcrop map')
        % Value assigned to air cells in the model
        if mb.dataTypes.outcropMap.reuseTopo
            out = mb.noDataValue;
        else
            out = mb.dataTypes.outcropMap.noDataValue;
        end

    % Basement map --------------------
    case('topography model filename: Basement map')
        % Filename for a topography model file (any UBC-GIF model with No Data air cells)
        if mb.dataTypes.basementMap.include
            if mb.dataTypes.basementMap.reuseTopo
                out = mb.topographyFile;
            else
                out = mb.dataTypes.basementMap.topographyFile;
            end
        else
            out = '';
        end
        
    case('topography model no data value: Basement map')
        % Value assigned to air cells in the model
        if mb.dataTypes.basementMap.reuseTopo
            out = mb.noDataValue;
        else
            out = mb.dataTypes.basementMap.noDataValue;
        end

    % Depth/distance weights --------------------
    case('topography model filename: Depth/distance weights')
        % Filename for a topography model file (any UBC-GIF model with No
        % Data air cells)
        if mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex==1 % first list item is 'none'
            out = '';
        else
            if mb.additionalOptions.constraintsAtDepth.reuseTopo
                out = mb.topographyFile;
            else
                out = mb.additionalOptions.constraintsAtDepth.topographyFile;
            end
        end
        
    case('topography model no data value: Depth/distance weights')
        % Value assigned to air cells in the model
        if mb.additionalOptions.constraintsAtDepth.reuseTopo
            out = mb.noDataValue;
        else
            out = mb.additionalOptions.constraintsAtDepth.noDataValue;
        end
    % ================================================================

    case('property estimate data type flags')
        %   Boolean Flags
        %       estimateDataTypes.flags.doSamples - use surface sample data
        %       estimateDataTypes.flags.doDrilling - use drilling data
        %       estimateDataTypes.flags.doTranslation - use translation table to link different property labels/names/codes
%         out = struct('flags',[]);
%         out.flags = struct(...
        % NW 17Aug:
        out = struct(...
            'doSamples',(mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.surfaceSamplesInclude),...
            'doDrilling',(mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.drillingSamplesInclude),...
            'doTranslation',(mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.translationTableInclude));
        
    case('translation table file name')
        % Filename for a property translation table text file
        if mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.translationTableInclude
            out = mb.physPropEstimates.translationTableFile;
        else
            out = '';
        end
        
    case('surface sample file name (codes & measurements only)')
        %   Files
        %       estimateDataTypes.files.samplefile - source surface sample data file name
        %           NOTE: this is a different file from the surface samples that populate the 3D model (it lacks coordinates).
%         out = struct('files',[]);
%         out.files = struct('samplefile',mb.physPropEstimates.surfaceSampleFile);
        % NW 17Aug:
        if mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.surfaceSamplesInclude
            out = mb.physPropEstimates.surfaceSampleFile;
        else
            out = '';
        end
        
    case('drilling geology and property file names for property estimates') % NW: name changed to reflect use for property estimates
        %   Files
        %       estimateDataTypes.files.drilling.geologyfile - source drilling geology data file name
        %       estimateDataTypes.files.drilling.propertyfile - source drilling property data file name
%         out = struct('files',[]);
%         out.files = struct('drilling',[]);
%         out.files.drilling = struct(...
        % NW 18Aug:
        if mb.physPropEstimates.autoInclude && mb.physPropEstimates.autoCalculate && mb.physPropEstimates.drillingSamplesInclude
            out = struct(...
                'geologyfile',mb.physPropEstimates.drillingLogsGeologyFile,...
                'propertyfile',mb.physPropEstimates.drillingLogsPropertyFile);
        else
            out = struct(...
                'geologyfile','',...
                'propertyfile','');
        end
        
    case('drilling sampling interval: property estimates');
        % User defined distance between point samples along a drill hole.
        % The drill hole observation intervals will be interrogated at this interval
        % down each hole
        out = mb.physPropEstimates.drillingSampleLength;
        
    case('drilling sampling interval: data logs'); % NW 18 Aug: NEW - this is a distinct interval used for the drilling data.
                                                   % Should default to 0.2 or the value set for mb.physPropEstimates.drillingSampleLength
        % User defined distance between point samples along a drill hole.
        % The drill hole observation intervals will be interrogated at this interval
        % down each hole
        out = mb.dataTypes.drillingTraces.samplingInterval;
        
    case('domain file names')
        %   Domains files
        %       domains.files.modelFile - file name of UBC-GIF model file with domain IDs
        %       domains.files.defFile - file name of text file linking domain IDs to domain parameters & properties
        %       domains.files.orientFile - file name of text file indicating the orientations associated with each domain ID
%         out = struct('files',[]);
%         out.files = struct(...
        % NW 18Aug:
        if mb.dataTypes.domainModel.include
            out = struct(...
                'modelFile',mb.dataTypes.domainModel.modelFile,...
                'defFile',mb.dataTypes.domainModel.definitionsFile,...
                'orientFile',mb.dataTypes.domainModel.orientationsFile);
        else
            out = struct(...
                'modelFile','',...
                'defFile','',...
                'orientFile','');
        end
        
    case('flag to create an automatic cover domain')
        %           doPaint.cover - Only set if using a domain model; identifies that an automatic cover sequence will be created
        % Boolean flag
        out = (mb.dataTypes.domainModel.autoCover && mb.dataTypes.domainModel.coverDepth > 0.0);
        
    case('define cover unit properties')
        %   Domain parameters
        %       domains.coverUnit.depth - thickness (m) of cover unit below topographic surface
        %       domains.coverUnit.lengthX - Length scale in the east-west direction for the cover unit
        %       domains.coverUnit.lengthY - Length scale in the north-south direction for the cover unit
        %       domains.coverUnit.lengthZ - Length scale in the vertical direction for the cover unit
        %   Domain properties
        %       domains.coverUnit.ref - default reference property for cover unit
        %       domains.coverUnit.ws - default smallness weight for cover unit
        %       domains.coverUnit.lb - default lower bound for the cover unit
        %       domains.coverUnit.ub - default upper bound for the cover
        %       unit
%         out = struct('coverUnit',[]);
%         out.coverUnit = struct(...
        % NW 18Aug:
        if mb.dataTypes.domainModel.coverUsePhysPropDefaults
            t = mb.physPropParameters.getInfo;
            ref = t.ref;
            ws = t.ws;
            lower = t.lower;
            upper = t.upper;
        else
            ref = mb.dataTypes.domainModel.coverRef;
            ws = mb.dataTypes.domainModel.coverWs;
            lower = mb.dataTypes.domainModel.coverLower;
            upper = mb.dataTypes.domainModel.coverUpper;
        end
        % NOTE: edit 14 December 2010 by Nick Williams: implementing length
        % scale notation instead of aspect ratios has been implemted in
        % non-GIFTools version, but has not been migrated through the GUI
        out = struct(...
            'depth',mb.dataTypes.domainModel.coverDepth,...
            'lengthX',mb.dataTypes.domainModel.coverLengthScaleEasting,...
            'lengthY',mb.dataTypes.domainModel.coverLengthScaleNorthing,...
            'lengthZ',mb.dataTypes.domainModel.coverLengthScaleVertical,...
            'ref',ref,...
            'ws',ws,...
            'lb',lower,...
            'ub',upper);
        
    case('flag to include drilling geology logs in cover domain')
        %           doPaint.geologyLogsInCoverDomain - flag to process drilling geology logs in cover sequence
        % flag to indicate whether drilling geology logs should be included in the cover unit
        out = mb.dataTypes.domainModel.coverTrustDrillingGeologyLogs;
        
    case('define buffer orientations in cover unit')
        %   Domain cover unit orientations (for defining ellipsoid buffers)
        %       domains.coverOrient.strike - dominant strike 
        %       domains.coverOrient.dip - dominant dip
        %       domains.coverOrient.pitch - dominant pitch
        %       domains.coverOrient.bAxisProportion - length of intermediate axis as proportion of major (a) axis
        %       domains.coverOrient.cAxisProportion - length of minor axis as proportion of major (a) axis
%         out = struct('coverOrient',[]);
%         out.coverOrient = struct(...
        % NW 18Aug:
        out = struct(...
            'strike',mb.dataTypes.domainModel.coverStrike,...
            'dip',mb.dataTypes.domainModel.coverDip,...
            'pitch',mb.dataTypes.domainModel.coverPitch,...
            'bAxisProportion',mb.dataTypes.domainModel.coverAxisRatioIntermediate,...
            'cAxisProportion',mb.dataTypes.domainModel.coverAxisRatioMinor);
        
    case('geology model filenames')
        %   Geology model files
        %       geologyModel.files.modelFile - file name of UBC-GIF model file with geology IDs
        %       geologyModel.files.defFile - file name of text file linking geology IDs to geology parameters & properties
%         out = struct('files',[]);
%         out.files = struct(...
        % NW 18Aug:
        if mb.dataTypes.geologyModel.include
            out = struct(...
                'modelFile',mb.dataTypes.geologyModel.modelFile,...
                'defFile',mb.dataTypes.geologyModel.definitionsFile);
        else
            out = struct(...
                'modelFile','',...
                'defFile','');
        end
        
    case('seismic interp file names')
        %   Seismic interp files
        %       seismic.files.gocadFile - file name of Gocad object (points, curves, or surfaces containing horizont pick points
        %       seismic.files.defFile - file name of text file linking pick point unitIDs to physical properties
%         out = struct('files',[]);
%         out.files = struct(...
        % NW 18Aug:
        if mb.dataTypes.seismicInterp.include
            out = struct(...
                'gocadFile',mb.dataTypes.seismicInterp.gocadFile,...
                'defFile',mb.dataTypes.seismicInterp.definitionsFile);
        else
            out = struct(...
                'gocadFile','',...
                'defFile','');
        end
        
    case('seismic interp autofill options')
        %   Seismic interp options
        %       seismic.autofill.doTop - flag to automatically fill a unit above the first top horizon
        %       seismic.autofill.topID - ID of unit to autofill at the top
        %       seismic.autofill.doBottom - flag to automatically fill a unit above the last bottom horizon
        %       seismic.autofill.bottomID - ID of unit to autofill at the bottom
%         out = struct('autofill',[]);
%         out.autofill = struct(...
        % NW 18Aug:
        out = struct(...
            'doTop',mb.dataTypes.seismicInterp.autoFill,...
            'topID',mb.dataTypes.seismicInterp.lithologyIDTop,...
            'doBottom',mb.dataTypes.seismicInterp.autoFill,...
            'bottomID',mb.dataTypes.seismicInterp.lithologyIDBottom);
        
    case('seismic interp property indices')
        %   Seismic interp property indices
        %       seismic.index.lith - index of the property in the Gocad file to be used as a lithology ID
        %       seismic.index.topBottomFlag - index of the property in the Gocad file to be used as a top or bottom flag
%         out = struct('index',[]);
%         out.index = struct(...
        % NW 18Aug:
        out = struct(...
            'lith',mb.dataTypes.seismicInterp.propertyIndexLithology,...
            'topBottomFlag',mb.dataTypes.seismicInterp.propertyIndexBaseOfUnit);
        
    % NW 18Aug: map options have been duplicated.
    % =============================================================
    case('pre-existing map data file name: outcrop')
        % Null if no prior map data available
        if mb.dataTypes.outcropMap.include && mb.dataTypes.outcropMap.loadMatFile
            out = mb.dataTypes.outcropMap.matFile;
        else
            out = '';
        end
        
    case('pre-existing map data file name: basement')
        % Null if no prior map data available
        if mb.dataTypes.basementMap.include && mb.dataTypes.basementMap.loadMatFile
            out = mb.dataTypes.basementMap.matFile;
        else
            out = '';
        end
        
    case('main map options: outcrop')
        % Extract the main options for creating the map
        %       mapData.depthBelowTopo - depth (in m) of the map below the supplied topo surface
        %       mapData.numShapefiles - number of ArcView shapefiles to be loaded to comprise the map
        %       mapData.utmZoneID - UTM zone ID for the map projecttions. Currently all maps have to have the same Zone ID, but this should be fixed to allow different Zone IDs for each map. Must take the format '51 J'
%         out = struct('mapData',[]);
%         out.mapData = struct(...
        % NW 18Aug:
        out = struct(...
            'depthBelowTopo',mb.dataTypes.outcropMap.mapDepth,...
            'numShapefiles',length(mb.dataTypes.outcropMap.shapeFiles),...
            'utmZoneID',mb.dataTypes.outcropMap.utmZoneID,...
			'doWhitespace',mb.dataTypes.outcropMap.assignToWhitespace);
        
    case('main map options: basement')
        % Extract the main options for creating the map
        %       mapData.depthBelowTopo - depth (in m) of the map below the supplied topo surface
        %       mapData.numShapefiles - number of ArcView shapefiles to be loaded to comprise the map
        %       mapData.utmZoneID - UTM zone ID for the map projecttions. Currently all maps have to have the same Zone ID, but this should be fixed to allow different Zone IDs for each map. Must take the format '51 J'
        out = struct(...
            'depthBelowTopo',mb.dataTypes.basementMap.mapDepth,...
            'numShapefiles',length(mb.dataTypes.basementMap.shapeFiles),...
            'utmZoneID',mb.dataTypes.basementMap.utmZoneID,...
			'doWhitespace',mb.dataTypes.basementMap.assignToWhitespace);
         
    case('number of map sample points per cell: outcrop')
        %       mapData.nSamplePoints - number of sample points to use in each cell to interpolate the map data
        % Currently this must be either 1, 5, or 9 as these are the only sampling schemes available
        out = mb.dataTypes.outcropMap.samplesPerCell;
        
    case('number of map sample points per cell: basement')
        %       mapData.nSamplePoints - number of sample points to use in each cell to interpolate the map data
        % Currently this must be either 1, 5, or 9 as these are the only sampling schemes available
        out = mb.dataTypes.basementMap.samplesPerCell;
        
    case('properties assigned to map whitespace: outcrop')
        %   Map properties
        %       mapData.whitespaceProps.ref - reference property to assign wherever whitespace (no geology) is encountered in the map
        %       mapData.whitespaceProps.lb - lower bound to assign wherever whitespace (no geology) is encountered in the map
        %       mapData.whitespaceProps.ub - upper bound to assign wherever whitespace (no geology) is encountered in the map
%         out = struct('mapData',[]);
%         out.mapData = struct(...
        % NW 18Aug:
        if mb.dataTypes.outcropMap.whitespaceUsePhysPropDefaults
            t = mb.physPropParameters.getInfo;
            out = struct(...
                'ref',t.ref,...
                'lb',t.lower,...
                'ub',t.upper);
        else
            out = struct(...
                'ref',mb.dataTypes.outcropMap.whitespaceRef,...
                'lb',mb.dataTypes.outcropMap.whitespaceLower,...
                'ub',mb.dataTypes.outcropMap.whitespaceUpper);
        end
        
    case('properties assigned to map whitespace: basement')
        %   Map properties
        %       mapData.whitespaceProps.ref - reference property to assign wherever whitespace (no geology) is encountered in the map
        %       mapData.whitespaceProps.lb - lower bound to assign wherever whitespace (no geology) is encountered in the map
        %       mapData.whitespaceProps.ub - upper bound to assign wherever whitespace (no geology) is encountered in the map
%         out = struct('mapData',[]);
%         out.mapData = struct(...
        % NW 18Aug:
        if mb.dataTypes.basementMap.whitespaceUsePhysPropDefaults
            t = mb.physPropParameters.getInfo;
            out = struct(...
                'ref',t.ref,...
                'lb',t.lower,...
                'ub',t.upper);
        else
            out = struct(...
                'ref',mb.dataTypes.basementMap.whitespaceRef,...
                'lb',mb.dataTypes.basementMap.whitespaceLower,...
                'ub',mb.dataTypes.basementMap.whitespaceUpper);
        end
        
    case('map shapefiles: outcrop')
        % Replaces case('current shapefile map filename').
        % Output is a cell array of full file names (path plus name).
        if mb.dataTypes.outcropMap.include && ~mb.dataTypes.outcropMap.loadMatFile
            out = mb.dataTypes.outcropMap.shapeFiles;
        else
            out = {};
        end
        
    case('map shapefiles: basement')
        % Replaces case('current shapefile map filename').
        % Output is a cell array of full file names (path plus name).
        if mb.dataTypes.basementMap.include && ~mb.dataTypes.basementMap.loadMatFile
            out = mb.dataTypes.basementMap.shapeFiles;
        else
            out = {};
        end
        
    case('shapefile geology attribute names: outcrop')
        % Replaces case('current shapefile geology attribute name').
        % Output is a cell array of geology attribute names (one for each shapefile).
        if mb.dataTypes.outcropMap.include && ~mb.dataTypes.outcropMap.loadMatFile
            out = mb.dataTypes.outcropMap.geologyAttributeNames;
        else
            out = {};
        end

    case('shapefile geology attribute names: basement')
        % Replaces case('current shapefile geology attribute name').
        % Output is a cell array of geology attribute names (one for each shapefile).
        if mb.dataTypes.basementMap.include && ~mb.dataTypes.basementMap.loadMatFile
            out = mb.dataTypes.basementMap.geologyAttributeNames;
        else
            out = {};
        end
    % =================================================================
        
    case('matlab file of drill hole traces')
        % File name for a file of pre-existing drill hole traces (no geology or properties though)
        % Leave empty if not available or needed
        if mb.dataTypes.drillingTraces.include && mb.dataTypes.drillingTraces.loadMatFile
            out = mb.dataTypes.drillingTraces.matFile;
        else
            out = '';
        end
      
    case('drill hole collar data file name')
        % TODO: perhaps it is best not to simpify but rather keep as much
        % error checking in the logic of pete2nick?
        
        % NW 18Aug: simplified. This case is only called if the result of 'matlab file of drill hole traces' evaluated to empty
%         if mb.dataTypes.drillingProperties.include && ~mb.dataTypes.drillingProperties.loadMatFile
%             out = mb.dataTypes.drillingProperties.collarFile;
%         else
%             out = '';
%         end
        out = mb.dataTypes.drillingTraces.collarFile;
      
    case('drill hole survey data file name')
        % TODO: perhaps it is best not to simpify but rather keep as much
        % error checking in the logic of pete2nick?
        
        % NW 18Aug: simplified. This case is only called if the result of 'matlab file of drill hole traces' evaluated to empty
%         if mb.dataTypes.drillingProperties.include && ~mb.dataTypes.drillingProperties.loadMatFile
%             out = mb.dataTypes.drillingProperties.surveyFile;
%         else
%             out = '';
%         end
        out = mb.dataTypes.drillingTraces.surveyFile;
        
    % NW 18Aug: Updates to split drilling data case calls  into two separate GUIs ----------------------------

    case('flag to load new drilling property logs');
        % Drilling data (geology and properties) may have been loaded when property estimates were made
        % These will be used unless the user wants to use different data here
        if mb.dataTypes.drillingProperties.include
            if mb.dataTypes.drillingProperties.usePropertyEstimatesFile
                if isempty(mb.physPropEstimates.drillingLogsPropertyFile)
                    out = true;
                else
                    out = false;
                end
            else
                out = true;
            end
        else
            out = false;
        end

    case('drill hole property measurement data file name');
        if mb.dataTypes.drillingProperties.include
            if mb.dataTypes.drillingProperties.usePropertyEstimatesFile
                out = mb.physPropEstimates.drillingLogsPropertyFile;
            else
                out = mb.dataTypes.drillingProperties.propertyFile;
            end
        else
            out = '';
        end

    case('flag to load new drilling geology logs');
        % Drilling data (geology and properties) may have been loaded when property estimates were made
        % These will be used unless the user wants to use different data here
        if mb.dataTypes.drillingGeology.include
            if mb.dataTypes.drillingGeology.usePropertyEstimatesFile
                if isempty(mb.physPropEstimates.drillingLogsGeologyFile)
                    out = true;
                else
                    out = false;
                end
            else
                out = true;
            end
        else
            out = false;
        end
        
    case('drill hole geology log data file name');
        if mb.dataTypes.drillingGeology.include
            if mb.dataTypes.drillingGeology.usePropertyEstimatesFile
                out = mb.physPropEstimates.drillingLogsGeologyFile;
            else
                out = mb.dataTypes.drillingGeology.geologyFile;
            end
        else
            out = '';
        end

    % NW 18Aug: The following are superceeded
%     case('flag to load drilling data')
%         % Drilling data (geology and properties) may have been loaded when property estimates were made
%         % These will be used unless the user wants to use different data here
%         out = ~mb.dataTypes.drillingProperties.usePropertyEstimatesFile;
%         
%     case('drill hole property measurement data file name')
%         if mb.dataTypes.drillingProperties.usePropertyEstimatesFile
%             out = mb.physPropEstimates.drillingLogsPropertyFile;
%         else
%             out = mb.dataTypes.drillingProperties.propertyFile;
%         end
%         
%     case('drill hole geology log data file name')
%         out = mb.physPropEstimates.drillingLogsGeologyFile;
    
    % NW 18Aug: The following case should not be called. We'll handling the displaying algortihms elsewhere.
%     case('flag to display drill traces')
%         % Could use updated plotting routines to integrate drill hole visualisation with other data
%         out = mb.dataTypes.drillingProperties.displayTraces;
    % --------------------------------------------
        
    case('Matlab drill hole trace output file name')
        % File name to a pre-existing MATLAB data file.
        if ~isempty(mb.dataTypes.drillingTraces.loadMatFile)
            out = mb.dataTypes.drillingTraces.tracesFile;
        else
            out = '';
        end
        
    case('method index for combining point observations')
        % Choices are:
        % 1) Treat each point observation equally
        % 2) Emphasise the observation type(s) that best samples each cell (using one of the 3 methods below)
        % 3) Prefer property measurements (expect small property variability within cells)
        % 4) Treat each data type equally (equally reliable)
        % 5) Prefer geology observations (expect small geological variability within cells)
        out = mb.additionalOptions.PointSampling.referenceIndex;
        
    case('cell sampling requirements')
        %       Sampling parameters
        %           doProperty.sampling.blockSize - 1x3 vector of sizes (in m) of the edges of cube which is represented by a single property measurement or geology observation, nominally 10 m
        %           doProperty.sampling.blockThresh - percentage of cubes within a mesh cell that must contain samples to adequately sample the cell
%         out = struct('sampling',[]);
%         out.sampling = struct(...
        % NW 18Aug:
        out = struct(...
            'blockSize',mb.additionalOptions.PointSampling.blockSize,...
            'blockThresh',mb.additionalOptions.PointSampling.samplingThreshold);
        
    case('bounds confidence interval index for point measurements')
        % Index identifying which confidence level to use: confidence level 68% (1 sigma), 95% (2 sigma), or 99% (3 sigma)
        out = mb.additionalOptions.pointSampling.confidenceIndex;
        
    case('smallness weights for each data type')
        %   Smallness weights
        %       wsValues - 6 element vector of assigned smallness weights to each data type. List in this order:
        %           Surface measurements
        %           Drilling measurements
        %           Drilling geology logs
        %           Outcrop geology map
        %           Basement geology map
        %           Seismic interpretations
        out = [ ...
            mb.dataTypes.surfaceProperties.ws ; ...
            mb.dataTypes.drillingProperties.ws ; ...
            mb.dataTypes.drillingGeology.ws ; ...
            mb.dataTypes.outcropMap.ws ; ...
            mb.dataTypes.basementMap.ws ; ...
            mb.dataTypes.seismicInterp.ws ];
    
    % NW 18Aug: edits to accompany new GUI design ==============================================
    case('weight scaling type')        
        % Returns an index 1-4 from the list:
        %     1. None
        %     2. Smallness weight only
        %     3. Smoothness weights only
        %     4. Smallness and smoothness weights
        if ((mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex == 2 || mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex == 4) && ~controller.mb.constraintTypes.useRef)
            out = 1;
        elseif ((mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex == 3 || mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex == 4) && ~controller.mb.constraintTypes.useWxyz)
            out = 1;
        else
            out = mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex;
        end
        
    % NW 18Aug: Superceeded 
%     case('flag indicating whether depth/distance weighting should be turned off') % replaced by a new case('weight scaling type')
%         %   doProperty: Structure of boolean flags and metadata for the models to be created, and properties to be used
%         %       Option flags
%         %           doProperty.scaling.antiDepthWeighting - turn off depth/distance weighting in cells containing geological constraints?
%         out = struct('scaling',[]);
%         out.scaling = struct('antiDepthWeighting',...
%             ( mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex ~= 1 ) ); % first option is 'none'
        
    case('distance & depth weight scaling options') 
        %   Depth/Distance weight scaling options
        %       depthWeight.options.method - index indicating which method to apply: 1) Distance weighting; 2) Depth weighting; 3) Hybrid (BEST: distance for smallness, depth for smoothness)
        %       depthWeight.options.inBuffers - flag indicating whether scaling should be applied in buffers (0 = no; 1 = yes)
        %       depthWeight.options.loadOrCalculate - flag indicating whether to 'load' (0) or 'calculate' (1) depth/distance weights
%         out = struct('options',[]);
%         out.options = struct(...
        % NW 18Aug:
        if mb.additionalOptions.buffering.useBuffers
            inBuffers = mb.additionalOptions.constraintsAtDepth.applyScalingBuffersIndex;
        else
            inBuffers = 3; % No scaling in buffers
        end
        out = struct(...
            'method',mb.additionalOptions.constraintsAtDepth.deriveScalingValuesIndex,...
            'inBuffers', inBuffers,... % third option is 'no scaling in buffers ...'
            'loadOrCalculate', ( mb.additionalOptions.constraintsAtDepth.determineScalingValuesIndex == 2 ) ); % second option is 'Calculate weights directly'
    % =====================================================
        
    case('pre-existing depth or distance weight file names')
        %   Depth/distance pre-existing files
        %       depthWeight.files.depthWeightsFile - file name for UBC-GIF model of pre-existing depth weights for each cell
        %       depthWeight.files.distWeightsFile - file name for UBC-GIF model of pre-existing distance weights for each cell
%         out = struct('files',[]);
%         out.files = struct(...
        % NW 18Aug:
        depthWeightsFile = '';
        distWeightsFile = '';
        % This is same logic that appears in the updateGUI callback
        % function in the constraintsAtDepthGUI.
        if mb.additionalOptions.constraintsAtDepth.applyScalingWeightsIndex > 1 % first list item = 'None'
            if ismember(mb.additionalOptions.constraintsAtDepth.deriveScalingValuesIndex,[2,3]) && ...
                    mb.additionalOptions.constraintsAtDepth.determineScalingValuesIndex == 1
                depthWeightsFile = mb.additionalOptions.constraintsAtDepth.depthWeightsFile;
            end
            if ismember(mb.additionalOptions.constraintsAtDepth.deriveScalingValuesIndex,[1,3]) && ...
                    mb.additionalOptions.constraintsAtDepth.determineScalingValuesIndex == 1
                distWeightsFile = mb.additionalOptions.constraintsAtDepth.distanceWeightsFile;
            end
        end
        out = struct(...
            'depthWeightsFile',depthWeightsFile,...
            'distWeightsFile',distWeightsFile);
        
    case('distance weight parameters')
        %   Distance weights & paramaters
        %       depthWeight.distance.dataFile - file name for the UBC-GIF data file from which weights will be derived
        %       depthWeight.distance.r0 - r0 distance weighting parameter from the distance weighting function. Usually 1/4 the cell size
        %       depthWeight.distance.beta - beta value (the depth weighting exponent) for the weighting function. Usuall 2 for grav, 3 for mag
%         out = struct('distance',[]);
%         out.distance = struct(...
        % NW 18Aug:
        out = struct(...
            'dataFile',mb.additionalOptions.constraintsAtDepth.distanceDataFile,...
            'r0',mb.additionalOptions.constraintsAtDepth.distanceR0,...
            'beta',mb.additionalOptions.constraintsAtDepth.distancePower);
        
    case('depth weight parameters')
        %   Depth weights & paramaters
        %       depthWeight.depth.z0 - z0 depth weighting parameter from the depth weighting function.    
        %       depthWeight.depth.beta - beta value (the depth weighting exponent) for the weighting function. Usuall 2 for grav, 3 for mag
%         out = struct('depth',[]);
%         out.depth = struct(...
        % NW 18Aug:
        out = struct(...
            'z0',mb.additionalOptions.constraintsAtDepth.depthZ0,...
            'beta',mb.additionalOptions.constraintsAtDepth.depthPower);
        
    case('smoothness weight options')
        %   Smoothness weight options
        %       smoothness.magnitude - Exponent M for calculating smoothness weights based on property gradients in the reference model. The smoothness weights will range from 10^{-M} to 10^{+M}
        %       smoothness.includePrior - Flag to include the loaded prior model of properties in the gradient calculation
        %       smoothness.onBuffers - Flag to calculate property gradient-based smoothness weights in buffer zones
        %       smoothness.weightAtEdges - Smoothness weight to be applied at edge of observations
        %       smoothness.weightAtBufferEdges - Smoothness weight to be applied at edge of buffers
        %       smoothness.geolContactW - Smoothness weight to assign across geological contacts
        %       smoothness.coverContactW - Smoothness weight to assign across the contact to the (optional) cover unit
        if mb.physPropParameters.usePriorRef
            usePrior = mb.additionalOptions.smoothnessWeighting.includeReference;
        else
            usePrior = false; % Don't inlcude prior model in smoothness calculation
        end
        if mb.additionalOptions.buffering.useBuffers
            inBuffers = mb.additionalOptions.smoothnessWeighting.calculateWeightsInBufferZones;
            bufferWeight = mb.additionalOptions.smoothnessWeighting.weightOuterEdgeBuffer;
        else
            inBuffers = false; % No scaling in buffers
            bufferWeight = 1.0;
        end
        if mb.dataTypes.geologyModel.include
            geologyContact = mb.additionalOptions.smoothnessWeighting.maxWeightContacts;
        else
            geologyContact = 1e6;
        end
        if (mb.dataTypes.domainModel.include && mb.dataTypes.domainModel.autoCover)
            coverContact = mb.additionalOptions.smoothnessWeighting.maxWeightCover;
        else
            coverContact = 1e6;
        end
		out = struct(...
            'magnitude',mb.additionalOptions.smoothnessWeighting.weightMagnitude,...
            'includePrior',usePrior,...
            'onBuffers',inBuffers,...
            'weightAtEdges',mb.additionalOptions.smoothnessWeighting.weightOuterEdgeData,...
            'weightAtBufferEdges',bufferWeight,...
            'geolContactW',geologyContact,...
            'coverContactW',coverContact);
        
    case('buffer calculation method')
        %   Buffer method options
        %       bufferMethod.ref - Index specifying which method to use to calculate reference property buffers (1-4)
        %       bufferMethod.bounds - Index specifying which method to use to calculate bounds property buffers (1-3)
        out = struct(...
            'ref',mb.additionalOptions.buffering.referenceIndex,...
            'bounds',mb.additionalOptions.buffering.boundsIndex);
        
    case('buffer distances for each data type')
        %   Buffer distances
        %       bufferDistances - 6 element vector of distances, one distance for each data type. Default = 0 m.
        out = [ ...
            mb.dataTypes.surfaceProperties.rbuf ; ...
            mb.dataTypes.drillingProperties.rbuf ; ...
            mb.dataTypes.drillingGeology.rbuf ; ...
            mb.dataTypes.outcropMap.rbuf ; ...
            mb.dataTypes.basementMap.rbuf ; ...
            mb.dataTypes.seismicInterp.rbuf ];
        
    case('define default buffer ellipsoid')
        %   Default ellipsoid
        %       This is just a temporary structure, used only here, to extract a user-defined default ellipsoid orientation if required
        %       (as indicated by the system-generated flag needDefaultEllipsoid). It is used to update the formal ellipsoid
        %       structure described and defined in the defineDomainModel.
        %       ellipsoidDefault.strike - strike
        %       ellipsoidDefault.dip - dip
        %       ellipsoidDefault.pitch - pitch
        %       ellipsoidDefault.bLengthInterAxis - length of the intermediate b axis as a proportion of the a axis
        %       ellipsoidDefault.cLengthMinorAxis - length of the minor c axis as a proportion of the a axis
        out = struct(...
            'strike',mb.additionalOptions.buffering.dominantStrike,...
            'dip',mb.additionalOptions.buffering.dominantDip,...
            'pitch',mb.additionalOptions.buffering.dominantPitch,...
            'bLengthInterAxis',mb.additionalOptions.buffering.axisRatioIntermediate,...
            'cLengthMinorAxis',mb.additionalOptions.buffering.axisRatioMinor);
            
    otherwise
        error('Unknown input string ''%s'' in function pete2nick.',in);
end % switch
