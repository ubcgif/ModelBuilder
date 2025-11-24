function varargout = dialogBox_surfaceSamples(varargin)
% DIALOGBOX_SURFACESAMPLES MATLAB code for dialogBox_surfaceSamples.fig
%      DIALOGBOX_SURFACESAMPLES, by itself, creates a new DIALOGBOX_SURFACESAMPLES or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_SURFACESAMPLES returns the handle to a new DIALOGBOX_SURFACESAMPLES or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_SURFACESAMPLES('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_SURFACESAMPLES.M with the given input arguments.
%
%      DIALOGBOX_SURFACESAMPLES('Property','Value',...) creates a new DIALOGBOX_SURFACESAMPLES or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_surfaceSamples_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_surfaceSamples_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_surfaceSamples

% Last Modified by GUIDE v2.5 10-Jun-2011 12:26:44

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_surfaceSamples_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_surfaceSamples_OutputFcn, ...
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


% --- Executes just before dialogBox_surfaceSamples is made visible.
function dialogBox_surfaceSamples_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_surfaceSamples (see VARARGIN)

handles.ok = true;
handles.MB_state = varargin{1};

set(handles.surfSampFile_edit, 'String', handles.MB_state.data.surfSamps.filename);
set(handles.forceTopo_checkbox, 'Value', handles.MB_state.data.surfSamps.doForceToTopo);
handles.topoNames = [{handles.MB_state.topo.models(1:handles.MB_state.topo.num).name}'; 'Load a new topography model...'];
set(handles.topoModel_popupmenu, 'String', handles.topoNames);
set(handles.topoModel_popupmenu, 'Value', handles.MB_state.data.surfSamps.topoModelIndex);

% if MB_state.topo.num > 0
%     set(handles.newTopoModelFile_edit, 'String', MB_state.topo.models(MB_state.data.surfSamps.topoModelIndex).filename);
%     set(handles.newTopoModelNDV_edit, 'String', MB_state.topo.models(MB_state.data.surfSamps.topoModelIndex).NDV);
%     set(handles.newTopoModelName_edit, 'String', MB_state.topo.models(MB_state.data.surfSamps.topoModelIndex).name);
% else
%     set(handles.newTopoModelFile_edit, 'String', '');
%     set(handles.newTopoModelNDV_edit, 'String', '-100000');
%     set(handles.newTopoModelName_edit, 'String', 'Ground surface');
% end

% Update handles structure
guidata(hObject, handles);

if ~get(handles.forceTopo_checkbox, 'Value')
    set(handles.topoModel_text, 'Enable', 'off');
    set(handles.topoModel_popupmenu, 'Enable', 'off');
    switch_section('newTopo', false, hObject, handles);
end

% if MB_state.topo.num > 0 && MB_state.data.surfSamps.topoModelIndex <= MB_state.topo.num
%     switch_section('newTopo', false, hObject, handles);
% end
topoModel_popupmenu_Callback(handles.topoModel_popupmenu, eventdata, handles);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_surfaceSamples wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_surfaceSamples_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on button press in surfSampBrowse_pushbutton.
function surfSampBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to surfSampBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.surfSampFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Surface sample text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.surfSampFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function surfSampFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to surfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of surfSampFile_edit as text
%        str2double(get(hObject,'String')) returns contents of surfSampFile_edit as a double


% --- Executes during object creation, after setting all properties.
function surfSampFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to surfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in checkbox2.
function checkbox2_Callback(hObject, eventdata, handles)
% hObject    handle to checkbox2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of checkbox2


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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Surface sample text file',defaultPath);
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
    set(handles.newTopoModelName_edit, 'String', 'Ground surface');
    switch_section('newTopo', true, hObject, handles);
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function topoModel_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to topoModel_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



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


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Checks here!
handles.MB_state.data.surfSamps.filename = get(handles.surfSampFile_edit, 'String');
if exist(handles.MB_state.data.surfSamps.filename, 'file') ~= 2
    h = warndlg('Specified surface sample file does not exist.', 'Input error');
    uiwait(h);
    surfSampBrowse_pushbutton_Callback(hObject, eventdata, handles);
    return
end

handles.MB_state.data.surfSamps.doForceToTopo = logical(get(handles.forceTopo_checkbox, 'Value'));
if handles.MB_state.data.surfSamps.doForceToTopo,
    handles.MB_state.data.surfSamps.topoModelIndex = get(handles.topoModel_popupmenu, 'Value');
    if handles.MB_state.data.surfSamps.topoModelIndex > handles.MB_state.topo.num,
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
end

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


% --- Executes on button press in forceTopo_checkbox.
function forceTopo_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to forceTopo_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of forceTopo_checkbox
if get(hObject,'Value')
    set(handles.topoModel_text, 'Enable', 'on');
    set(handles.topoModel_popupmenu, 'Enable', 'on');
    switch_section('newTopo', true, hObject, handles);
else
    set(handles.topoModel_text, 'Enable', 'off');
    set(handles.topoModel_popupmenu, 'Enable', 'off');
    switch_section('newTopo', false, hObject, handles);
end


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
