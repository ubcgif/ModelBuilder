function [ok, MB_state, topo, cropSamples] = readSurfaceSamples2(MB_state, doProperty, mesh, topo)
% READSURFACESAMPLES Read surface sample data.
%
% Reads tab or csv-delimited surface sample property
% data. 5 columns are expected:
% sampleno (ignored), easting, northing, elevation, property (either density
% or susceptibility). File header is ignored. 
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Test whether options file exists
% if(exist(fullfile(pwd,'bmSamplesOptions.mat'), 'file') == 2),
%     loadOptions = 1;
% else
%     loadOptions = 0;
% end

% =========================================================================
% GET SURFACE SAMPLE OPTIONS
% -------------------------
% Get basic options for surface samples
% VARIABLES:
%   Flags
%       surfSamps.doForceToTopo - drape surface samples on topography. This ensures that samples are not cut-off in "air cells"
%   File names
%       surfSamps.filename - file name of a surface sample data file
[ok, MB_state, surfSamps] = userInput_processSurfaceSamplesDialog(MB_state);
if ~ok,
    return;
end
%     [surfSamps.filename, surfSamps.doForceToTopo] = userInput_getSurfSampleOptions(loadOptions);
%     loadOptions = 1;

cropSamples.coords = [];
cropSamples.property = [];
writeLog('\n');

% =========================================================================
% READ SAMPLES
% -------------------------
fid = fopen(surfSamps.filename,'rt');
% Ignore samplenumber columns
C = textscan(fid, '%*s%f%f%f%f','multipleDelimsAsOne',1,'headerlines',1);
fclose(fid);

readCounts = cellfun(@numel,C(:));
if isempty(readCounts) || ~all(readCounts == readCounts(1))
    button = questdlg('A problem occurred when reading the surface samples file. It might be empty or have the wrong file format.', 'File error', 'Skip', 'Quit', 'Skip');
    if strcmp(button, 'Quit')
        ok = false;
        return;
    else
        MB_state.main.dataTypes.surfSamp = false;
        MB_state.data.surfSamps.filename = [];
        writeLog('WARNING: Error in surface sample input file. Surface samples will be skipped.\n');
        save([MB_state.currDirectory 'bmBuildModel.mat'], 'MB_state');
        return;
    end
end

% Gather x, y, z, coords
samples.coords = [C{1}, C{2}, C{3}];
% Convert properties if required
samples.property = C{4} .* doProperty.definition.conversionFactor;
% Print stats
nSamples = length(samples.property);
writeLog('%d surface samples read from: %s\n', nSamples, surfSamps.filename);

% Check for and delete bad data values
lExtremeSamples = samples.property < doProperty.definition.minCutoff | samples.property > doProperty.definition.maxCutoff;
nBadSamples = nnz(lExtremeSamples);
samples.coords(lExtremeSamples,:) = [];
samples.property(lExtremeSamples) = [];

if nBadSamples > 0
    writeLog('%d samples had values < %.3g or > %.3g and will be removed.', nBadSamples, doProperty.definition.minCutoff, doProperty.definition.maxCutoff);
end

% Extract only those samples within the mesh - this is a basic crop, not the real thing.
lCropSamples = samples.coords(:,1) >= mesh.edgesX(1) & samples.coords(:,1) <= mesh.edgesX(end) & ...
    samples.coords(:,2) >= mesh.edgesY(1) & samples.coords(:,2) <= mesh.edgesY(end) & ...
    samples.coords(:,3) >= mesh.edgesZ(end) & samples.coords(:,3) <= mesh.edgesZ(1);
cropSamples.coords = samples.coords(lCropSamples,:);
cropSamples.property = samples.property(lCropSamples);
nOldSamples = length(samples.property);
nSamples = length(cropSamples.property);

if nSamples > 0
    writeLog('%d/%d surface samples lie inside the mesh and were kept.\n', nOldSamples, nSamples);
else
    writeLog('No surface samples are inside the mesh. Will not paint samples.\n');
    return
