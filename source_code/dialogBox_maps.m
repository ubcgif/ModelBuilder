function varargout = dialogBox_maps(varargin)
% DIALOGBOX_MAPS MATLAB code for dialogBox_maps.fig
%      DIALOGBOX_MAPS, by itself, creates a new DIALOGBOX_MAPS or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_MAPS returns the handle to a new DIALOGBOX_MAPS or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_MAPS('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_MAPS.M with the given input arguments.
%
%      DIALOGBOX_MAPS('Property','Value',...) creates a new DIALOGBOX_MAPS or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_maps_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_maps_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_maps

% Last Modified by GUIDE v2.5 22-Feb-2012 13:26:56

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_maps_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_maps_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before dialogBox_maps is made visible.
function dialogBox_maps_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_maps (see VARARGIN)

% Choose default command line output for dialogBox_maps
handles.ok = true;
handles.MB_state = varargin{1};
handles.doOutcrop = varargin{2};
hFigure = findobj('Name', 'dialogBox_maps');
if handles.doOutcrop
    handles.mapType = 'outcropmap';
    set(handles.mapType_text, 'String', 'Outcrop geology maps');
    set(hFigure, 'Name', 'Outcrop geology maps');
else
    handles.mapType = 'basementmap';
    set(handles.mapType_text, 'String', 'Basement geology maps');
    set(hFigure, 'Name', 'Basement geology maps');
end    
handles.doBounds = varargin{3};

handles.imagedata.remove.on = imread('delete_icon_24.png');
handles.imagedata.remove.off = imread('delete_icon_24_grey.png');
handles.imagedata.up.on = imread('up_icon_24.png');
handles.imagedata.up.off = imread('up_icon_24_grey.png');
handles.imagedata.down.on = imread('down_icon_24.png');
handles.imagedata.down.off = imread('down_icon_24_grey.png');

handles.topoNames = [{handles.MB_state.topo.models(1:handles.MB_state.topo.num).name}'; 'Load a new topography model...'];
set(handles.topoModel_popupmenu, 'String', handles.topoNames);
set(handles.topoModel_popupmenu, 'Value', handles.MB_state.data.(handles.mapType).topoModelIndex);
if handles.MB_state.topo.num > 0
    set(handles.newTopoModelFile_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.(handles.mapType).topoModelIndex).filename);
    set(handles.newTopoModelNDV_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.(handles.mapType).topoModelIndex).NDV);
    set(handles.newTopoModelName_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.(handles.mapType).topoModelIndex).name);
else
    set(handles.newTopoModelFile_edit, 'String', '');
    set(handles.newTopoModelNDV_edit, 'String', '-100000');
    set(handles.newTopoModelName_edit, 'String', 'Topography surface');
end
set(handles.depth_edit, 'String', handles.MB_state.data.(handles.mapType).depth);

switch handles.MB_state.data.(handles.mapType).sampling
    case 1
        set(handles.lowSamples_radiobutton, 'Value', 1);
    case 2
        set(handles.medSamples_radiobutton, 'Value', 1);
    otherwise
        set(handles.highSamples_radiobutton, 'Value', 1);
end
set(handles.displayMaps_checkbox, 'Value', handles.MB_state.data.(handles.mapType).displayMaps);
set(handles.whitespace_checkbox, 'Value', handles.MB_state.data.(handles.mapType).assignWhitespace);
set(handles.whitespaceRef_edit, 'String', handles.MB_state.data.(handles.mapType).whitespaceRef);
set(handles.whitespaceLb_edit, 'String', handles.MB_state.data.(handles.mapType).whitespaceLb);
set(handles.whitespaceUb_edit, 'String', handles.MB_state.data.(handles.mapType).whitespaceUb);
switch_section('whitespace', handles.MB_state.data.(handles.mapType).assignWhitespace, hObject, handles);

handles.numMaps = length(handles.MB_state.data.(handles.mapType).maplist);

missingCount = 0;
mask = true(handles.numMaps,1);
for i = 1:handles.numMaps,
    if exist(handles.MB_state.data.(handles.mapType).maplist(i,1).mapname, 'file') ~= 2
        missingCount = missingCount + 1;
        mask(i) = false;
        handles.numMaps = handles.numMaps - 1;
    end
