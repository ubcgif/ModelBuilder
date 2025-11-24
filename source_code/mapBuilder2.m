function [ok, MB_state, topo, returnMap] = mapBuilder(MB_state, mapType, mesh, allProperties, doProperty, topo)
% MAPBUILDER Reads and interpolates ESRI shapefile data into a UBC-GIF mesh.
%
% This routine can be used for either outcrop maps or basement maps.
%
% REFERENCES ADDITIONAL PROGRAMS (SUPPLIED) BY:
%    John Evans, 2004, mex_shape: MATLAB File Exchange
%    Kelly Kearney, 2005, inpolygons: MATLAB File Exchange
%    Kelly Kearney, 2005, interpshapefile: MATLAB File Exchange
%    Rafael Palacios, 2006, utm2deg: MATLAB File Exchange
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

ok = true;

% =========================================================================
% PRELIMINARY CHECKS
% -------------------------
% hasModel = 0;
% if isempty(topoModel)
%     hasModel = 0;
% else
%     hasModel = 1;
% end

% Test for valid map type
if strcmpi(mapType,'outcrop')
    doOutcrop = 1; % Make an outcrop map
else
    doOutcrop = 0; % Make a basement map
end

numMapCells = mesh.numX * mesh.numY;
numCells = numMapCells * mesh.numZ;
meshBoxX = [min(mesh.edgesX); max(mesh.edgesX); max(mesh.edgesX); min(mesh.edgesX); min(mesh.edgesX)];
meshBoxY = [max(mesh.edgesY); max(mesh.edgesY); min(mesh.edgesY); min(mesh.edgesY); max(mesh.edgesY)];

% =========================================================================
% LOAD EXISTING MAP DATA IF DESIRED
% -------------------------
% VARIABLES
%   Map information
%       mapData.depthBelowTopo - depth (in m) of the map below the supplied topo surface
%       mapData.numShapefiles - number of ArcView shapefiles to be loaded to comprise the map
%       mapData.utmZoneID - UTM zone ID for the map projecttions. Currently all maps have to have the same Zone ID, but this should be fixed to allow different Zone IDs for each map. Must take the format '51 J'
%       mapData.nSamplePoints - number of sample points to use in each cell to interpolate the map data
%       mapData.geologyCodesByCell - [numMapCells x nSamplePoints] matrix with each row containing all geology codes found in each cell
%       mapData.allGeologyCodesUsed - list of all the unique geology codes encountered in the map
%   Map options
%       mapData.doWhitespace - boolean flag indicating whether whitespace should be considered a distinct geology unit, or nothing
%       mapData.displayMaps - boolean flag indicating whether to display maps or not
%   Map properties
%       mapData.whitespaceProps.ref - reference property to assign wherever whitespace (no geology) is encountered in the map
%       mapData.whitespaceProps.lb - lower bound to assign wherever whitespace (no geology) is encountered in the map
%       mapData.whitespaceProps.ub - upper bound to assign wherever whitespace (no geology) is encountered in the map
%   Map data
%       mapData.map.coords - [numMapCells x 3] matrix of vector of X-Y-Z coordinates for cell centres
%       mapData.map.ref - [numMapCells x 1] vector of reference properties assigned to each map cell
%       mapData.map.lb - [numMapCells x 1] vector of lower bounds assigned to each map cell
%       mapData.map.ub - [numMapCells x 1] vector of upper bounds assigned to each map cell