end

% =========================================================================
% OPEN TOPO MODEL, IF NECASSARY
% -------------------------
if surfSamps.doForceToTopo
    writeLog('Forcing samples onto topography surface.\n');
    % =========================================================================
    % READ TOPO MODEL
    % -------------------------
    if isfield(topo,'model') && numel(topo.model) >= surfSamps.topo.index
        str = 'already ';
    else
        [ok, topo.model(surfSamps.topo.index)] = readUbcTopoModelFile(surfSamps.topo.filename, mesh, mesh.numX * mesh.numY * mesh.numZ, surfSamps.topo.NDV);
        if ~ok
            return;
        end
        str = '';
    end
    currentTopo = topo.model(surfSamps.topo.index);
    writeLog('  Topography %sloaded from: %s\n', str, currentTopo.filename);
    
    % Ensure all sample points are assigned an elevation that puts them in the first below ground cell (ie, the ground surface).
    for i = 1:nSamples,
        % Find current cell column
        lX = cropSamples.coords(i,1) >= mesh.edgesX(1:(end-1)) & cropSamples.coords(i,1) <= mesh.edgesX(2:end);
        lY = cropSamples.coords(i,2) >= mesh.edgesY(1:(end-1)) & cropSamples.coords(i,2) <= mesh.edgesY(2:end);
        % Find the first below ground cell
        topInd = find(currentTopo.isGround3D(:,lX,lY), 1, 'first');
        if isempty(topInd)
            topInd = 1;
        end
        % Assign top subsurface cell centre position to the sample
        % elevation to ensure that it is assigned to that cell rather than
        % the cell above (which will be removed from the inversion by the 
        % by the topo surface)
        cropSamples.coords(i,3) = mesh.centersZ(topInd);
    end
end


% =========================================================================
% GET SURFACE SAMPLE OPTIONS
% -------------------------
% function [surfSamp] = userInput_getSurfSampleOptions(loadOptions)
% 
%     global optionsLogFid
%     
%     % Set input dialog options
%     options.Resize='on';
%     options.WindowStyle='normal';
%     options.Interpreter='tex';
% 
%     % =========================================================================
%     % SET OPTION DEFAULTS
%     % -------------------------
%     % Set defaults
%     samplesOptions = {'samples.txt';'Y'};
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmSamplesOptions.mat')), 'samplesOptions'))),
%         % Load samplesOptions if they exist - if not, the default values are applied.
%         load(fullfile(pwd,'bmSamplesOptions.mat'), 'samplesOptions')
%     end
% 
%     % =========================================================================
%     % GET SAMPLES OPTIONS
%     % -------------------------
%     disp('Get surface sample options...');
%     inputdlg_title = '5.0.0: Surface sample options';
%     inputdlg_prompts = {'{\bfPath to samples file}. This text file contains X-Y-Z coordinates and property measurements:';...
%         '{\bfFix sample locations on topography surface} (Y/N)? Use this option when all sample lie on the surface; their vertical position will be adjusted to ensure that they lie in the first cell below the topography surface. Otherwise they may be unexpectedly cut off by the topography discretisation.'};
%     values = inputdlg(inputdlg_prompts,inputdlg_title,1,samplesOptions,options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, inputdlg_prompts, values)
% 
%     samplesOptions = values;
% 
%     % Save samples options for next time
%     if (loadOptions || exist(fullfile(pwd,'bmSamplesOptions.mat'), 'file') == 2)
%         save bmSamplesOptions.mat samplesOptions -append
%     else
%         save bmSamplesOptions.mat samplesOptions
%     end
% 
%     % =========================================================================
%     % PROCESS OPTIONS
%     % -------------------------
%     surfSamps.filename = samplesOptions{1};
%     if(exist(surfSamps.filename, 'file') == 2),
%         % if surfSamps.filename exists then use it
%         [samplespathname, name, ext] = fileparts(surfSamps.filename);
%         samplesfilename = [name ext];
%     else
%         % Otherwise prompt user
%         [samplesfilename,samplespathname] = uigetfile({'*.txt';'*.csv'},'Select surface samples file');
% 
%         % Exit if bad input or user cancelled
%         if(isequal(samplesfilename,0))
%             error('  Cancelled by user.');
%         end
% 
%         fprintf(optionsLogFid, '  Surface samples file updated to: %s\n', fullfile(samplespathname, samplesfilename));
%     end
%     % Create the new surfSamps.filename name
%     surfSamps.filename = fullfile(samplespathname,samplesfilename);
% 
%     % This surfSamps.doForceToTopo option forces the surface samples to be reproduced on
%     % the first cell below the topography surface. This prevents surface
%     % samples with positions on the topo surface being stripped off in the
%     % discretised topo model.
%     entry = samplesOptions{2};
%     if (entry == 'y' || entry == 'Y')
%         surfSamps.doForceToTopo = 1;
%     else
%         surfSamps.doForceToTopo = 0;
%     end