end
handles.MB_state.data.(handles.mapType).maplist = handles.MB_state.data.(handles.mapType).maplist(mask);
if missingCount > 0
    h = warndlg(sprintf('Could not locate %d of the %d previously specified shapefiles. They have been removed from the list.', missingCount, handles.numMaps), 'Missing shapefiles');
    uiwait(h);
end

if handles.numMaps >= 1
    set(handles.maps_listbox, 'String', {handles.MB_state.data.(handles.mapType).maplist(:).mapname});
    set(handles.maps_listbox, 'Value', handles.numMaps);
    mapPosition = handles.numMaps;
else
    mapPosition = 0;
end
handles.mapOrder = (1:handles.numMaps)';

set(handles.add_pushbutton, 'CData', imread('add_icon_24.png'));
update_icons(handles, hObject, mapPosition);

% Update handles structure
guidata(hObject, handles);

topoModel_popupmenu_Callback(handles.topoModel_popupmenu, eventdata, handles);

% UIWAIT makes dialogBox_maps wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_maps_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

handles.MB_state.data.(handles.mapType).topoModelIndex = get(handles.topoModel_popupmenu, 'Value');
if handles.MB_state.data.(handles.mapType).topoModelIndex > handles.MB_state.topo.num,
    % Use a new topography model
    newFilename = get(handles.newTopoModelFile_edit, 'String');
    if exist(newFilename, 'file') ~= 2
        h = warndlg('Specified topography model file does not exist.', 'Input error');
        uiwait(h);
        newTopoModelBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    end

    newNDV = str2double(get(handles.newTopoModelNDV_edit, 'String'));
    if ~isfinite(newNDV)
        h = warndlg('Specified no data ("air") value does not appear to be a valid number.', 'Input error');
        uiwait(h);
        return
    end

    newName = get(handles.newTopoModelName_edit, 'String');
    if isempty(newName) || (handles.MB_state.topo.num > 0 && ismember(newName, {handles.MB_state.topo.models(:).name}))
        h = warndlg('The new topography model needs a unique name.', 'Input error');
        uiwait(h);
        return
    end

    handles.MB_state.topo.num = handles.MB_state.topo.num + 1;
    handles.MB_state.topo.models(handles.MB_state.topo.num).name = newName;
    handles.MB_state.topo.models(handles.MB_state.topo.num).NDV = newNDV;
    handles.MB_state.topo.models(handles.MB_state.topo.num).filename = newFilename;
%     else
    % Use an existing topography model
    % Nothing to check
end

mapDepth = str2double(get(handles.depth_edit, 'String'));
if isfinite(mapDepth),
    handles.MB_state.data.(handles.mapType).depth = get(handles.depth_edit, 'String');
else
    h = warndlg('The map depth value is invalid.', 'Input error');
    uiwait(h);
    return
end

if get(handles.lowSamples_radiobutton, 'Value')
    handles.MB_state.data.(handles.mapType).sampling = 1;
elseif get(handles.medSamples_radiobutton, 'Value')
    handles.MB_state.data.(handles.mapType).sampling = 2;
else
    handles.MB_state.data.(handles.mapType).sampling = 3;
end

handles.MB_state.data.basementmap.assignWhitespace = logical(get(handles.whitespace_checkbox, 'Value'));
if handles.MB_state.data.basementmap.assignWhitespace
    ref = str2double(get(handles.whitespaceRef_edit, 'String'));
    if isfinite(ref) && ref >= 0.0,
        handles.MB_state.data.(handles.mapType).whitespaceRef = get(handles.whitespaceRef_edit, 'String');
    else
        h = warndlg('The whitespace reference property value is invalid.', 'Input error');
        uiwait(h);
        return
    end
    
    if handles.doBounds
        lb = str2double(get(handles.whitespaceLb_edit, 'String'));
        if isfinite(lb) && lb >= 0.0,
            handles.MB_state.data.(handles.mapType).whitespaceLb = get(handles.whitespaceLb_edit, 'String');
        else
            h = warndlg('The whitespace lower property bound value is invalid.', 'Input error');
            uiwait(h);
            return
        end
        
        ub = str2double(get(handles.whitespaceUb_edit, 'String'));
        if isfinite(ub) && ub >= 0.0,
            handles.MB_state.data.(handles.mapType).whitespaceUb = get(handles.whitespaceUb_edit, 'String');
        else
            h = warndlg('The whitespace upper property bound value is invalid.', 'Input error');
            uiwait(h);
            return
        end
    end
