function [ok, topoModel] = readUbcTopoModelFile(modelFilename, mesh, numCells, noDataValue)
% READUBCTOPOMODELFILE Opens and reads a UBC-GIF model file representing topography.
%
% Makes no interpretation regarding the file or no data values, just
% returns the contents.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

ok = true;
topoModel = [];

% Open file
if isempty(modelFilename) || exist(modelFilename, 'file') ~= 2,
    [filename,pathname] = uigetfile({'*.den';'*.sus';'*.mod';'*.txt'},'Update the UBC-GIF topo model file');
    if(isequal(filename,0))
        ok = false;
        return
    end
    
    topoModel.filename = fullfile(pathname, filename);
    writeLog('  Topography model file updated to: %s\n', topoModel.filename);
else
    topoModel.filename = modelFilename;
end

% Read file
% Create logical vector indicating which cells are below ground
vals = load(topoModel.filename) > noDataValue;
numLines = numel(vals);
if(numLines ~= numCells)
    h = warndlg(sprintf('The specified model file for topography contains %d cells, not the expected %d cells. Please specify a new model file.', numLines, numCells), 'Incorrect model file');
    uiwait(h);
    [ok, topoModel] = readUbcTopoModelFile('', mesh, numCells, noDataValue);
    if ~ok
        return;
    end
end
topoModel.NDV = noDataValue;
topoModel.isGround3D = reshape(vals,mesh.numZ,mesh.numX,mesh.numY);