% =========================================================================
% GET TOPO OPTIONS
% -------------------------
% function [surfSamp] = userInput_getTopoOptions(loadOptions)
%     % Set input dialog options
%     options.Resize='on';
%     options.WindowStyle='normal';
%     options.Interpreter='tex';
% 
%     % =========================================================================
%     % SET OPTION DEFAULTS
%     % -------------------------
%     % Set defaults
%     topoOptions = {'topomodel.txt';'-100'};
%     if(loadOptions && any(strcmp(who('-file', fullfile(pwd,'bmSamplesOptions.mat')), 'topoOptions'))),
%         % Load topoOptions if they exist - if not, the default values are applied.
%         load(fullfile(pwd,'bmSamplesOptions.mat'), 'topoOptions')
%     end
% 
%     inputdlg_title = '5.1.0: Topography options';
%     topoPrompts = {'{\bfPath to UBC-GIF model file of topography}. This can be any recovered inversion model, on the current mesh, that used a topography file. The inversion will have stored a no-data-value in every cell above the topography surface:';...
%         '{\bfModel file no-data-value} (indicating the above ground cells):'}; 
%     disp('Get user options...');
%     values = inputdlg(topoPrompts,inputdlg_title,1,topoOptions,options);
%     if isempty(values)
%         error('User cancelled, no input options defined')
%     end
%     % Print options to log file
%     writeDialogtoLogFile(inputdlg_title, topoPrompts, values)
%     
%     % Update those options that were set
%     topoOptions = values;
%     
%     % Process options
%     surfSamps.topo.filename = topoOptions{1};
%     surfSamps.topo.NDV = str2double(topoOptions{2});
% 
%     % Save topo options for next time
%     if loadOptions
%         save bmSamplesOptions.mat topoOptions -append
%     else
%         save bmSamplesOptions.mat topoOptions
%     end

function [ok, MB_state, surfSamps] = userInput_processSurfaceSamplesDialog(MB_state)
    [ok, MB_state] = dialogBox_surfaceSamples(MB_state);
    if ~ok,
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    surfSamps.filename = MB_state.data.surfSamps.filename;
    writeLog('Surface sample file: %s\n', surfSamps.filename);
    
    surfSamps.doForceToTopo = MB_state.data.surfSamps.doForceToTopo;
        
    surfSamps.topo.index = MB_state.data.surfSamps.topoModelIndex;
    surfSamps.topo.filename = MB_state.topo.models(MB_state.data.surfSamps.topoModelIndex).filename;
    surfSamps.topo.NDV = MB_state.topo.models(MB_state.data.surfSamps.topoModelIndex).NDV;
    if surfSamps.doForceToTopo
        writeLog('Surface samples will be draped on topography using:\n  Topography file: %s\n  Topography no-data-value: %g', surfSamps.topo.filename, surfSamps.topo.NDV);
    else
        writeLog('Surface samples will be placed in their true 3D positions');
    end
        