% Flag to skip all user inputs if existing data is loaded. Default is 0 (don't skip)
[mapData, skipInputs] = userInput_loadPriorMapData(doOutcrop, mesh);

% If map data was loaded then we don't need to do the raw option processing, and can skip
% straight to populating the data
if ~skipInputs
    % =========================================================================
    % GET MAIN MAP OPTIONS
    % -------------------------
    [ok, MB_state, mapData] = userInput_processMapsDialog(MB_state, doOutcrop, doProperty.modelTypes.bounds);
    if ~ok
        returnMap = [];
        return;
    end
    
    % =========================================================================
    % READ TOPO MODEL IF NEEDED
    % -------------------------
    if isfield(topo,'model') && numel(topo.model) >= mapData.topo.index
        str = 'already ';
    else
        [ok, topo.model(mapData.topo.index)] = readUbcTopoModelFile(mapData.topo.filename, mesh, numCells, mapData.topo.NDV);
        if ~ok
            return;
        end
        str = '';
    end
    currentTopo = topo.model(mapData.topo.index);
    writeLog('  Topography %sloaded from: %s\n', str, currentTopo.filename);
    
    % =========================================================================
    % FIND TOPOGRAPHY SURFACE & SAMPLE POINTS
    % -------------------------
%     writeLog('\nFinding the map surface...\n');
    mapSampleCoords = zeros(numMapCells * mapData.nSamplePoints,3);
    mapData.map.coords = zeros(numMapCells,3);
    curr = 1;
    currSampleCount = 1;
    for i = 1:mesh.numX,
        for j = 1:mesh.numY,
            % Find the first below ground cell
            ind = find(currentTopo.isGround3D(:,i,j), 1, 'first');
            if isempty(ind)
                ind = 1;
            end
            % Calculate depth of map below surface (for basement maps)
            mapElev = mesh.edgesZ(ind) - mapData.depthBelowTopo;
            % Find the first cell center that is below the map surface and
            % store coordinates and indices. NOTE: Coordinates are stored
            % X-Y-Z, but indices are stored in model form Z-X-Y.
            mapInd = find(mesh.centersZ <= mapElev, 1, 'first');
            mapData.map.coords(curr,:) = [mesh.centersX(i), mesh.centersY(j), mesh.centersZ(mapInd)];
            % Calculate sample point locations within each cell
            switch mapData.nSamplePoints
                case 9
                    % Take 9 samples: even grid
                    dx = mesh.widthsX(i) / 4;
                    dy = mesh.widthsY(j) / 4;
                    [xx, yy] = meshgrid(mesh.centersX(i) + (dx * [-1; 0; 1]), mesh.centersY(j) + (dy * [-1; 0; 1]));
                    mapSampleCoords(currSampleCount:(currSampleCount + 8),:) = [xx(:), yy(:), mesh.centersZ(mapInd) * ones(9,1)];
                    currSampleCount = currSampleCount + 9;
                case 5
                    % Take 5 samples: center and 4 towards the corners
                    dx = mesh.widthsX(i) / 4;
                    dy = mesh.widthsY(j) / 4;
                    mapSampleCoords(currSampleCount:(currSampleCount + 4),:) = [mesh.centersX(i), mesh.centersY(j), mesh.centersZ(mapInd);
                        mesh.centersX(i) - dx, mesh.centersY(j) - dy, mesh.centersZ(mapInd);
                        mesh.centersX(i) - dx, mesh.centersY(j) + dy, mesh.centersZ(mapInd);
                        mesh.centersX(i) + dx, mesh.centersY(j) - dy, mesh.centersZ(mapInd);
                        mesh.centersX(i) + dx, mesh.centersY(j) + dy, mesh.centersZ(mapInd)];
                    currSampleCount = currSampleCount + 5;
                otherwise
                    % Only take central sample
                    mapSampleCoords(currSampleCount,:) = mapData.map.coords(curr,:);
                    currSampleCount = currSampleCount + 1;
            end                
%             mapData.map.indices(curr,:) = [mapInd,i,j];
            curr = curr + 1;
        end
    end

    % =========================================================================
    % LOAD SHAPEFILES
    % -------------------------
    for i = 1:mapData.numShapefiles,
        writeLog('Loading %s map files %d/%d...\n', mapType, i, mapData.numShapefiles);

        % Get current shapefile name
        % VARIABLES
        %   Shapefile name
        %       shape.filename - filename (excluding path) of the current shapefile
        %       shape.pathname - pathname for the current shapefile
%             shape = userInput_getShapefileName(doOutcrop, loadOptions, i);
        [shape.pathname, f, ext] = fileparts(mapData.shapefileList(i).mapname);
        shape.filename = [f ext];
        writeLog('  %d: %s\n', i, mapData.shapefileList(i).mapname);
        
        % Assume shapefile unless otherwise determined
        isShapeFile = true;
        
        % Check if input file is a MATLAB file contain map image data
        % rather than a shapefile - WORK IN PROGRESS -22/02/2010
        if strcmp(ext, '.mat')
            % MATLAB file must contain all 7 required variables, with
            % specified names
            fileVarList = who('-file',mapData.shapefileList(i).mapname);
            if length(fileVarList) ~= 7 || ~all(ismember({'indexedMapData';'mapColors';'imageXRange';'imageYRange';'imageZRange';'mapImage';'textFileName'}, fileVarList))
                h = warndlg('The MATLAB map file does not contain all the necessary map image information:\n\n1) an indexed map image\n2) spatial calibration data\n3) a colourmap\n\nThe file will be skipped.','WARNING: Not enough map information');
                uiwait(h);
                continue;
            else
                % A valid MATLAB file is being used
                isShapeFile = false;
                currImage = load(fullfile(shape.pathname,shape.filename),'indexedMapData','mapColors','imageXRange','imageYRange','imageZRange','mapImage','textFileName');

                info.BoundingBox(:,1) = currImage.imageYRange;
                info.BoundingBox(:,2) = currImage.imageXRange;
%                 maxLon = max(abs(currImage.imageYRange));
%                 maxLat = max(abs(currImage.imageXRange));
                
                % Load text file of geology labels and colour indexes
                if exist(fullfile(shape.pathname, currImage.textFileName), 'file') == 2
                    fid = fopen(fullfile(shape.pathname, currImage.textFileName), 'rt');
                    C = textscan(fid,'%d%s', 'headerlines',1);
                    fclose(fid);
                    mapImageLithIDs = C{1};
                    mapImageLithNames = C{2};
                else
                    h = warndlg('The MATLAB map file does not contain a valid link to a text lookup table containing geology codes and unit IDs. The text file must be in the same directory as the MATLAB map file.\n\nThe map will be skipped.','WARNING: Not enough map information');
                    uiwait(h);
                    continue;
                end
                
                % Calculate coordinates for each pixel
                xVec = linspace(currImage.imageXRange(1),currImage.imageXRange(2),length(currImage.indexedMapData(1,:)));
                yVec = linspace(currImage.imageYRange(1),currImage.imageYRange(2),length(currImage.indexedMapData(:,1)));

                % Interpolate: find nearest neighbour pixel for each
                % sample point and extract map index
%                 $$$
                [X,Y] = meshgrid(xVec,yVec);
                mapIDs = interp2(X, Y, currImage.indexedMapData, mapSampleCoords(:,1), mapSampleCoords(:,2), 'nearest');
                
                % Link map index numbers to geology labels
                % Vector of geology codes extracted from shapefiles at each sample point
                mapGeology = cell(length(mapSampleCoords(:,2)),1);
                % Checjk which map points have NOT been identified 
                lNotYetIdentified = mapIDs <= 0 | isnan(mapIDs) | ~ismember(mapIDs, mapImageLithIDs);
                % Create list of all likely index values
                uniqueIDs = min(mapIDs):1:max(mapIDs);
                % Link each existing image index value with the appropriate
                % geological unit ID
                lookupIndex = zeros(size(uniqueIDs));
                for j = 1:length(uniqueIDs),
                    t = find(mapImageLithIDs == uniqueIDs(j), 1, 'first');
                    if isempty(t),
                        lookupIndex(j) = -1;
                    else
                        lookupIndex(j) = t;
                    end
                end
                % Extract geology labels for each map point
                mapGeology(~lNotYetIdentified) = mapImageLithNames(lookupIndex(mapIDs(~lNotYetIdentified)));
            end
        else
            % Extract attribute names into a 2 x m cell. The first row contains
            % attribute names. The second row contains datatypes.
            writeLog('    Extracting attribute field: %s\n', char(mapData.shapefileList(i).field));
        end

        % =========================================================================
        % DETERMINE MESH BOUNDING BOX
        % -------------------------
        if mapData.shapefileList(i).convert2utm,
            % Shapefile is Lat/Longs
            % Calculate the mesh boundary in lats and longs
            [meshBoxLat, meshBoxLon] = utm2deg(meshBoxX, meshBoxY, repmat(mapData.shapefileList(i).utmzone,length(meshBoxX),1));
            boundingBox = [min(meshBoxLon), min(meshBoxLat); max(meshBoxLon), max(meshBoxLat)];
            [allShapefiles(i).boundingBox(:,1), allShapefiles(i).boundingBox(:,2)] = wgs2utmSpecificZone(mapData.shapefileList(i).info.BoundingBox(:,2), mapData.shapefileList(i).info.BoundingBox(:,1), str2double(mapData.shapefileList(i).utmzone(1:2)));
            isGeo = true;
        else
            % Shapefile is UTMs
            boundingBox = [min(meshBoxX), min(meshBoxY); max(meshBoxX), max(meshBoxY)];
            allShapefiles(i).boundingBox(:,1) = mapData.shapefileList(i).info.BoundingBox(:,1);
            allShapefiles(i).boundingBox(:,2) = mapData.shapefileList(i).info.BoundingBox(:,2);
            isGeo = false;
        end

        if isShapeFile
%             writeLog('  Reading shapefile...\n');
            % Read the shapefile into a temporary structure. Only store the required
            % geology attribute (in addition to the polygon definitions)
            allShapefiles(i).shapeStruct = shaperead(mapData.shapefileList(i).mapname, 'BoundingBox',boundingBox, 'UseGeoCoords', true,'Attributes',{mapData.shapefileList(i).field});

            if isempty(allShapefiles(i)) || isempty(allShapefiles(i).shapeStruct)
                h = warndlg(sprintf('The shapefile ''%s'' is either empty, or does not cover the mesh volume.\nThe file will be skipped.', mapData.shapefileList(i).mapname),'WARNING: No valid map data');
                uiwait(h);
                continue;
            end
            
            % Rename the recovered geology attribute so that every shapefile uses
            % the same atrribute name (CODE) so they can be merged
            if ~strcmp(mapData.shapefileList(i).field,'CODE'),
                allShapefiles(i).shapeStruct = rnfield(allShapefiles(i).shapeStruct,mapData.shapefileList(i).field,'CODE');
            end

            % Convert shapefile coordinates to
            % latitudes and longitudes if necassary
%             if ~shapeIsLatLongs,
%                 str = sprintf('WARNING: appears that %s uses UTM coords, not Lat/Long coords.', shape.filename);
%                 fprintf('*** %s Converting... ***\n', str, shape.filename);
%                 writeLog('%s\n', str);
%                 for j = 1:length(allShapefiles(i).shapeStruct),
%                     utmZones = repmat(mapData.utmZoneID,length(allShapefiles(i).shapeStruct(j).Lat),1);
%                     [tLat, tLon] = utm2deg(allShapefiles(i).shapeStruct(j).Lon',allShapefiles(i).shapeStruct(j).Lat',utmZones);
%                     allShapefiles(i).shapeStruct(j).Lat = tLat';
%                     allShapefiles(i).shapeStruct(j).Lon = tLon';
%                 end
%             end
            % --------------------------------------------------------------------
        end
    end
    
    % =========================================================================
    % DISPLAY ALL MAP DATA
    % -------------------------
    if mapData.displayMaps && ~(isempty(allShapefiles(i)) || isempty(allShapefiles(i).shapeStruct))
        % =========================================================================
        % DISPLAY ALL SHAPEFILES
        % -------------------------
%         writeLog('Displaying map extents...\n');

        figure
        hold on;
        for i = 1:mapData.numShapefiles,
            x = [allShapefiles(i).boundingBox(1,1); allShapefiles(i).boundingBox(1,1); allShapefiles(i).boundingBox(2,1); allShapefiles(i).boundingBox(2,1)];
            y = [allShapefiles(i).boundingBox(1,2); allShapefiles(i).boundingBox(2,2); allShapefiles(i).boundingBox(2,2); allShapefiles(i).boundingBox(1,2)];
            h = fill(x,y,'b');
            set(h,'facealpha',0.5)
            if ~isGeo
                mapStruct4plotting = rnfield(allShapefiles(i).shapeStruct,'Lon','X');
                mapStruct4plotting = rnfield(mapStruct4plotting,'Lat','Y');
                mapshow(mapStruct4plotting);
            end
        end

        plot(meshBoxX, meshBoxY, 'color','r');
        xlabel('Easting')
        ylabel('Northing')
        full_x_y_labels('y','7.0f')
        full_x_y_labels('x','6.0f')
        axis equal tight;
        title('Original shapefile extent (blue) and mesh outline (red)');

        % =========================================================================
        % DISPLAY DEPTH TO MAP SURFACE
        % -------------------------
%         fprintf('Displaying map elevations...\n');

        map2ShowMatrix.Z = reshape(mapData.map.coords(:,3), mesh.numY, mesh.numX);

        figure
        colormap(jet);
        h = pcolor(mesh.centersX, mesh.centersY, map2ShowMatrix.Z);
        set(h,'edgealpha',0.1);
        axis equal tight;
        xlabel('Easting (m)')
        ylabel('Northing (m)')
        title('Map elevations (m)')
        colorbar
    end

    % =========================================================================
    % EXTRACT ROCK CODES FROM SHAPEFILES/IMAGES
    % -------------------------
    if isShapeFile && ~(isempty(allShapefiles(i)) || isempty(allShapefiles(i).shapeStruct))
        writeLog('Extracting geology codes from shapefiles (may take a while)...\n');

        % Vector of geology codes extracted from shapefiles at each sample point
        mapGeology = cell(length(mapSampleCoords(:,2)),1);
        % Vector of boolean flags indicating whether a geology code has been identified for each sample point.
        % A sample point will only be tested until a geology code is extracted for that point.
        % This prevents multiple map labels for any point, and speeds processing by eliminating those points
        % which were already assigned a geology code
        lNotYetIdentified = true(length(mapSampleCoords(:,2)),1);
        for s = 1:mapData.numShapefiles
            writeLog('  Processing shapefile %d/%d...', s, mapData.numShapefiles);
            % Extract the geology codes. THIS IS THE MAJOR CALCULATION.
            % NOTE the reveresed coordinates:
            % interpshapefile call is: interpshapefile(shapefile, ptsY, ptsX, attribute)
            % and coordinate pts are mapSampleCoords(x,y)

            % Convert map coordinates to WGS84 lat-longs (approximately GDA94)
            if ~mapData.shapefileList(s).convert2utm
                mapCoordsX = mapSampleCoords(:,1);
                mapCoordsY = mapSampleCoords(:,2);
            else
                writeLog('    Shapefile is in Lat/Long coordinates.\n    Converting UTM sample point coordinates to WGS84...\n');
                [mapCoordsY, mapCoordsX] = utm2deg(mapSampleCoords(:,1),mapSampleCoords(:,2),repmat(mapData.shapefileList(s).utmzone,length(mapSampleCoords(:,1)),1));
            end
            
            tic
            mapGeology(lNotYetIdentified) = interpshapefile(allShapefiles(s).shapeStruct, mapCoordsY(lNotYetIdentified), mapCoordsX(lNotYetIdentified), 'CODE');
            toc

            % Refresh the list of sample points that still haven't had a code assigned
            lNotYetIdentified = cellfun(@isempty, mapGeology);
            if s < mapData.numShapefiles && ~any(lNotYetIdentified) 
                writeLog('  All sample points have been assigned a geology code. Finishing early.\n');
                break;
            end
        end
    end
    
    % Reshape so that each row contains the observations in a single cell.
    mapData.geologyCodesByCell = reshape(mapGeology, mapData.nSamplePoints, numMapCells)';
    % Find all geology codes used in the map.
    mapData.allGeologyCodesUsed = unique(mapGeology(~lNotYetIdentified));

    % =========================================================================
    % CLEAN UP AND SAVE MAP DATA FOR NEXT TIME
    % -------------------------
%     clear lNotYetIdentified mapGeology
    
    % Save actual map data for next time
    oldMesh = mesh;
    if doOutcrop
        save bmOutcropMapData.mat mapData oldMesh isGeo
        writeLog('Outcrop map data saved for future re-use to: bmOutcropMapData.mat\n');
    else
        save bmBasementMapData.mat mapData oldMesh isGeo
        writeLog('Basement map data saved for future re-use to: bmOutcropMapData.mat\n');
    end
end

% =========================================================================
% ASSIGN PROPERTIES TO ROCK CODES IN EACH MAP CELL
% -------------------------
% Assign memory
% fprintf('Assigning memory...\n');
if doProperty.modelTypes.ref
    mapData.map.ref = zeros(numMapCells,1);
    mapData.map.id = zeros(numMapCells,1);
else
    mapData.map.ref = [];
end
if doProperty.modelTypes.bounds
    mapData.map.lb = zeros(numMapCells,1);
    mapData.map.ub = zeros(numMapCells,1);
else
    mapData.map.lb = [];
    mapData.map.ub = [];
end
% Store a flag that data was mapped to the cell
mapBit = false(numMapCells, 1); 
% Count the number of geology codes that do not have known property estimates,
% and keep logical flags to identify which codes are unknown
unknownCodeCount = zeros(length(mapData.allGeologyCodesUsed),1);
lCellHas1UnknownCode = false(numMapCells, 1);
% Logigical vector tracking which cells contain no known geology codes
lCellHasAllUnknownCodes = false(numMapCells, 1);

% Loop through each map cell
lNotWhitespace = ~cellfun(@isempty, mapData.geologyCodesByCell);
whitespaceCellCount = 0;
% mapGeologyDominant = cell(numMapCells,1);

for i = 1:numMapCells,
    nWhitespace = nnz(~lNotWhitespace(i,:));
    if nWhitespace < mapData.nSamplePoints
        % There is at least one geology code in this cell
        % Get all observations in this cell
        allEntries = mapData.geologyCodesByCell(i,:);
        % Get a list of all unique codes in this cell and the indices for
        % their positions
        [codeList, ~, indexes2Codes] = unique(allEntries(lNotWhitespace(i,:)));
        % Use histogram to count how many of each code there are in the
        % cell
        codeCounts = hist(indexes2Codes,1:max(indexes2Codes));
        
        % Prepare weighted average based on the number of points with each code in the current cell
        sumRef = 0.0;
        countRef = 0;
        newLb = NaN;
        newUb = NaN;
        currUnknownCount = 0;
        % Loop through all codes in the current cell
        for j = 1:length(codeList)
            % Find the index to the rock code in the lookup table
            ind = strcmp(codeList(j), allProperties.geologyCodes);
            nInds = nnz(ind);
            if nInds >= 1
                % If the rock code is found...
                if nInds > 1
                    writeLog('WARNING: Code "%s" occurs more than once in the property database. Using first entry.\n', codeList(j));
                    ind = find(ind > 0, 1, 'first');
                end
                % Update the reference property estimate
                if doProperty.modelTypes.ref
                    mapData.map.id(i) = find(ind);
                    sumRef = sumRef + (codeCounts(j) * allProperties.ref(ind));
                    countRef = countRef + codeCounts(j);
                end
                % And update the bounds estimate
                if doProperty.modelTypes.bounds
                    newLb = min(newLb, allProperties.lb(ind));
                    newUb = max(newUb, allProperties.ub(ind));
                end
                % Geology info is present
                mapBit(i) = 1;
            else
                % The code is unrecognised
                unknownInd = strcmp(codeList(j), mapData.allGeologyCodesUsed);
                unknownCodeCount(unknownInd) = unknownCodeCount(unknownInd) + 1;
                lCellHas1UnknownCode(i) = 1;
                currUnknownCount = currUnknownCount + 1;
            end
        end
        
        % Cell contained no recognised geology codes
        if (currUnknownCount == length(codeList) && length(codeList) >= 1)
            lCellHasAllUnknownCodes(i) = 1;
        end
        
        % Check if whitespace needs to be included
        if mapData.doWhitespace && nWhitespace > 0
            if doProperty.modelTypes.ref
                sumRef = sumRef + (nWhitespace * mapData.whitespaceProps.ref);
                countRef = countRef + nWhitespace;
            end
            % And update the bounds estimate
            if doProperty.modelTypes.bounds
                newLb = min(newLb, mapData.whitespaceProps.lb);
                newUb = max(newUb, mapData.whitespaceProps.ub);
            end
            % Geology info is present
            mapBit(i) = 1;
        end

        % Calculate the weighted average reference property and bound
        if doProperty.modelTypes.ref && mapBit(i)
            mapData.map.ref(i) = sumRef / countRef;
        end
        if doProperty.modelTypes.bounds && mapBit(i)
            mapData.map.lb(i) = newLb;
            mapData.map.ub(i) = newUb;
        end
    elseif mapData.doWhitespace
        % All sample point are whitespace, so assigned properties for whitespace
        if doProperty.modelTypes.ref
            mapData.map.ref(i) = mapData.whitespaceProps.ref;
        end
        if doProperty.modelTypes.bounds
            mapData.map.lb(i) = mapData.whitespaceProps.lb;
            mapData.map.ub(i) = mapData.whitespaceProps.ub;
        end
        mapBit(i) = 1;
        whitespaceCellCount = whitespaceCellCount + 1;
    else
        % All sample point are whitespace, but we're ignoring whitespace, so do nothing
        whitespaceCellCount = whitespaceCellCount + 1;
    end
end
    
% =========================================================================
% LIST UNKNOWN GEOLOGY CODES FOR WHICH NO PROPERTY COULD BE ASSIGNED
% -------------------------
% Find all codes that had no properties
unknownCount = nnz(unknownCodeCount);
if unknownCount > 0,
    uniqueUnknowns = mapData.allGeologyCodesUsed(unknownCodeCount > 0);
    uniqueUnknownCounts = unknownCodeCount(unknownCodeCount > 0);
    writeLog('%s MAP GEOLOGY LABELS LACKING PROPERTY ESTIMATES:\n', upper(mapType));
    for i = 1:length(uniqueUnknowns),
        writeLog('  %s (in %d cells)\n', uniqueUnknowns{i}, uniqueUnknownCounts(i));
    end
   
    writeLog('WHITESPACE: %d/%d (%.1f%%) of the map cells are whitespace.\n', whitespaceCellCount, numMapCells, 100.0 * whitespaceCellCount / numMapCells);

    writeLog('UNKNOWN GEOLOGY: %d/%d (%.1f%%) of non-whitespace cells contained > 1 unrecognised geology code.\n', nnz(lCellHas1UnknownCode), numMapCells - whitespaceCellCount, 100.0 * nnz(lCellHas1UnknownCode) / (numMapCells - whitespaceCellCount));

    writeLog('UNKNOWN GEOLOGY: %d/%d (%.1f%%) of non-whitespace cells contained no recognised geology code.\n', nnz(lCellHasAllUnknownCodes), numMapCells - whitespaceCellCount, 100.0 * nnz(lCellHasAllUnknownCodes) / (numMapCells - whitespaceCellCount));

    filename = sprintf('geology_labels_without_properties_%s_map.txt', mapType);
    fid = fopen(filename,'wt');
    fprintf(fid, '%s\n', uniqueUnknowns{:});
    fclose(fid);
    writeLog('  The list of %d labels missing properties was saved to: %s\n', length(uniqueUnknowns), filename);
else
    writeLog('All geology codes in the shapefile(s) were recognised.\n');
end

% =========================================================================
% ONLY RETURN MAP DATA FOR CELLS THAT CONTAIN DATA. DISPLAY MAPS IF NEEDED.
% -------------------------
returnMap.coords = mapData.map.coords(mapBit,:);
if doProperty.modelTypes.ref
    returnMap.ref = mapData.map.ref(mapBit);
    if mapData.displayMaps
%         fprintf('Displaying reference properties...\n');
        mapData.map.ref(~mapBit) = NaN;
        map2ShowMatrix.ref = reshape(mapData.map.ref, mesh.numY, mesh.numX);
        
        figure
        colormap(jet);
        h = pcolor(mesh.centersX, mesh.centersY, map2ShowMatrix.ref);
        set(h,'edgealpha',0.1);
        axis equal tight;
        ax = axis;
        hold
        if exist('isGeo','var') == 1 && exist('mapStruct4plotting','var') == 1 && ~isGeo
            spec = makesymbolspec('Polygon',{'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
%             spec = makesymbolspec('Polygon',{'CODE','Tb','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'CODE','Tba','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
            mapshow(mapStruct4plotting,'symbolspec',spec);
        end
        axis(ax);
        full_x_y_labels('y','7.0f')
        full_x_y_labels('x','6.0f')
        xlabel('Easting (m)')
        ylabel('Northing (m)')
        title('Reference properties')
        colorbar

        % Display Geology IDs
%         figure
%         colormap(jet);
%         h = pcolor(mesh.centersX, mesh.centersY, reshape(mapData.map.id, mesh.numY, mesh.numX));
%         set(h,'edgealpha',0.1);
%         axis equal tight;
%         xlabel('Easting (m)')
%         ylabel('Northing (m)')
%         title('Geology id')
%         colorbar
    end
else
    returnMap.ref = [];
end
if doProperty.modelTypes.bounds
    returnMap.lb = mapData.map.lb(mapBit);
    returnMap.ub = mapData.map.ub(mapBit);
    if mapData.displayMaps
%         fprintf('Displaying bounds...\n');
        mapData.map.lb(~mapBit) = NaN;
        mapData.map.ub(~mapBit) = NaN;
        map2ShowMatrix.lb = reshape(mapData.map.lb, mesh.numY, mesh.numX);
        map2ShowMatrix.ub = reshape(mapData.map.ub, mesh.numY, mesh.numX);

        figure
        colormap(jet);
        h = pcolor(mesh.centersX, mesh.centersY, map2ShowMatrix.lb);
        set(h,'edgealpha',0.1);
        axis equal tight;
        ax = axis;
        hold
        if exist('isGeo','var') == 1 && exist('mapStruct4plotting','var') == 1 && ~isGeo
            spec = makesymbolspec('Polygon',{'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
%             spec = makesymbolspec('Polygon',{'CODE','Tb','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'CODE','Tba','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
            mapshow(mapStruct4plotting,'symbolspec',spec);
        end
        axis(ax);
        full_x_y_labels('y','7.0f')
        full_x_y_labels('x','6.0f')
        xlabel('Easting (m)')
        ylabel('Northing (m)')
        title('Lower bounds')
        colorbar
        
        figure
        if strcmpi(doProperty.definition.nameAbbrev, 'den')
            prop = map2ShowMatrix.ub;
            title('Upper bounds (g/cm^3)');
        else
            prop = log10(map2ShowMatrix.ub);
            str = sprintf('Upper bounds (log_1_0 %s)', doProperty.definition.nameAbbrev);
            title(str);
        end
        h = pcolor(mesh.centersX, mesh.centersY, prop);
        set(h,'edgealpha',0.1);
        axis equal tight;
        ax = axis;
        hold
        if exist('isGeo','var') == 1 && exist('mapStruct4plotting','var') == 1 && ~isGeo
            spec = makesymbolspec('Polygon',{'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
%             spec = makesymbolspec('Polygon',{'CODE','Tb','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'CODE','Tba','EdgeColor','r','FaceAlpha',0,'LineWidth',2}, {'Default','EdgeColor','k','FaceAlpha',0,'EdgeAlpha',0.5});
            mapshow(mapStruct4plotting,'symbolspec',spec);
        end
        axis(ax);
        full_x_y_labels('y','7.0f')
        full_x_y_labels('x','6.0f')
        xlabel('Easting (m)')
        ylabel('Northing (m)')
        title('Upper bounds')
        colorbar
    end
else
    returnMap.lb = [];
    returnMap.ub = [];
end


% =========================================================================
% LOAD PRIOR MAP DATA IF AVAILABLE
% -------------------------
function [mapData, skipInputs] = userInput_loadPriorMapData(doOutcrop, mesh)
    % Intialise defaults return values
    mapData = [];
    skipInputs = false;
    
    % Check for appropriate pre-existing map file
    if(doOutcrop && exist(fullfile(pwd,'bmOutcropMapData.mat'), 'file') == 2),
        load(fullfile(pwd,'bmOutcropMapData.mat'));
        if (mesh.numX == oldMesh.numX && mesh.numY == oldMesh.numY && mesh.numZ == oldMesh.numZ && ...
                mesh.originX == oldMesh.originX && mesh.originY == oldMesh.originY && mesh.originZ == oldMesh.originZ && ...
                mesh.edgesX(end) == oldMesh.edgesX(end) && mesh.edgesY(end) == oldMesh.edgesY(end) && mesh.edgesZ(end) == oldMesh.edgesZ(end))
            str = sprintf('Outcrop map data for %d shapefile(s) exists on this mesh (''%s'') with %d samples per cell. Would you like to use that?', ...
                mapData.numShapefiles, mesh.filename, mapData.nSamplePoints);
            button = questdlg(str,'Use existing outcrop map data?','Yes', 'No', 'Yes');
            if strcmp(button, 'Yes');
                skipInputs = true;
                writeLog('Previously processed outcrop geology map data loaded from: %s\n', fullfile(pwd,'bmOutcropMapData.mat'));
                writeLog('  Map data contains %d shapefiles with %d samples per cell.\n', mapData.numShapefiles, mapData.nSamplePoints);
            end
        end
    elseif(~doOutcrop && exist(fullfile(pwd,'bmBasementMapData.mat'), 'file') == 2),
        load(fullfile(pwd,'bmBasementMapData.mat'));
        if strcmp(fullfile(mesh.pathname, mesh.filename), fullfile(oldMesh.pathname, oldMesh.filename))
            str = sprintf('Basement map data for %d shapefile(s) exists on this mesh (''%s'') with %d samples per cell. Would you like to use that?', ...
                mapData.numShapefiles, mesh.filename, mapData.nSamplePoints);
            button = questdlg(str,'Use existing outcrop map data?','Yes', 'No', 'Yes');
            if strcmp(button, 'Yes');
                skipInputs = true;
                writeLog('Previously processed basement geology map data loaded from: %s\n', fullfile(pwd,'bmBasementMapData.mat'));
                writeLog('  Map data contains %d shapefiles with %d samples per cell.\n', mapData.numShapefiles, mapData.nSamplePoints);
            end
        end
    end

    
% =========================================================================
% PROCESS MAP INPUT DIALOG
% --------------------------
function [ok, MB_state, mapData] = userInput_processMapsDialog(MB_state, doOutcrop, doBounds)
    
    if doOutcrop
        maptype = 'outcropmap';
    else
        maptype = 'basementmap';
    end
    
    if isempty(MB_state.data.(maptype).whitespaceRef)
        MB_state.data.(maptype).whitespaceRef = MB_state.main.property.background{MB_state.main.property.index};
    end
    if isempty(MB_state.data.(maptype).whitespaceLb)
        MB_state.data.(maptype).whitespaceLb = MB_state.main.property.lowerBound{MB_state.main.property.index};
    end
    if isempty(MB_state.data.(maptype).whitespaceUb)
        MB_state.data.(maptype).whitespaceUb = MB_state.main.property.upperBound{MB_state.main.property.index};
    end
    
    [ok, MB_state] = dialogBox_maps(MB_state, doOutcrop, doBounds);
    if ~ok,
        mapData = [];
        return;
    end
    save('bmBuildModel.mat', 'MB_state');

    mapData.topo.index =  MB_state.data.(maptype).topoModelIndex;
    mapData.topo.filename =  MB_state.topo.models(MB_state.data.(maptype).topoModelIndex).filename;
    mapData.topo.NDV =  MB_state.topo.models(MB_state.data.(maptype).topoModelIndex).NDV;
    mapData.depthBelowTopo = str2double(MB_state.data.(maptype).depth);

    mapData.doWhitespace = MB_state.data.(maptype).assignWhitespace;
    if mapData.doWhitespace
        mapData.whitespaceProps.ref = str2double(MB_state.data.(maptype).whitespaceRef);
        mapData.whitespaceProps.lb = str2double(MB_state.data.(maptype).whitespaceLb);
        mapData.whitespaceProps.ub = str2double(MB_state.data.(maptype).whitespaceUb);
    else
        mapData.whitespaceProps = [];
    end
    mapData.displayMaps = MB_state.data.(maptype).displayMaps;

    switch(MB_state.data.(maptype).sampling)
        case 1
            mapData.nSamplePoints = 1;
        case 2
            mapData.nSamplePoints = 5;
        otherwise
            mapData.nSamplePoints = 9;
    end

    mapData.shapefileList = MB_state.data.(maptype).maplist;
    mapData.numShapefiles = length(MB_state.data.(maptype).maplist);