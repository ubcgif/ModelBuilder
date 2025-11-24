function varargout = dialogBox_main(varargin)
% DIALOGBOX_MAIN MATLAB code for dialogBox_main.fig
%      DIALOGBOX_MAIN, by itself, creates a new DIALOGBOX_MAIN or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_MAIN returns the handle to a new DIALOGBOX_MAIN or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_MAIN('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_MAIN.M with the given input arguments.
%
%      DIALOGBOX_MAIN('Property','Value',...) creates a new DIALOGBOX_MAIN or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_main_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_main_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_main

% Last Modified by GUIDE v2.5 22-Feb-2012 14:51:48

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_main_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_main_OutputFcn, ...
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


% --- Executes just before dialogBox_main is made visible.
function dialogBox_main_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_main (see VARARGIN)

handles.ok = true;
handles.MB_state.main = varargin{1};
handles.lengthScaleWarning = [];
EXPIRY_DATE = varargin{2};

set(handles.expiryDate_text, 'String', sprintf('This license expires on: %s', datestr(EXPIRY_DATE, 1)));

% This code is awkward, but works.
% We want to use the session file status from the options file, but if we
% are using a session file we want some of the settings from the options
% file and some from the settings file.
% This sets the GUI session state from the options file, then updates
% MB_state from the session file if needed. But then replaces the session
% file session state with the otpions file session state.
set(handles.session_checkbox, 'Value', handles.MB_state.main.useSessionfile);
set(handles.sessionFile_edit, 'String', handles.MB_state.main.sessionfile);
newSessionState.use = handles.MB_state.main.useSessionfile;
newSessionState.file = handles.MB_state.main.sessionfile;
switch_section('session', false, hObject, handles);
handles = guidata(hObject);

handles = getSessionFileOptions(hObject, handles, true);

handles.MB_state.main.useSessionfile = newSessionState.use;
handles.MB_state.main.sessionfile = newSessionState.file;
set(handles.session_checkbox, 'Value', handles.MB_state.main.useSessionfile);
set(handles.sessionFile_edit, 'String', handles.MB_state.main.sessionfile);

% The following options get set regardless of whether a session file is being used
% ot not
if strcmp(handles.MB_state.main.type, 'voxi')
    switch_section('voxi', true, hObject, handles);
else
    switch_section('voxi', false, hObject, handles);
end

set(handles.crop_checkbox, 'Value', handles.MB_state.main.advanced.doCrop);
set(handles.buffers_checkbox, 'Value', handles.MB_state.main.advanced.doBuffers);
set(handles.antiDepth_checkbox, 'Value', handles.MB_state.main.advanced.depthCompensation);
set(handles.lengthScales_checkbox, 'Value', handles.MB_state.main.advanced.lengthScaleCompensation);
set(handles.applyLengthScales_checkbox, 'Value', handles.MB_state.main.advanced.applyLengthScales);
set(handles.normaliseWeights_checkbox, 'Value', handles.MB_state.main.advanced.normaliseWeights);

% Validate logic
switch_section('lengthScales', max(get(handles.lengthScales_checkbox, 'Value'), get(handles.applyLengthScales_checkbox, 'Value')), hObject, handles);
if strcmp(handles.MB_state.main.type, 'ubc') && handles.MB_state.main.modelTypes.weights
    switch_section('smoothnessOptions', true, hObject, handles);
else
    switch_section('smoothnessOptions', true, hObject, handles);
end    

% Update handles structure
guidata(hObject, handles);

if handles.MB_state.main.useSessionfile
    switch_section('session', true, hObject, handles);
else
    switch_section('session', false, hObject, handles);
end

% UIWAIT makes dialogBox_main wait for user response (see UIRESUME)
uiwait(handles.figure1);


function handles = refresh_dialogBox_main(hObject, handles)

setappdata(handles.figure1,'MB_state_main',handles.MB_state.main);

set(handles.meshFilePath_text, 'String', handles.MB_state.main.meshfile);

set(handles.data_surfSamp_checkbox, 'Enable', 'on');
set(handles.data_surfSamp_checkbox, 'Value', handles.MB_state.main.dataTypes.surfSamp);
set(handles.surfSampWs_edit, 'String', handles.MB_state.main.dataTypes.surfSampWs);
if handles.MB_state.main.dataTypes.surfSamp
    set(handles.surfSampWs_edit, 'Enable', 'on');
else
    set(handles.surfSampWs_edit, 'Enable', 'off');
end

set(handles.data_drillProps_checkbox, 'Enable', 'on');
set(handles.data_drillProps_checkbox, 'Value', handles.MB_state.main.dataTypes.drillProps);
set(handles.drillPropsWs_edit, 'String', handles.MB_state.main.dataTypes.drillPropsWs);
if handles.MB_state.main.dataTypes.drillProps
    set(handles.drillPropsWs_edit, 'Enable', 'on');
else
    set(handles.drillPropsWs_edit, 'Enable', 'off');
end

set(handles.data_drillGeol_checkbox, 'Enable', 'on');
set(handles.data_drillGeol_checkbox, 'Value', handles.MB_state.main.dataTypes.drillGeol);
set(handles.drillGeolWs_edit, 'String', handles.MB_state.main.dataTypes.drillGeolWs);
if handles.MB_state.main.dataTypes.drillGeol
    set(handles.drillGeolWs_edit, 'Enable', 'on');
else
    set(handles.drillGeolWs_edit, 'Enable', 'off');
end

set(handles.data_outcrop_checkbox, 'Enable', 'on');
set(handles.data_outcrop_checkbox, 'Value', handles.MB_state.main.dataTypes.outcrop);
set(handles.outcropWs_edit, 'String', handles.MB_state.main.dataTypes.outcropWs);
if handles.MB_state.main.dataTypes.outcrop
    set(handles.outcropWs_edit, 'Enable', 'on');
else
    set(handles.outcropWs_edit, 'Enable', 'off');
end

set(handles.data_basement_checkbox, 'Enable', 'on');
set(handles.data_basement_checkbox, 'Value', handles.MB_state.main.dataTypes.basement);
set(handles.basementWs_edit, 'String', handles.MB_state.main.dataTypes.basementWs);
if handles.MB_state.main.dataTypes.basement
    set(handles.basementWs_edit, 'Enable', 'on');
else
    set(handles.basementWs_edit, 'Enable', 'off');
end

set(handles.data_xsection_checkbox, 'Value', 0);
set(handles.data_xsection_checkbox, 'Enable', 'off');
set(handles.xsectionWs_edit, 'Enable', 'off');
% set(handles.data_xsection_checkbox, 'Value', handles.MB_state.main.dataTypes.xsection);
set(handles.xsectionWs_edit, 'String', handles.MB_state.main.dataTypes.xsectionWs);
% if handles.MB_state.main.dataTypes.xsection
%     set(handles.xsectionWs_edit, 'Enable', 'on');
% else
%     set(handles.xsectionWs_edit, 'Enable', 'off');
% end

set(handles.data_geol3D_checkbox, 'Enable', 'on');
set(handles.data_geol3D_checkbox, 'Value', handles.MB_state.main.dataTypes.geol3D);

set(handles.data_domain3D_checkbox, 'Enable', 'on');
set(handles.data_domain3D_checkbox, 'Value', handles.MB_state.main.dataTypes.domain3D);

set(handles.refModel_checkbox, 'Value', handles.MB_state.main.modelTypes.ref);
set(handles.bounds_checkbox, 'Value', handles.MB_state.main.modelTypes.bounds);
set(handles.smoothWeights_checkbox, 'Value', handles.MB_state.main.modelTypes.weights);

set(handles.property_text, 'Enable', 'on');
set(handles.property_popupmenu, 'Enable', 'on');
set(handles.property_popupmenu, 'String', handles.MB_state.main.property.namesList);
set(handles.property_popupmenu, 'Value', handles.MB_state.main.property.index);
% setappdata(handles.defaultProps_pushbutton,'property_state',handles.MB_state.main.property);

set(handles.defaultProps_pushbutton, 'Enable', 'on');
set(handles.outputs_text, 'Enable', 'on');
set(handles.bounds_checkbox, 'Enable', 'on');
set(handles.smoothWeights_checkbox, 'Enable', 'on');

if strcmp(handles.MB_state.main.type, 'voxi')
    switch_section('voxi', true, hObject, handles);
else
    switch_section('voxi', false, hObject, handles);
end

% Choose default command line output for dialogBox_main
handles.flags.boundsStateChange = false;
handles.flags.propStateChange = false;

% Update handles structure
guidata(hObject, handles);

property_popupmenu_Callback(handles.property_popupmenu, [], handles);





% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_main_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state.main;
varargout{3} = handles.lengthScaleWarning;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on selection change in property_popupmenu.
function property_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to property_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns property_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from property_popupmenu
handles.flags.propStateChange = true;

contents = cellstr(get(hObject,'String'));
if strcmp(contents{get(hObject,'Value')}, 'Chargeability')
    % Chargeability
    set(handles.bounds_checkbox, 'Value', 0);
    set(handles.bounds_checkbox, 'Enable', 'off');
    set(handles.antiDepth_checkbox, 'Value', 0);
    set(handles.antiDepth_checkbox, 'Enable', 'off');
    set(handles.smoothWeights_checkbox, 'Value', 1);
else
    set(handles.bounds_checkbox, 'Enable', 'on');
    set(handles.antiDepth_checkbox, 'Enable', 'on');
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function property_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to property_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in bounds_checkbox.
function bounds_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to bounds_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of bounds_checkbox
handles.flags.boundsStateChange = true;

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in smoothWeights_checkbox.
function smoothWeights_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to smoothWeights_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of smoothWeights_checkbox
switch_section('smoothnessOptions', get(hObject,'Value'), hObject, handles)    


% --- Executes on button press in data_surfSamp_checkbox.
function data_surfSamp_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_surfSamp_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_surfSamp_checkbox
if get(hObject,'Value')
    set(handles.surfSampWs_edit, 'Enable', 'on');
else
    set(handles.surfSampWs_edit, 'Enable', 'off');
end

% --- Executes on button press in data_drillProps_checkbox.
function data_drillProps_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_drillProps_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_drillProps_checkbox
if get(hObject,'Value')
    set(handles.drillPropsWs_edit, 'Enable', 'on');
else
    set(handles.drillPropsWs_edit, 'Enable', 'off');
end


% --- Executes on button press in data_drillGeol_checkbox.
function data_drillGeol_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_drillGeol_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_drillGeol_checkbox
if get(hObject,'Value')
    set(handles.drillGeolWs_edit, 'Enable', 'on');
else
    set(handles.drillGeolWs_edit, 'Enable', 'off');
end


% --- Executes on button press in data_outcrop_checkbox.
function data_outcrop_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_outcrop_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_outcrop_checkbox
if get(hObject,'Value')
    set(handles.outcropWs_edit, 'Enable', 'on');
else
    set(handles.outcropWs_edit, 'Enable', 'off');
end


% --- Executes on button press in data_basement_checkbox.
function data_basement_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_basement_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_basement_checkbox
if get(hObject,'Value')
    set(handles.basementWs_edit, 'Enable', 'on');
else
    set(handles.basementWs_edit, 'Enable', 'off');
end


% --- Executes on button press in data_xsection_checkbox.
function data_xsection_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_xsection_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_xsection_checkbox
if get(hObject,'Value')
    set(handles.xsectionWs_edit, 'Enable', 'on');
else
    set(handles.xsectionWs_edit, 'Enable', 'off');
end


% --- Executes on button press in data_geol3D_checkbox.
function data_geol3D_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_geol3D_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_geol3D_checkbox


% --- Executes on button press in data_domain3D_checkbox.
function data_domain3D_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to data_domain3D_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of data_domain3D_checkbox



function meshFilePath_text_Callback(hObject, eventdata, handles)
% hObject    handle to meshFilePath_text (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of meshFilePath_text as text
%        str2double(get(hObject,'String')) returns contents of meshFilePath_text as a double

set(handles.meshFilePath_text,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function meshFilePath_text_CreateFcn(hObject, eventdata, handles)
% hObject    handle to meshFilePath_text (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in meshFileBrowse.
function meshFileBrowse_Callback(hObject, eventdata, handles)
% hObject    handle to meshFileBrowse (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.meshFilePath_text,'String');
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
        
[filename, pathname] = uigetfile('*.msh', 'Choose a UBC-GIF format mesh file to load',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.meshFilePath_text,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function description_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to description_edit (see GCBO)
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

handles.MB_state.main.useSessionfile = get(handles.session_checkbox, 'Value');
if handles.MB_state.main.useSessionfile
    handles.MB_state.main.sessionfile = get(handles.sessionFile_edit, 'String');
    if exist(handles.MB_state.main.sessionfile, 'file') ~= 2
        h = warndlg('Specified session file does not exist.', 'Input error');
        uiwait(h);
        sessionBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    end
end
    
if handles.flags.boundsStateChange || handles.flags.propStateChange
    h = warndlg('It would be best if you checked the default property values.', 'Input error');
    uiwait(h);
    defaultProps_pushbutton_Callback(hObject, eventdata, handles);
    return;
end
    
handles.MB_state.main.meshfile = get(handles.meshFilePath_text, 'String');
if exist(handles.MB_state.main.meshfile, 'file') ~= 2
    h = warndlg('Specified mesh file does not exist.', 'Input error');
    uiwait(h);
    meshFileBrowse_Callback(hObject, eventdata, handles);
    return
end


handles.MB_state.main.dataTypes.surfSamp = get(handles.data_surfSamp_checkbox, 'Value');
if get(handles.data_surfSamp_checkbox, 'Value')
    ws = str2double(get(handles.surfSampWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.surfSampWs = get(handles.surfSampWs_edit, 'String');
    else
        h = warndlg('Surface sample reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end
    
handles.MB_state.main.dataTypes.drillProps = get(handles.data_drillProps_checkbox, 'Value');
if get(handles.data_drillProps_checkbox, 'Value')
    ws = str2double(get(handles.drillPropsWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.drillPropsWs = get(handles.drillPropsWs_edit, 'String');
    else
        h = warndlg('Drilling measurements reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end

handles.MB_state.main.dataTypes.drillGeol = get(handles.data_drillGeol_checkbox, 'Value');
if get(handles.data_drillGeol_checkbox, 'Value')
    ws = str2double(get(handles.drillGeolWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.drillGeolWs = get(handles.drillGeolWs_edit, 'String');
    else
        h = warndlg('Drilling geology logs reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end

handles.MB_state.main.dataTypes.outcrop = get(handles.data_outcrop_checkbox, 'Value');
if get(handles.data_outcrop_checkbox, 'Value')
    ws = str2double(get(handles.outcropWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.outcropWs = get(handles.outcropWs_edit, 'String');
    else
        h = warndlg('Outcrop map reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end

handles.MB_state.main.dataTypes.basement = get(handles.data_basement_checkbox, 'Value');
if get(handles.data_basement_checkbox, 'Value')
    ws = str2double(get(handles.basementWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.basementWs = get(handles.basementWs_edit, 'String');
    else
        h = warndlg('Basement map reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end

handles.MB_state.main.dataTypes.xsection = get(handles.data_xsection_checkbox, 'Value');
if get(handles.data_xsection_checkbox, 'Value')
    ws = str2double(get(handles.xsectionWs_edit, 'String'));
    if isfinite(ws) && ws >= 1.0
        handles.MB_state.main.dataTypes.xsectionWs = get(handles.xsectionWs_edit, 'String');
    else
        h = warndlg('Cross section reliability weight must be >= 1.0.', 'Input error');
        uiwait(h);
        return
    end
end

handles.MB_state.main.dataTypes.geol3D = get(handles.data_geol3D_checkbox, 'Value');
handles.MB_state.main.dataTypes.domain3D = get(handles.data_domain3D_checkbox, 'Value');

if get(handles.voxi_radiobutton, 'Value')
    handles.MB_state.main.type = 'voxi';
else
    handles.MB_state.main.type = 'ubc';
end

handles.MB_state.main.property.index = get(handles.property_popupmenu, 'Value');
handles.MB_state.main.modelTypes.ref = get(handles.refModel_checkbox, 'Value');
handles.MB_state.main.modelTypes.bounds = get(handles.bounds_checkbox, 'Value');
handles.MB_state.main.modelTypes.weights = get(handles.smoothWeights_checkbox, 'Value');

if strcmp(handles.MB_state.main.type, 'voxi') && handles.MB_state.main.property.index == 4
    h = warndlg('Chargeability constraints are not currently supported for building Geosoft VOXI constraints.', 'Input error');
    uiwait(h);
    return;
end
if strcmp(handles.MB_state.main.type, 'ubc') && handles.MB_state.main.property.index == 3
    h = warndlg('Magnetic vector constraints are not currently supported for building UBC-GIF constraints.', 'Input error');
    uiwait(h);
    return;
end

if strcmp(handles.MB_state.main.type, 'voxi') && handles.MB_state.main.modelTypes.weights
    h = warndlg('Smoothness weights are currently not supported when building Geosoft VOXI constraints. They will be disabled.', 'Input error');
    uiwait(h);
    handles.MB_state.main.modelTypes.weights = false;
end

if ~handles.MB_state.main.modelTypes.weights && handles.MB_state.main.property.index == 4
    button = questdlg('The use of smoothness weights is recommended for chargeability models to prevent accumulation of high chargeability material near surface. Do you wish to continue anyway?', 'Input warning', 'Continue', 'Cancel', 'Cancel');
    if strcmp(button, 'Cancel')
        return;
    end
end

handles.MB_state.main.advanced.doCrop = logical(get(handles.crop_checkbox, 'Value'));
handles.MB_state.main.advanced.doBuffers = logical(get(handles.buffers_checkbox, 'Value'));
handles.MB_state.main.advanced.depthCompensation = logical(get(handles.antiDepth_checkbox, 'Value'));
handles.MB_state.main.advanced.lengthScaleCompensation = logical(get(handles.lengthScales_checkbox, 'Value'));
if strcmp(handles.MB_state.main.type, 'ubc') && handles.MB_state.main.modelTypes.weights
    handles.MB_state.main.advanced.applyLengthScales = logical(get(handles.applyLengthScales_checkbox, 'Value'));
    handles.MB_state.main.advanced.normaliseWeights = logical(get(handles.normaliseWeights_checkbox, 'Value'));
end
if ~(handles.MB_state.main.dataTypes.surfSamp || handles.MB_state.main.dataTypes.drillProps || handles.MB_state.main.dataTypes.drillGeol || ...
        handles.MB_state.main.dataTypes.outcrop || handles.MB_state.main.dataTypes.basement || handles.MB_state.main.dataTypes.xsection || ...
        handles.MB_state.main.dataTypes.geol3D || handles.MB_state.main.dataTypes.domain3D)
    if ~handles.MB_state.main.advanced.depthCompensation
        h = warndlg('No input data formats were selected so there''s nothing to do.', 'Input error');
        uiwait(h);
        return
    else
        button = questdlg('Do you wish to make an empty model with hybrid depth/distance weights?', 'Hybrid weights model only?','Yes','No','Yes');
        if strcmpi(button,'No')
            return
        end
    end        
end

if handles.MB_state.main.advanced.lengthScaleCompensation || handles.MB_state.main.advanced.applyLengthScales
    mesh = readUbcMesh(handles.MB_state.main.meshfile);
    min_Lx = min(mesh.widthsX);
    min_Ly = min(mesh.widthsY);
    min_Lz = min(mesh.widthsZ);
    if strcmp(handles.MB_state.main.type, 'voxi')
        param = str2double(get(handles.paramWeight_edit, 'String'));
        if isfinite(param) && param > 0.0
            handles.MB_state.main.weights.voxi.param = get(handles.paramWeight_edit, 'String');
        else
            h = warndlg('Parameter weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end

        dx = str2double(get(handles.dx_edit, 'String'));
        if isfinite(dx) && dx > 0.0
            handles.MB_state.main.weights.voxi.dx = get(handles.dx_edit, 'String');
        else
            h = warndlg('EW gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if sqrt(dx/param) < min_Lx
            button = questdlg(sprintf('The specified parameter weight and EW gradient weight define a length scale of %.1f m which is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', sqrt(dx/param), min_Lx), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end

        dy = str2double(get(handles.dy_edit, 'String'));
        if isfinite(dy) && dy > 0.0
            handles.MB_state.main.weights.voxi.dy = get(handles.dy_edit, 'String');
        else
            h = warndlg('NS gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if sqrt(dy/param) < min_Ly
            button = questdlg(sprintf('The specified parameter weight and NS gradient weight define a length scale of %.1f m which is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', sqrt(dy/param), min_Ly), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end

        dz = str2double(get(handles.dz_edit, 'String'));
        if isfinite(dz) && dz > 0.0
            handles.MB_state.main.weights.voxi.dz = get(handles.dz_edit, 'String');
        else
            h = warndlg('Vertical gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if sqrt(dz/param) < min_Lz
            button = questdlg(sprintf('The specified parameter weight and vertical gradient weight define a length scale of %.1f m which is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', sqrt(dz/param), min_Lz), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end
        
        if ~handles.MB_state.main.advanced.applyLengthScales
            handles.lengthScaleWarning = {'You have specified length scales of:'; ...
                sprintf('Lx = %.2f m', sqrt(dx/param)); ...
                sprintf('Ly = %.2f m', sqrt(dy/param)); ...
                sprintf('Lz = %.2f m', sqrt(dz/param)); ...
                ' '; ...
                'which are equivalent to the following weights:'; ...
                sprintf('Parameter weight = %g', param); ...
                sprintf('EW gradient weight = %g', dx); ...
                sprintf('NS gradient weight = %g', dy); ...
                sprintf('Vertical gradient weight = %g', dz); ...
                ' '; ...
                'Make sure you enter the appropriate values in the inversion settings.'};
            h = helpdlg(handles.lengthScaleWarning,'Reminder');
            uiwait(h);
        end
    else
        dx = str2double(get(handles.dx_edit, 'String'));
        if isfinite(dx) && dx > 0.0
            handles.MB_state.main.weights.ubc.dx = get(handles.dx_edit, 'String');
        else
            h = warndlg('EW gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if dx < min_Lx
            button = questdlg(sprintf('The specified EW length scale (%.1f m) is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', dx, min_Lx), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end

        dy = str2double(get(handles.dy_edit, 'String'));
        if isfinite(dy) && dy > 0.0
            handles.MB_state.main.weights.ubc.dy = get(handles.dy_edit, 'String');
        else
            h = warndlg('NS gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if dy < min_Ly
            button = questdlg(sprintf('The specified NS length scale (%.1f m) is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', dy, min_Ly), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end

        dz = str2double(get(handles.dz_edit, 'String'));
        if isfinite(dz) && dz > 0.0
            handles.MB_state.main.weights.ubc.dz = get(handles.dz_edit, 'String');
        else
            h = warndlg('Vertical gradient weight must be > 0.0.', 'Input error');
            uiwait(h);
            return
        end
        if dz < min_Lz
            button = questdlg(sprintf('The specified vertical length scale (%.1f m) is less than the smallest cell size (%.1f m) and will therefore not influence the model. Are you sure you want to continue?', dz, min_Lz), 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end
        
        if ~handles.MB_state.main.advanced.applyLengthScales
            handles.lengthScaleWarning = {'You have specified length scales of:'; ...
                sprintf('Lx = %.2f m', dx); ...
                sprintf('Ly = %.2f m', dy); ...
                sprintf('Lz = %.2f m', dz); ...
                ' '; ...
                'which are equivalent to the following weights:'; ...
                'alpha S = 0.0001'; ...
                sprintf('alpha X = %g', dx * dx * 0.0001); ...
                sprintf('alpha Y = %g', dy * dy * 0.0001); ...
                sprintf('alpha Z = %g', dz * dz * 0.0001); ...
                ' '; ...
                'Make sure you enter the appropriate values in the inversion settings.'};
            h = helpdlg(handles.lengthScaleWarning,'Reminder');
            uiwait(h);
        end
    end
end

if strcmp(handles.MB_state.main.type, 'ubc') && handles.MB_state.main.modelTypes.weights
    if handles.MB_state.main.dataTypes.domain3D && ~handles.MB_state.main.advanced.applyLengthScales
        button = questdlg('You have chosen to include a 3D domain model, but you have not selected to use smoothness weights to define length scales. As a result any length scales you define in the 3D domain model will be ignored. Are you sure you want to continue?', 'Input warning', 'Continue', 'Cancel', 'Cancel');
        if strcmp(button,'Cancel'),
            return
        end
    elseif ~handles.MB_state.main.dataTypes.domain3D && handles.MB_state.main.advanced.applyLengthScales
        if strcmp(handles.MB_state.main.type, 'voxi')
            LS_string = sprintf('Lx = %.1f m, Ly = %.1f m, Lz = %.1f m', sqrt(dx/param), sqrt(dy/param), sqrt(dz/param));
        else
            LS_string = sprintf('Lx = %.1f m, Ly = %.1f m, Lz = %.1f m', dx, dy, dz);
        end            
        button = questdlg(sprintf('You have not chosen to include a 3D domain model, but you have selected to use smoothness weights to define length scales. As a result your model will only have uniform length scales applied (%s) and you will need to set all scalar weights to 1 in the inversion code. Are you sure you want to continue?', LS_string), 'Input warning', 'Continue', 'Cancel', 'Cancel');
        if strcmp(button,'Cancel'),
            return
        end
    elseif handles.MB_state.main.advanced.applyLengthScales
        if strcmp(handles.MB_state.main.type, 'voxi')
            h = helpdlg('You have chosen to apply length scales using weighting functions. Therefore you do not want to the inversion code to use any length scales and so you must set all scalar weights to one in the inversion input, e.g., parameter weight, EW, NS, and vertical weights.', 'Reminder');
        else
            h = helpdlg('You have chosen to apply length scales using weighting functions. Therefore you do not want to the inversion code to use any length scales and so you must set all scalar weights to one in the inversion input, e.g., all the alpha weights.', 'Reminder');
        end            
        uiwait(h);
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


% --- Executes on button press in defaultProps_pushbutton.
function defaultProps_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to defaultProps_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

doBounds = logical(get(handles.bounds_checkbox,'Value'));
handles.MB_state.main.property.index = get(handles.property_popupmenu,'Value');
[ok, handles.MB_state.main.property] = dialogBox_defProps(handles.MB_state.main.property, doBounds);

if ok
    handles.flags.boundsStateChange = false;
    handles.flags.propStateChange = false;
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


% --- Executes when selected object is changed in uipanel6.
function uipanel6_SelectionChangeFcn(hObject, eventdata, handles)
% hObject    handle to the selected object in uipanel6 
% eventdata  structure with the following fields (see UIBUTTONGROUP)
%	EventName: string 'SelectionChanged' (read only)
%	OldValue: handle of the previously selected object or empty if none was selected
%	NewValue: handle of the currently selected object
% handles    structure with handles and user data (see GUIDATA)

switch_section('voxi', get(handles.voxi_radiobutton,'Value'), hObject, handles)

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in refModel_checkbox.
function refModel_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to refModel_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of refModel_checkbox


% --- Executes on button press in crop_checkbox.
function crop_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to crop_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of crop_checkbox


% --- Executes on button press in buffers_checkbox.
function buffers_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to buffers_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of buffers_checkbox


% --- Executes on button press in antiDepth_checkbox.
function antiDepth_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to antiDepth_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of antiDepth_checkbox


% --- Executes on button press in lengthScales_checkbox.
function lengthScales_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to lengthScales_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of lengthScales_checkbox
if get(hObject,'Value')
    switch_section('lengthScales', true, hObject, handles);
elseif ~get(handles.applyLengthScales_checkbox, 'Value')
    switch_section('lengthScales', false, hObject, handles);
end


function surfSampWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to surfSampWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of surfSampWs_edit as text
%        str2double(get(hObject,'String')) returns contents of surfSampWs_edit as a double


% --- Executes during object creation, after setting all properties.
function surfSampWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to surfSampWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function drillPropsWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillPropsWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillPropsWs_edit as text
%        str2double(get(hObject,'String')) returns contents of drillPropsWs_edit as a double


% --- Executes during object creation, after setting all properties.
function drillPropsWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillPropsWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function drillGeolWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillGeolWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillGeolWs_edit as text
%        str2double(get(hObject,'String')) returns contents of drillGeolWs_edit as a double


% --- Executes during object creation, after setting all properties.
function drillGeolWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillGeolWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function outcropWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to outcropWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of outcropWs_edit as text
%        str2double(get(hObject,'String')) returns contents of outcropWs_edit as a double


% --- Executes during object creation, after setting all properties.
function outcropWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to outcropWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function basementWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to basementWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of basementWs_edit as text
%        str2double(get(hObject,'String')) returns contents of basementWs_edit as a double


% --- Executes during object creation, after setting all properties.
function basementWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to basementWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function xsectionWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to xsectionWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of xsectionWs_edit as text
%        str2double(get(hObject,'String')) returns contents of xsectionWs_edit as a double


% --- Executes during object creation, after setting all properties.
function xsectionWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to xsectionWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function geol3DWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to geol3DWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of geol3DWs_edit as text
%        str2double(get(hObject,'String')) returns contents of geol3DWs_edit as a double


% --- Executes during object creation, after setting all properties.
function geol3DWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to geol3DWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function domain3DWs_edit_Callback(hObject, eventdata, handles)
% hObject    handle to domain3DWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of domain3DWs_edit as text
%        str2double(get(hObject,'String')) returns contents of domain3DWs_edit as a double


% --- Executes during object creation, after setting all properties.
function domain3DWs_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to domain3DWs_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function paramWeight_edit_Callback(hObject, eventdata, handles)
% hObject    handle to paramWeight_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of paramWeight_edit as text
%        str2double(get(hObject,'String')) returns contents of paramWeight_edit as a double


% --- Executes during object creation, after setting all properties.
function paramWeight_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to paramWeight_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function dx_edit_Callback(hObject, eventdata, handles)
% hObject    handle to dx_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of dx_edit as text
%        str2double(get(hObject,'String')) returns contents of dx_edit as a double


% --- Executes during object creation, after setting all properties.
function dx_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to dx_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function dy_edit_Callback(hObject, eventdata, handles)
% hObject    handle to dy_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of dy_edit as text
%        str2double(get(hObject,'String')) returns contents of dy_edit as a double


% --- Executes during object creation, after setting all properties.
function dy_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to dy_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function dz_edit_Callback(hObject, eventdata, handles)
% hObject    handle to dz_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of dz_edit as text
%        str2double(get(hObject,'String')) returns contents of dz_edit as a double


% --- Executes during object creation, after setting all properties.
function dz_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to dz_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


function handles = switch_section(sectionName, turnOn, hObject, handles)

switch sectionName
    case 'voxi'
        if turnOn
            set(handles.voxi_radiobutton, 'Value', 1);
            set(handles.smoothWeights_checkbox, 'Value', 0);
            set(handles.smoothWeights_checkbox, 'Enable', 'off');
            set(handles.paramWeight_text, 'Visible', 'on');
            set(handles.paramWeight_text, 'String', 'Parameter weight');
            set(handles.paramWeight_edit, 'Visible', 'on');
            set(handles.paramWeight_edit, 'String', handles.MB_state.main.weights.voxi.param);
            set(handles.dx_text, 'String', 'EW gradient weight');
            set(handles.dx_edit, 'String', handles.MB_state.main.weights.voxi.dx);
            set(handles.dy_text, 'String', 'NS gradient weight');
            set(handles.dy_edit, 'String', handles.MB_state.main.weights.voxi.dy);
            set(handles.dz_text, 'String', 'Vert gradient weight');
            set(handles.dz_edit, 'String', handles.MB_state.main.weights.voxi.dz);
            switch_section('lengthScales', get(handles.lengthScales_checkbox, 'Value'), hObject, handles);
            switch_section('smoothnessOptions', false, hObject, handles);
        else
            set(handles.voxi_radiobutton, 'Value', 0);
            set(handles.smoothWeights_checkbox, 'Enable', 'on');
            set(handles.paramWeight_text, 'Enable', 'off');
            set(handles.paramWeight_text, 'Visible', 'off');
            set(handles.paramWeight_edit, 'Enable', 'off');
            set(handles.paramWeight_edit, 'Visible', 'off');
            set(handles.dx_text, 'String', 'EW length scale (m)');
            set(handles.dx_edit, 'String', handles.MB_state.main.weights.ubc.dx);
            set(handles.dy_text, 'String', 'NS length scale (m)');
            set(handles.dy_edit, 'String', handles.MB_state.main.weights.ubc.dy);
            set(handles.dz_text, 'String', 'Vert length scale (m)');
            set(handles.dz_edit, 'String', handles.MB_state.main.weights.ubc.dz);
            switch_section('lengthScales', get(handles.lengthScales_checkbox, 'Value'), hObject, handles);
            switch_section('smoothnessOptions', get(handles.smoothWeights_checkbox, 'Value'), hObject, handles);
        end
    case 'lengthScales'
        if turnOn
            if get(handles.voxi_radiobutton, 'Value');
                set(handles.paramWeight_text, 'Enable', 'on');
                set(handles.paramWeight_edit, 'Enable', 'on');
            end
            set(handles.dx_text, 'Enable', 'on');
            set(handles.dx_edit, 'Enable', 'on');
            set(handles.dy_text, 'Enable', 'on');
            set(handles.dy_edit, 'Enable', 'on');
            set(handles.dz_text, 'Enable', 'on');
            set(handles.dz_edit, 'Enable', 'on');
        else                
            set(handles.paramWeight_text, 'Enable', 'off');
            set(handles.paramWeight_edit, 'Enable', 'off');
            set(handles.dx_text, 'Enable', 'off');
            set(handles.dx_edit, 'Enable', 'off');
            set(handles.dy_text, 'Enable', 'off');
            set(handles.dy_edit, 'Enable', 'off');
            set(handles.dz_text, 'Enable', 'off');
            set(handles.dz_edit, 'Enable', 'off');
        end
    case 'smoothnessOptions'
        if turnOn
            set(handles.applyLengthScales_checkbox, 'Enable', 'on');
            if get(handles.applyLengthScales_checkbox, 'Value');
                set(handles.normaliseWeights_checkbox, 'Enable', 'on');
            end
        else                
            set(handles.applyLengthScales_checkbox, 'Enable', 'off');
            set(handles.applyLengthScales_checkbox, 'Value', false);
            set(handles.normaliseWeights_checkbox, 'Enable', 'off');
            set(handles.normaliseWeights_checkbox, 'Value', false);
        end
    case 'session'
        if turnOn
            set(handles.sessionFile_edit, 'Enable', 'on');
            set(handles.sessionBrowse_pushbutton, 'Enable', 'on');
            set(handles.meshFilePath_text, 'Enable', 'off');
            set(handles.meshFileBrowse, 'Enable', 'off');
            
            set(handles.data_surfSamp_checkbox, 'Enable', 'off');
            set(handles.surfSampWs_edit, 'Enable', 'off');
            set(handles.data_drillProps_checkbox, 'Enable', 'off');
            set(handles.drillPropsWs_edit, 'Enable', 'off');
            set(handles.data_drillGeol_checkbox, 'Enable', 'off');
            set(handles.drillGeolWs_edit, 'Enable', 'off');
            set(handles.data_outcrop_checkbox, 'Enable', 'off');
            set(handles.outcropWs_edit, 'Enable', 'off');
            set(handles.data_basement_checkbox, 'Enable', 'off');
            set(handles.basementWs_edit, 'Enable', 'off');
            set(handles.data_xsection_checkbox, 'Enable', 'off');
            set(handles.xsectionWs_edit, 'Enable', 'off');
            set(handles.data_geol3D_checkbox, 'Enable', 'off');
            set(handles.data_domain3D_checkbox, 'Enable', 'off');
            
            set(handles.property_text, 'Enable', 'off');
            set(handles.property_popupmenu, 'Enable', 'off');
            set(handles.defaultProps_pushbutton, 'Enable', 'off');
            set(handles.outputs_text, 'Enable', 'off');
            set(handles.bounds_checkbox, 'Enable', 'off');
            set(handles.smoothWeights_checkbox, 'Enable', 'off');

            if get(handles.data_domain3D_checkbox, 'value')
                switch_section('lengthScales', false, hObject, handles);
            end
            
%             if(get(handles.data_domain3D_checkbox, 'value'))
%                 set(handles.paramWeight_edit, 'Enable', 'off');
%                 set(handles.paramWeight_text, 'Enable', 'off');
%                 set(handles.dx_edit, 'Enable', 'off');
%                 set(handles.dx_text, 'Enable', 'off');
%                 set(handles.dy_edit, 'Enable', 'off');
%                 set(handles.dy_text, 'Enable', 'off');
%                 set(handles.dz_edit, 'Enable', 'off');
%                 set(handles.dz_text, 'Enable', 'off');
%             end
%             
            handles.flags.propStateChange = false;
            handles.flags.boundsStateChange = false;
        else                
            set(handles.sessionFile_edit, 'Enable', 'off');
            set(handles.sessionBrowse_pushbutton, 'Enable', 'off');
            set(handles.meshFilePath_text, 'Enable', 'on');
            set(handles.meshFileBrowse, 'Enable', 'on');

            switch_section('lengthScales', get(handles.lengthScales_checkbox, 'Value'), hObject, handles);
            
            handles = refresh_dialogBox_main(hObject, handles);            
        end
    otherwise
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in normaliseWeights_checkbox.
function normaliseWeights_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to normaliseWeights_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of normaliseWeights_checkbox


% --- Executes on button press in applyLengthScales_checkbox.
function applyLengthScales_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to applyLengthScales_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of applyLengthScales_checkbox
if get(hObject,'Value')
    set(handles.normaliseWeights_checkbox, 'Enable', 'on');
    set(handles.normaliseWeights_checkbox, 'Value', 1);
    switch_section('lengthScales', true, hObject, handles);
else
    set(handles.normaliseWeights_checkbox, 'Enable', 'off');
    set(handles.normaliseWeights_checkbox, 'Value', 0);
    if ~get(handles.lengthScales_checkbox, 'Value')
        switch_section('lengthScales', false, hObject, handles);
    end
end
    


% --- Executes on button press in sessionBrowse_pushbutton.
function sessionBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to sessionBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.sessionFile_edit,'String');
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
        
[filename, pathname] = uigetfile('*.mat', 'Choose a previous session file to load',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.sessionFile_edit,'String',fullfile(pathname, filename));
end

set(handles.session_checkbox,'Value',true);
handles = switch_section('session', true, hObject, handles);

% Update handles structure
guidata(hObject, handles);

function handles = getSessionFileOptions(hObject, handles, initialise)
useSessionsFile = get(handles.session_checkbox,'Value');
sessionFile = get(handles.sessionFile_edit,'String');
if useSessionsFile && ~isempty(sessionFile) && exist(sessionFile, 'file') == 2
    load(sessionFile, 'MB');
    if ~isempty(fieldnames(MB))
        handles.MB_state = MB.state;
        if ~initialise
            handles = refresh_dialogBox_main(hObject, handles);
        end
    end
end


% --- Executes on button press in session_checkbox.
function session_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to session_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of session_checkbox
if get(hObject,'Value')
    handles = getSessionFileOptions(hObject, handles, false);
    switch_section('session', true, hObject, handles);
else
    switch_section('session', false, hObject, handles);
%     guidata(hObject, handles);
    refresh_dialogBox_main(hObject, handles);
%     handles = guidata(hObject);
end



function sessionFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to sessionFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of sessionFile_edit as text
%        str2double(get(hObject,'String')) returns contents of sessionFile_edit as a double

sessionFile = get(hObject,'String');
if get(handles.session_checkbox, 'Value') && exist(sessionFile_edit, 'file') == 2
    load(sessionFile, 'MB');
    if ~isempty(fieldnames(MB))
        handles.MB_state = MB.state;
        
        guidata(hObject, handles);
        handles = refresh_dialogBox_main(hObject, handles);
        
        switch_section('session', true, hObject, handles);
        refresh_dialogBox_main(hObject, handles);
    end
end


% --- Executes during object creation, after setting all properties.
function sessionFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to sessionFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes during object creation, after setting all properties.
function figure1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

width = [641, 593];   
fig = gcbo;
old_units = get(fig,'Units');
set(fig,'Units','pixels');
figpos = get(fig,'Position');
figpos(3:4) = width;
set(fig,'Position',figpos);
set(fig,'Units',old_units);
movegui('center');


% % --- Executes when figure1 is resized.
% function figure1_ResizeFcn(hObject, eventdata, handles)
% % hObject    handle to figure1 (see GCBO)
% % eventdata  reserved - to be defined in a future version of MATLAB
% % handles    structure with handles and user data (see GUIDATA)
% 
% fig = gcbo;
% old_units = get(fig,'Units');
% set(fig,'Units','pixels');
% figpos = get(fig,'Position')
% set(fig,'Units',old_units);