end

handles.MB_state.data.(handles.mapType).displayMaps = logical(get(handles.displayMaps_checkbox, 'Value'));

% list = get(handles.maps_listbox, 'String');
if length(handles.MB_state.data.(handles.mapType).maplist) < 1
    h = warndlg('At least one map shapefiles must be specified.', 'Input error');
    uiwait(h);
    return
end

numExcluded = nnz(~[handles.MB_state.data.(handles.mapType).maplist(:).include]);
if numExcluded > 0
    h = warndlg(sprintf('%d maps are marked for exclusion and will be removed.', numExcluded), 'Input warning');
    uiwait(h);
    handles.MB_state.data.(handles.mapType).maplist(~[handles.MB_state.data.(handles.mapType).maplist(:).include]) = [];
end

% handles.MB_state.data.(maptype).maplist = list;

% Update handles structure
guidata(hObject, handles);

% Use UIRESUME instead of delete because the OutputFcn needs
% to get the updated handles structure.
uiresume(handles.figure1);


% --- Executes on button press in quit_pushbutton.
function quit_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to quit_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
uiresume(handles.figure1);


% --- Executes on button press in displayMaps_checkbox.
function displayMaps_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to displayMaps_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of displayMaps_checkbox


% --- Executes on button press in whitespace_checkbox.
function whitespace_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to whitespace_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of whitespace_checkbox
switch_section('whitespace', get(hObject,'Value'), hObject, handles);

% Update handles structure
guidata(hObject, handles);

    
    
% --- Executes on button press in newTopoModelBrowse_pushbutton.
function newTopoModelBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to newTopoModelBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.newTopoModelFile_edit,'String');
defaultPath = pwd;
if exist(currentPath,'file') == 2
    defaultPath = currentPath;
