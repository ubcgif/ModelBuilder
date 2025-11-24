function [mesh] = readUbcMesh(fullFileName)
%READUBCMESH reads a UBC-GIF inversion mesh and stores in a structure
%   Reads a UBC-GIF inversion mesha nd stores all information in a
%   structure 'mesh' including numbers of cells, origin, widths of cells,
%   edges of cells, and centres of cells.
%
%   Usage:
%      mesh = readUbcMesh()
%      mesh = readUbcMesh(filename)
%
%      where mesh is structure containing all relevant info.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

disp('Open UBC-GIF mesh file...');
if(nargin == 1 && exist(fullFileName, 'file') == 2),
    [mesh.pathname, name, ext] = fileparts(fullFileName);
    mesh.filename = [name ext];
elseif(nargin == 0 || exist(fullFileName, 'file') ~= 2)
    [mesh.filename,mesh.pathname] = uigetfile('*.msh','Select UBC-GIF mesh file');
    if(isequal(mesh.filename,0))
        fprintf('  User cancelled.\n');
        mesh = [];
        return;
    end
else
    error('MATLAB:ReadUbcMesh', 'Requires at most 1 argument');
end

disp('Read UBC-GIF mesh file...');
[lines] = textread(fullfile(mesh.pathname,mesh.filename),'%s','whitespace','\n\r');
numLines = length(lines);
if(numLines ~= 5)
    error('MATLAB:ReadUbcMesh', 'Should be 5 lines in mesh file, not %d', numLines);
end

[mesh.numX, mesh.numY, mesh.numZ] = strread(char(lines(1)));
[mesh.originX, mesh.originY, mesh.originZ] = strread(char(lines(2)));

mesh.widthsX = zeros(mesh.numX,1);
count = 0;
[token,remain] = strtok(lines(3));
while(count < mesh.numX && ~isempty(remain) && ~isempty(strtrim(remain)))
    [n,u] = strtok(token,'*');
    u = strrep(u, '*', '');
    nn = str2double(char(n));
    if(~strcmp(strtrim(u),''))
        un = str2double(char(u)); 
        mesh.widthsX((count + 1):(count + nn)) = un;
        count = count + nn;
    else
        mesh.widthsX(count + 1) = nn;
        count = count + 1;
    end
    [token,remain] = strtok(remain);
end
if count ~= mesh.numX,
    str = sprintf('Expecting %d cell easting widths, but %d are present.', mesh.numX, count);
    errordlg(str,'Invalid mesh file');
    error('MATLAB:readUbcMesh',str);
end
str = sprintf('  %d / %d X widths read', count, mesh.numX);
disp(str);
    
mesh.widthsY = zeros(mesh.numY,1);
count = 0;
[token,remain] = strtok(lines(4));
while(count < mesh.numY && ~isempty(remain) && ~isempty(strtrim(remain)))
    [n,u] = strtok(token,'*');
    u = strrep(u, '*', '');
    nn = str2double(char(n));
    if(~strcmp(strtrim(u),''))
        un = str2double(char(u)); 
        mesh.widthsY((count + 1):(count + nn)) = un;
        count = count + nn;
    else
        mesh.widthsY(count + 1) = nn;
        count = count + 1;
    end
    [token,remain] = strtok(remain);
end
if count ~= mesh.numY,
    str = sprintf('Expecting %d cell northing widths, but %d are present.', mesh.numY, count);
    errordlg(str,'Invalid mesh file');
    error('MATLAB:readUbcMesh',str);
end
str = sprintf('  %d / %d Y widths read', count, mesh.numY);
disp(str);

mesh.widthsZ = zeros(mesh.numZ,1);
count = 0;
[token,remain] = strtok(lines(5));
while(count < mesh.numZ && ~isempty(remain) && ~isempty(strtrim(remain)))
    [n,u] = strtok(token,'*');
    u = strrep(u, '*', '');
    nn = str2double(char(n));
    if(~strcmp(strtrim(u),''))
        un = str2double(char(u)); 
        mesh.widthsZ((count + 1):(count + nn)) = un;
        count = count + nn;
    else
        mesh.widthsZ(count + 1) = nn;
        count = count + 1;
    end
    [token,remain] = strtok(remain);
end
if count ~= mesh.numZ,
    str = sprintf('Expecting %d cell heights, but %d are present.', mesh.numZ, count);
    errordlg(str,'Invalid mesh file');
    error('MATLAB:readUbcMesh',str);
end
str = sprintf('  %d / %d Z widths read', count, mesh.numZ);
disp(str);

% Prepare grid centres
mesh.centersX = zeros(mesh.numX,1);
mesh.centersX(1) = mesh.originX + (mesh.widthsX(1) / 2);
for i = 2:1:mesh.numX
    mesh.centersX(i) = mesh.centersX(i - 1) + (mesh.widthsX(i - 1) / 2) + (mesh.widthsX(i) / 2);
end

mesh.centersY = zeros(mesh.numY,1);
mesh.centersY(1) = mesh.originY + (mesh.widthsY(1) / 2);
for i = 2:1:mesh.numY
    mesh.centersY(i) = mesh.centersY(i - 1) + (mesh.widthsY(i - 1) / 2) + (mesh.widthsY(i) / 2);
end

mesh.centersZ = zeros(mesh.numZ,1);
mesh.centersZ(1) = mesh.originZ - (mesh.widthsZ(1) / 2);
for i = 2:1:mesh.numZ
    mesh.centersZ(i) = mesh.centersZ(i - 1) - (mesh.widthsZ(i - 1) / 2) - (mesh.widthsZ(i) / 2);
end

% Prepare grid edges
mesh.edgesX = zeros(mesh.numX + 1,1);
mesh.edgesX(1) = mesh.originX;
for i = 1:1:mesh.numX
    mesh.edgesX(i + 1) = mesh.edgesX(i) + mesh.widthsX(i);
end

mesh.edgesY = zeros(mesh.numY + 1,1);
mesh.edgesY(1) = mesh.originY;
for i = 1:1:mesh.numY
    mesh.edgesY(i + 1) = mesh.edgesY(i) + mesh.widthsY(i);
end

mesh.edgesZ = zeros(mesh.numZ + 1,1);
mesh.edgesZ(1) = mesh.originZ;
for i = 1:1:mesh.numZ
    mesh.edgesZ(i + 1) = mesh.edgesZ(i) - mesh.widthsZ(i);
end
