function [crop] = calculateConstraintCropLimits(mesh, crop)
% CALCULATECONSTRAINTCROPLIMITS Recovers the spatial limits of constraints in the model.
%
% Calculates the limits for constraints based on either the data extent
% alone, or the data extent and a core mesh. The default limits are the
% extent of the original mesh.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global optionsLogFid

if(crop.flags.none)
    % Set the cropping extents to the primary mesh
    crop.minX = min(mesh.edgesX);
    crop.maxX = max(mesh.edgesX);
    crop.minY = min(mesh.edgesY);
    crop.maxY = max(mesh.edgesY);
    crop.minZ = min(mesh.edgesZ);
    crop.maxZ = max(mesh.edgesZ);
else
    if(exist(crop.files.dataFile, 'file') == 2),
        % if datafile exists then use it
        [datapathname, name, ext] = fileparts(crop.files.dataFile);
        datafilename = [name ext];
    else
        % Otherwise prompt user
        [datafilename,datapathname] = uigetfile({'*.*';'*.grv';'*.mag';'*.dat';'*.txt'},'Select UBC-GIF geophysical data file');

        % Exit if bad input or user cancelled
        if(isequal(datafilename,0))
            error('    Cancelled by user.');
        end

        fprintf(optionsLogFid, '    Data file updated to: %s\n', fullfile(datapathname, datafilename));
    end
    % Create the new samplefile name
    datafile = fullfile(datapathname,datafilename);
    
    % Read the data file
    [limits, meanDataElev] = readDataFile(datafile);

    if(crop.flags.withData),
        % If cropping to a mesh (such as a data mesh or a core volume) then
        % the crop limits are just the limits of that mesh
        crop.minX = limits.x(1);
        crop.maxX = limits.x(2);
        crop.minY = limits.y(1);
        crop.maxY = limits.y(2);
        crop.minZ = min(mesh.edgesZ);
        crop.maxZ = max(mesh.edgesZ);
    else
        % The idea behind the bowl region is that at shallow levels the
        % supplied data has all the information necassary, but as depth in
        % the model increases (corresponding to longer wavelengths),
        % an edge effect may creep in where not enough information is
        % available in the data for the inversion to fit tight constraints
        % at depth.
        % The bowl is defined as a linear reduction in the X-Y limits, from
        % an outer data extent to an inner core mesh, with increasing depth.

        % Inner core mesh
        coreMesh = readUbcMesh(crop.files.bowlCoreMeshFile);
        % Calculate the Yslope the rate of change of the Y coordinates with
        % depth
        Yslope = (min(coreMesh.edgesZ) - meanDataElev) ./ (min(coreMesh.edgesY) - limits.y(1));
        % Calculate the Y intercepts based on the slope and the estimated
        % data level
        YinterceptMin = meanDataElev - (Yslope .* limits.y(1));
        YinterceptMax = meanDataElev - (-Yslope .* limits.y(2));
        % Calculate the Xslope the rate of change of the X coordinates with
        % depth
        Xslope = (min(coreMesh.edgesZ) - meanDataElev) ./ (min(coreMesh.edgesX) - limits.x(1));
        % Calculate the X intercepts based on the slope and the estimated
        % data level
        XinterceptMin = meanDataElev - (Xslope .* limits.x(1));
        XinterceptMax = meanDataElev - (-Xslope .* limits.x(2));
        % The X-Y crop limits are then vectors related to the vertical
        % position of each layer in the mesh
        crop.minX = (mesh.edgesZ(2:end) - XinterceptMin) ./ Xslope;
        crop.maxX = (mesh.edgesZ(2:end) - XinterceptMax) ./ -Xslope;
        crop.minY = (mesh.edgesZ(2:end) - YinterceptMin) ./ Yslope;
        crop.maxY = (mesh.edgesZ(2:end) - YinterceptMax) ./ -Yslope;
        crop.minZ = min(coreMesh.edgesZ);
        crop.maxZ = max(coreMesh.edgesZ);
    end
end


function [limits, meanDataElev] = readDataFile(datafile)
    fid = fopen(datafile,'r');
    C = textscan(fid, '%s',1,'delimiter','\n');
    firstLineVals = sscanf(C{1}{1},'%f');
    if length(firstLineVals) == 3
        % File is magnetic data. Skip the next line and extract the
        % number of data from the third line
        C = textscan(fid, '%s',1,'delimiter','\n');
        C1 = textscan(fid, '%d',1,'delimiter','\n');
        N = C1{1}(1);
        obsType = 'magnetics';
    elseif length(firstLineVals) == 1
        % File is gravity data. Extract the
        % number of data from the first line
        N = str2double(C{1}(1));
        obsType = 'gravity';
    else
        error('MATLAB:calculateConstraintCropLimits:readDataFile', 'Unrecognised data file format.');
    end
    % Read the first 3 columns from the rest of the file and skip the rest
    D = textscan(fid, '%f%f%f%*[^\n]','delimiter',' \t,','multipleDelimsAsOne',1);
    fclose(fid);

    % Get the data positions
    xvals = D{1};
    yvals = D{2};
    zvals = D{3};
    
    if N ~= length(xvals)
        error('MATLAB:calculateConstraintCropLimits:readDataFile', 'Unrecognised data file format.');
    end
    
    fprintf('    %d %s observation locations read.\n', N, obsType);
    
    % Find the limits of the data
    limits.x = [min(xvals) max(xvals)];
    limits.y = [min(yvals) max(yvals)];
    meanDataElev = mean(zvals);
    