else
    p = fileparts(currentPath);
    currentPath = [p '\'];
    if ~isempty(p) && exist(currentPath,'dir') == 7
        defaultPath = currentPath;
    end
end    
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Model file showing topography surface',defaultPath);
if(isequal(filename,0))
    return;
else
    fullname = fullfile(pathname, filename);
    set(handles.newTopoModelFile_edit,'String',fullname);
    ndv = NaN;
    try
        ndv = min(load(fullname));
    catch
        h = warndlg('Failed to read specified topography model file.', 'Input error');
        uiwait(h);
        return
    end
    if isfinite(ndv)
        set(handles.newTopoModelNDV_edit,'String',num2str(ndv));
    else
        set(handles.newTopoModelNDV_edit,'String','-100000');
    end
end

% Update handles structure
guidata(hObject, handles);


function newTopoModelFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newTopoModelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newTopoModelFile_edit as text
%        str2double(get(hObject,'String')) returns contents of newTopoModelFile_edit as a double


% --- Executes during object creation, after setting all properties.
function newTopoModelFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newTopoModelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function newTopoModelNDV_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newTopoModelNDV_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newTopoModelNDV_edit as text
%        str2double(get(hObject,'String')) returns contents of newTopoModelNDV_edit as a double


% --- Executes during object creation, after setting all properties.
function newTopoModelNDV_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newTopoModelNDV_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function newTopoModelName_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newTopoModelName_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newTopoModelName_edit as text
%        str2double(get(hObject,'String')) returns contents of newTopoModelName_edit as a double


% --- Executes during object creation, after setting all properties.
function newTopoModelName_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newTopoModelName_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in topoModel_popupmenu.
function topoModel_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to topoModel_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns topoModel_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from topoModel_popupmenu

index = get(hObject,'Value');
if index < length(handles.topoNames)
    set(handles.newTopoModelFile_edit, 'String', handles.MB_state.topo.models(index).filename);
    set(handles.newTopoModelNDV_edit, 'String', handles.MB_state.topo.models(index).NDV);
    set(handles.newTopoModelName_edit, 'String', handles.MB_state.topo.models(index).name);
    switch_section('newTopo', false, hObject, handles);
else
    set(handles.newTopoModelFile_edit, 'String', '');
    set(handles.newTopoModelNDV_edit, 'String', '-100000');
    set(handles.newTopoModelName_edit, 'String', 'Topography surface');
    switch_section('newTopo', true, hObject, handles);
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function topoModel_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to topoModel_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: topoModel_popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end




function depth_edit_Callback(hObject, eventdata, handles)
% hObject    handle to depth_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of depth_edit as text
%        str2double(get(hObject,'String')) returns contents of depth_edit as a double


% --- Executes during object creation, after setting all properties.
function depth_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to depth_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in maps_listbox.
function maps_listbox_Callback(hObject, eventdata, handles)
% hObject    handle to maps_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns maps_listbox contents as cell array
%        contents{get(hObject,'Value')} returns selected item from maps_listbox
% mapPosition = cellstr(get(hObject, 'String'));
mapPosition = get(hObject, 'Value');
if ~isempty(mapPosition)
    update_icons(handles, hObject, mapPosition);

    % Update handles structure
    guidata(hObject, handles);
end


% --- Executes during object creation, after setting all properties.
function maps_listbox_CreateFcn(hObject, eventdata, handles)
% hObject    handle to maps_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: listbox controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in delete_pushbutton.
function delete_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to delete_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

button = questdlg('Are you sure you wish to remove the currently selected map shapefile?','Remove shapefile?','Yes','No','Yes');
if strcmp(button, 'Yes')
%     maplist = cellstr(get(handles.maps_listbox, 'String'));
    mapPosition = get(handles.maps_listbox, 'Value');
    handles.MB_state.data.(handles.mapType).maplist(mapPosition) = [];
    mapPosition = max(mapPosition - 1, 1);
    set(handles.maps_listbox, 'String', {handles.MB_state.data.(handles.mapType).maplist(:).mapname});
    set(handles.maps_listbox, 'Value', mapPosition);
end

if handles.numMaps < 2
    if handles.numMaps < 1
        set(handles.delete_pushbutton, 'Enable', 'off');
    end
    set(handles.up_pushbutton, 'Enable', 'off');
    set(handles.down_pushbutton, 'Enable', 'off');
end
handles.numMaps = handles.numMaps - 1;

% Update handles structure
guidata(hObject, handles);
maps_listbox_Callback(handles.maps_listbox, eventdata, handles);


% --- Executes on button press in add_pushbutton.
function add_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to add_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if handles.numMaps > 0;
%     maplist = cellstr(get(handles.maps_listbox, 'String'));
    defaultName = [fileparts(handles.MB_state.data.(handles.mapType).maplist(1).mapname), '\'];
    mapPosition = get(handles.maps_listbox, 'Value');
else
%     maplist = [];
    defaultName = [pwd, '\'];
    mapPosition = 0;
end
[filename,pathname] = uigetfile({'*.shp'},'Select a shapefile', defaultName);
if filename == 0
    return;
end
 
newname = fullfile(pathname,filename);
if any(strcmpi(maplist, newname))
    h = warndlg('The specified map shapefile is already included in the list.', 'Duplicate map warning');
    uiwait(h);
    return;
end

[ok, currMap] = get_shapefileParams(handles, newname);
if ~ok
    handles.ok = false;
    uiresume(handles.figure1);
end
if ~currMap.include
    return;
end

if handles.numMaps < 1
    handles.MB_state.data.(handles.mapType).maplist = currMap;
%     set(handles.maps_listbox, 'String', {newname});
elseif handles.numMaps == 1    
    handles.MB_state.data.(handles.mapType).maplist(2,1) = currMap;
%     set(handles.maps_listbox, 'String', {maplist{:}; newname});
else
    handles.MB_state.data.(handles.mapType).maplist = [handles.MB_state.data.(handles.mapType).maplist(1:mapPosition); ...
                                                       currMap; ...
                                                       handles.MB_state.data.(handles.mapType).maplist((mapPosition+1):end)];
%     set(handles.maps_listbox, 'String', [maplist(1:mapPosition); newname; maplist((mapPosition+1):end)]);
end
set(handles.maps_listbox, 'String', {handles.MB_state.data.(handles.mapType).maplist(:).mapname})
handles.numMaps = handles.numMaps + 1;

if handles.numMaps >= 1
    set(handles.delete_pushbutton, 'Enable', 'on');
    if handles.numMaps >= 2
        set(handles.up_pushbutton, 'Enable', 'on');
        set(handles.down_pushbutton, 'Enable', 'on');
    end
end

% Update handles structure
guidata(hObject, handles);
maps_listbox_Callback(handles.maps_listbox, eventdata, handles);


% --- Executes on button press in up_pushbutton.
function up_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to up_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% maplist = cellstr(get(handles.maps_listbox, 'String'));
mapPosition = get(handles.maps_listbox, 'Value');
t = handles.MB_state.data.(handles.mapType).maplist(mapPosition - 1,1);
handles.MB_state.data.(handles.mapType).maplist(mapPosition - 1,1) = handles.MB_state.data.(handles.mapType).maplist(mapPosition);
handles.MB_state.data.(handles.mapType).maplist(mapPosition,1) = t;
set(handles.maps_listbox, 'String', {handles.MB_state.data.(handles.mapType).maplist(:).mapname});
set(handles.maps_listbox, 'Value', mapPosition - 1);

% Update handles structure
guidata(hObject, handles);
maps_listbox_Callback(handles.maps_listbox, eventdata, handles);



% --- Executes on button press in down_pushbutton.
function down_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to down_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% maplist = cellstr(get(handles.maps_listbox, 'String'));
mapPosition = get(handles.maps_listbox, 'Value');
t = handles.MB_state.data.(handles.mapType).maplist(mapPosition + 1,1);
handles.MB_state.data.(handles.mapType).maplist(mapPosition + 1,1) = handles.MB_state.data.(handles.mapType).maplist(mapPosition);
handles.MB_state.data.(handles.mapType).maplist(mapPosition,1) = t;
set(handles.maps_listbox, 'String', {handles.MB_state.data.(handles.mapType).maplist(:).mapname});
set(handles.maps_listbox, 'Value', mapPosition + 1);

% Update handles structure
guidata(hObject, handles);
maps_listbox_Callback(handles.maps_listbox, eventdata, handles);


function whitespaceRef_edit_Callback(hObject, eventdata, handles)
% hObject    handle to whitespaceRef_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of whitespaceRef_edit as text
%        str2double(get(hObject,'String')) returns contents of whitespaceRef_edit as a double


% --- Executes during object creation, after setting all properties.
function whitespaceRef_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to whitespaceRef_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function whitespaceUb_edit_Callback(hObject, eventdata, handles)
% hObject    handle to whitespaceUb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of whitespaceUb_edit as text
%        str2double(get(hObject,'String')) returns contents of whitespaceUb_edit as a double


% --- Executes during object creation, after setting all properties.
function whitespaceUb_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to whitespaceUb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function whitespaceLb_edit_Callback(hObject, eventdata, handles)
% hObject    handle to whitespaceLb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of whitespaceLb_edit as text
%        str2double(get(hObject,'String')) returns contents of whitespaceLb_edit as a double


% --- Executes during object creation, after setting all properties.
function whitespaceLb_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to whitespaceLb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end

function switch_section(sectionName, turnOn, hObject, handles)

switch sectionName
    case 'newTopo'
        if turnOn
            set(handles.newTopoModel_text, 'Enable', 'on');
            set(handles.newTopoModelFile_edit, 'Enable', 'on');
            set(handles.newTopoModelBrowse_pushbutton, 'Enable', 'on');
            set(handles.newTopoModelNDV_text, 'Enable', 'on');
            set(handles.newTopoModelNDV_edit, 'Enable', 'on');
            set(handles.newTopoModelName_text, 'Enable', 'on');
            set(handles.newTopoModelName_edit, 'Enable', 'on');
        else
            set(handles.newTopoModel_text, 'Enable', 'off');
            set(handles.newTopoModelFile_edit, 'Enable', 'off');
            set(handles.newTopoModelBrowse_pushbutton, 'Enable', 'off');
            set(handles.newTopoModelNDV_text, 'Enable', 'off');
            set(handles.newTopoModelNDV_edit, 'Enable', 'off');
            set(handles.newTopoModelName_text, 'Enable', 'off');
            set(handles.newTopoModelName_edit, 'Enable', 'off');
        end
    case 'whitespace'
        if turnOn
            set(handles.whitespaceRef_text, 'Enable', 'on');
            set(handles.whitespaceRef_edit, 'Enable', 'on');
            if handles.doBounds
                set(handles.whitespaceLb_text, 'Enable', 'on');
                set(handles.whitespaceLb_edit, 'Enable', 'on');
                set(handles.whitespaceUb_text, 'Enable', 'on');
                set(handles.whitespaceUb_edit, 'Enable', 'on');
            else
                set(handles.whitespaceLb_text, 'Enable', 'off');
                set(handles.whitespaceLb_edit, 'Enable', 'off');
                set(handles.whitespaceUb_text, 'Enable', 'off');
                set(handles.whitespaceUb_edit, 'Enable', 'off');
            end                
        else
            set(handles.whitespaceRef_text, 'Enable', 'off');
            set(handles.whitespaceRef_edit, 'Enable', 'of');
            set(handles.whitespaceLb_text, 'Enable', 'off');
            set(handles.whitespaceLb_edit, 'Enable', 'off');
            set(handles.whitespaceUb_text, 'Enable', 'off');
            set(handles.whitespaceUb_edit, 'Enable', 'off');
        end
    otherwise
end

% Update handles structure
guidata(hObject, handles);


function update_icons(handles, hObject, mapPosition)

if mapPosition <= 1 || handles.numMaps < 2
    set(handles.up_pushbutton, 'Enable', 'inactive');
    set(handles.up_pushbutton, 'CData', handles.imagedata.up.off);
else
    set(handles.up_pushbutton, 'Enable', 'on');
    set(handles.up_pushbutton, 'CData', handles.imagedata.up.on);
end
if mapPosition == handles.numMaps || handles.numMaps <= 1
    set(handles.down_pushbutton, 'Enable', 'inactive');
    set(handles.down_pushbutton, 'CData', handles.imagedata.down.off);
else
    set(handles.down_pushbutton, 'Enable', 'on');
    set(handles.down_pushbutton, 'CData', handles.imagedata.down.on);
end
if handles.numMaps < 1
    set(handles.delete_pushbutton, 'Enable', 'inactive');
    set(handles.delete_pushbutton, 'CData', handles.imagedata.remove.off);
else
    set(handles.delete_pushbutton, 'Enable', 'on');
    set(handles.delete_pushbutton, 'CData', handles.imagedata.remove.on);
end

% Update handles structure
guidata(hObject, handles);


% --- Executes when user attempts to close figure1.
function figure1_CloseRequestFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: delete(hObject) closes the figure
selection = questdlg('Do you want to close ModelBuilder?',...
                     'Really quit?',...
                     'Yes','No','Yes');
switch selection,
    case 'Yes',
%         try
%             waitstatus = get(handles.figure1, 'waitstatus');
%         catch
%             waitstatus = 'junk';
%         end
        handles.ok = false;
        guidata(hObject, handles);
        if isequal(get(handles.figure1, 'waitstatus'), 'waiting')
            % The GUI is still in UIWAIT, us UIRESUME
            uiresume(handles.figure1);
        else
            % The GUI is no longer waiting, just close it
            delete(handles.figure1);
        end
    case 'No'
        return
end


function [ok, currMap] = get_shapefileParams(handles, newmapname)

currMap.mapname = newmapname;
currMap.info = [];
currMap.field = [];
if handles.numMaps >= 1
    blockUtmZone = true;
    currMap.utmzone = handles.MB_state.data.(handles.mapType).maplist(1).utmzone;
else
    blockUtmZone = false;
    currMap.utmzone = '54 S';
end
currMap.convert2utm = false;
currMap.include = false;
ok = false;
    
try
    currMap.info = shapeinfo(currMap.mapname);
catch ME
    h = warndlg(sprintf('Couldn''t read the specified shapefile %s', currMap.mapname), 'Shapefile data error');
    uiwait(h);
    return;
end

% Extract attribute names into a 2 x m cell. The first row contains
% attribute names. The second row contains datatypes.
attributes = struct2cell(currMap.info.Attributes);
if isempty(attributes)
    h = warndlg(sprintf('The specified shapefile %s doesn''t appear to contain any attribute fields.', currMap.mapname), 'Shapefile data error');
    uiwait(h);
    return;
end

% Find which shapefile fields are character strings, and therefore
% possible map labels
iChar = find(strcmp(attributes(2,:),'char'));
if isempty(iChar)
    % If nothing, then skip
    h = warndlg(sprintf('The specified shapefile %s doesn''t appear to contain any character-based map symbol fields.', currMap.mapname), 'Shapefile data error');
    uiwait(h);
    return;
end

% if length(iChar) == 1
%     % If only 1, then use it
%     currShapefileFieldname = attributes(1,iChar);
% %     writeLog('    %s is the only available string attribute. Will load it.\n', char(currShapefileFieldname));
% else
%     % If more than 1 then prompt user to choose.
% %     currShapefileFieldname = userInput_getShapefileAttribute(attributes, iChar);
%     currShapefileFieldname = [];
% end

% Check if coordinates are UTM (ie., large numbers)
maxLon = max(abs(currMap.info.BoundingBox(:,1)));
maxLat = max(abs(currMap.info.BoundingBox(:,2)));
if maxLon > 180.0 && maxLat > 90.0,
    % Shapefile is UTMs
    shapeIsLatLongs = false;
%     boundingBox = meshBoundingBoxUTMs;
else
    % Shapefile is Lat/Longs
    shapeIsLatLongs = true;
    currMap.convert2utm = true;
%     boundingBox = meshBoundingBoxLatLongs;
end

currMap.include = true;
[ok, currMap] = dialogBox_shapefile(currMap, shapeIsLatLongs, iChar, attributes, handles.doOutcrop, blockUtmZone);
% if ~ok
%     return;
% end


% % =========================================================================
% % DETERMINE MESH BOUNDING BOX
% % -------------------------
% % Calculate the mesh boundary in lats and longs
% meshBoxX = [min(mesh.edgesX); max(mesh.edgesX); max(mesh.edgesX); min(mesh.edgesX); min(mesh.edgesX)];
% meshBoxY = [max(mesh.edgesY); max(mesh.edgesY); min(mesh.edgesY); min(mesh.edgesY); max(mesh.edgesY)];
% utmZone = repmat(mapData.utmZoneID,length(meshBoxX),1);
% [meshBoxLat, meshBoxLon] = utm2deg(meshBoxX,meshBoxY,utmZone);
% 
% % Mesh bounding box
% meshBoundingBoxUTMs = [min(meshBoxX), min(meshBoxY); max(meshBoxX), max(meshBoxY)];
% meshBoundingBoxLatLongs = [min(meshBoxLon), min(meshBoxLat); max(meshBoxLon), max(meshBoxLat)];
% 
% writeLog('     Extracting attribute field: %s\n', char(currShapefileFieldname));
% 
% 
% 
% ok = true;



function edit8_Callback(hObject, eventdata, handles)
% hObject    handle to edit8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit8 as text
%        str2double(get(hObject,'String')) returns contents of edit8 as a double


% --- Executes during object creation, after setting all properties.
function edit8_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in pushbutton11.
function pushbutton11_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton11 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in radiobutton13.
function radiobutton13_Callback(hObject, eventdata, handles)
% hObject    handle to radiobutton13 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of radiobutton13


% --- Executes on button press in checkbox3.
function checkbox3_Callback(hObject, eventdata, handles)
% hObject    handle to checkbox3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of checkbox3


% --- Executes during object creation, after setting all properties.
function figure1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

width = [592, 524];   
fig = gcbo;
old_units = get(fig,'Units');
set(fig,'Units','pixels');
figpos = get(fig,'Position');
figpos(3:4) = width;
set(fig,'Position',figpos);
set(fig,'Units',old_units);
movegui('center');
