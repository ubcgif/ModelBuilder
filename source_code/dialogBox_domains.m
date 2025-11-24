function varargout = dialogBox_domains(varargin)
% DIALOGBOX_DOMAINS MATLAB code for dialogBox_domains.fig
%      DIALOGBOX_DOMAINS, by itself, creates a new DIALOGBOX_DOMAINS or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_DOMAINS returns the handle to a new DIALOGBOX_DOMAINS or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_DOMAINS('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_DOMAINS.M with the given input arguments.
%
%      DIALOGBOX_DOMAINS('Property','Value',...) creates a new DIALOGBOX_DOMAINS or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_domains_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_domains_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_domains

% Last Modified by GUIDE v2.5 15-Jun-2011 15:08:10

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_domains_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_domains_OutputFcn, ...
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


% --- Executes just before dialogBox_domains is made visible.
function dialogBox_domains_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_domains (see VARARGIN)
handles.ok = true;
handles.MB_state = varargin{1};
handles.mesh = varargin{2};
handles.doBounds = varargin{3};
handles.doPaint = varargin{4};

set(handles.domainModelFile_edit, 'String', handles.MB_state.data.domains.modelFilename);
set(handles.domainDefFile_edit, 'String', handles.MB_state.data.domains.defFilename);
set(handles.domainOrientFile_edit, 'String', handles.MB_state.data.domains.orientFilename);
set(handles.doCover_checkbox, 'Value', handles.MB_state.data.domains.doCover);

handles.topoNames = [{handles.MB_state.topo.models(1:handles.MB_state.topo.num).name}'; 'Load a new topography model...'];
set(handles.topoModel_popupmenu, 'String', handles.topoNames);
set(handles.topoModel_popupmenu, 'Value', handles.MB_state.data.domains.cover.topoModelIndex);
if handles.MB_state.topo.num > 0
    set(handles.newTopoModelFile_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.domains.cover.topoModelIndex).filename);
    set(handles.newTopoModelNDV_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.domains.cover.topoModelIndex).NDV);
    set(handles.newTopoModelName_edit, 'String', handles.MB_state.topo.models(handles.MB_state.data.domains.cover.topoModelIndex).name);
else
    set(handles.newTopoModelFile_edit, 'String', '');
    set(handles.newTopoModelNDV_edit, 'String', '-100000');
    set(handles.newTopoModelName_edit, 'String', 'Base of cover surface');
end
set(handles.depth_edit, 'String', handles.MB_state.data.domains.cover.depth);

set(handles.coverRef_edit, 'String', handles.MB_state.data.domains.cover.ref);
set(handles.coverSmall_edit, 'String', handles.MB_state.data.domains.cover.ws);
set(handles.coverLb_edit, 'String', handles.MB_state.data.domains.cover.lb);
set(handles.coverUb_edit, 'String', handles.MB_state.data.domains.cover.ub);
if ~handles.doBounds
    set(handles.coverLb_text, 'Enable', 'off');
    set(handles.coverLb_edit, 'Enable', 'off');
    set(handles.coverUb_text, 'Enable', 'off');
    set(handles.coverUb_edit, 'Enable', 'off');
end

set(handles.coverLS_EW_edit, 'String', handles.MB_state.data.domains.cover.LS_EW);
set(handles.coverLS_NS_edit, 'String', handles.MB_state.data.domains.cover.LS_NS);
set(handles.coverLS_vert_edit, 'String', handles.MB_state.data.domains.cover.LS_vert);
if ~handles.doPaint.advanced.applyLengthScales
    set(handles.coverLS_EW_text, 'Enable', 'off');
    set(handles.coverLS_EW_edit, 'Enable', 'off');
    set(handles.coverLS_NS_text, 'Enable', 'off');
    set(handles.coverLS_NS_edit, 'Enable', 'off');
    set(handles.coverLS_vert_text, 'Enable', 'off');
    set(handles.coverLS_vert_edit, 'Enable', 'off');
end
set(handles.trustGeology_checkbox, 'Value', handles.MB_state.data.domains.cover.trustGeology);

set(handles.coverStrike_edit, 'String', handles.MB_state.data.domains.cover.strike);
set(handles.coverDip_edit, 'String', handles.MB_state.data.domains.cover.dip);
set(handles.coverPitch_edit, 'String', handles.MB_state.data.domains.cover.pitch);
set(handles.coverIntAxis_edit, 'String', handles.MB_state.data.domains.cover.intAxis);
set(handles.coverMinorAxis_edit, 'String', handles.MB_state.data.domains.cover.minorAxis);

% Update handles structure
guidata(hObject, handles);

% Validate logic
if ~get(handles.doCover_checkbox, 'Value')
    set(handles.topoModel_text, 'Enable', 'off');
    set(handles.topoModel_popupmenu, 'Enable', 'off');
    switch_section('newTopo', false, hObject, handles);
    switch_section('coverProps', false, hObject, handles);
    switch_section('coverOrient', false, hObject, handles);
else
	topoModel_popupmenu_Callback(handles.topoModel_popupmenu, eventdata, handles);
end

if handles.MB_state.topo.num > 0 && handles.MB_state.data.domains.cover.topoModelIndex <= handles.MB_state.topo.num
    switch_section('newTopo', false, hObject, handles);
end

if ~handles.doPaint.doBuffers
    set(handles.domainOrient_text, 'Enable', 'off');
    set(handles.domainOrientFile_edit, 'Enable', 'off');
    set(handles.domainOrientBrowse_pushbutton, 'Enable', 'off');
    switch_section('coverOrient', false, hObject, handles);
end

if ~handles.doPaint.drillingLogs
    set(handles.trustGeology_checkbox, 'Enable', 'off');
end

plotEllipse(handles);

% Update handles structure
guidata(hObject, handles);

% topoModel_popupmenu
% UIWAIT makes dialogBox_domains wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_domains_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;

% The figure can be deleted now
delete(handles.figure1);



function domainModelFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to domainModelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of domainModelFile_edit as text
%        str2double(get(hObject,'String')) returns contents of domainModelFile_edit as a double


% --- Executes during object creation, after setting all properties.
function domainModelFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to domainModelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in domainModelBrowse_pushbutton.
function domainModelBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to domainModelBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.domainModelFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.mod';'*.*'}, 'UBC-GIF model file of domain IDs',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.domainModelFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in doCover_checkbox.
function doCover_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to doCover_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of doCover_checkbox
if get(hObject,'Value')
    set(handles.topoModel_text, 'Enable', 'on');
    set(handles.topoModel_popupmenu, 'Enable', 'on');
    switch_section('newTopo', true, hObject, handles);
    switch_section('coverProps', true, hObject, handles);
    switch_section('coverOrient', true, hObject, handles);
else
    set(handles.topoModel_text, 'Enable', 'off');
    set(handles.topoModel_popupmenu, 'Enable', 'off');
    switch_section('newTopo', false, hObject, handles);
    switch_section('coverProps', false, hObject, handles);
    switch_section('coverOrient', false, hObject, handles);
end


function domainDefFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to domainDefFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of domainDefFile_edit as text
%        str2double(get(hObject,'String')) returns contents of domainDefFile_edit as a double


% --- Executes during object creation, after setting all properties.
function domainDefFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to domainDefFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in domainDefBrowse_pushbutton.
function domainDefBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to domainDefBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.domainDefFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Domain definition text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.domainDefFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function domainOrientFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to domainOrientFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of domainOrientFile_edit as text
%        str2double(get(hObject,'String')) returns contents of domainOrientFile_edit as a double


% --- Executes during object creation, after setting all properties.
function domainOrientFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to domainOrientFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in domainOrientBrowse_pushbutton.
function domainOrientBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to domainOrientBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.domainOrientFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Domain buffer orientations text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.domainOrientFile_edit,'String',fullfile(pathname, filename));
end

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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Model file showing cover surface',defaultPath);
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
    set(handles.newTopoModelName_edit, 'String', 'Base of cover surface');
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



function coverRef_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverRef_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverRef_edit as text
%        str2double(get(hObject,'String')) returns contents of coverRef_edit as a double


% --- Executes during object creation, after setting all properties.
function coverRef_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverRef_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverSmall_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverSmall_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverSmall_edit as text
%        str2double(get(hObject,'String')) returns contents of coverSmall_edit as a double


% --- Executes during object creation, after setting all properties.
function coverSmall_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverSmall_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverLb_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverLb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverLb_edit as text
%        str2double(get(hObject,'String')) returns contents of coverLb_edit as a double


% --- Executes during object creation, after setting all properties.
function coverLb_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverLb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverUb_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverUb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverUb_edit as text
%        str2double(get(hObject,'String')) returns contents of coverUb_edit as a double


% --- Executes during object creation, after setting all properties.
function coverUb_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverUb_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverLS_EW_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverLS_EW_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverLS_EW_edit as text
%        str2double(get(hObject,'String')) returns contents of coverLS_EW_edit as a double


% --- Executes during object creation, after setting all properties.
function coverLS_EW_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverLS_EW_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverLS_NS_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverLS_NS_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverLS_NS_edit as text
%        str2double(get(hObject,'String')) returns contents of coverLS_NS_edit as a double


% --- Executes during object creation, after setting all properties.
function coverLS_NS_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverLS_NS_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverLS_vert_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverLS_vert_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverLS_vert_edit as text
%        str2double(get(hObject,'String')) returns contents of coverLS_vert_edit as a double


% --- Executes during object creation, after setting all properties.
function coverLS_vert_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverLS_vert_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



% --- Executes on button press in trustGeology_checkbox.
function trustGeology_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to trustGeology_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of trustGeology_checkbox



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



function coverStrike_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverStrike_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverStrike_edit as text
%        str2double(get(hObject,'String')) returns contents of coverStrike_edit as a double


% --- Executes during object creation, after setting all properties.
function coverStrike_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverStrike_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverDip_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverDip_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverDip_edit as text
%        str2double(get(hObject,'String')) returns contents of coverDip_edit as a double


% --- Executes during object creation, after setting all properties.
function coverDip_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverDip_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverPitch_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverPitch_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverPitch_edit as text
%        str2double(get(hObject,'String')) returns contents of coverPitch_edit as a double


% --- Executes during object creation, after setting all properties.
function coverPitch_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverPitch_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverIntAxis_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverIntAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverIntAxis_edit as text
%        str2double(get(hObject,'String')) returns contents of coverIntAxis_edit as a double

plotEllipse(handles);


% --- Executes during object creation, after setting all properties.
function coverIntAxis_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverIntAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function coverMinorAxis_edit_Callback(hObject, eventdata, handles)
% hObject    handle to coverMinorAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of coverMinorAxis_edit as text
%        str2double(get(hObject,'String')) returns contents of coverMinorAxis_edit as a double

plotEllipse(handles);


% --- Executes during object creation, after setting all properties.
function coverMinorAxis_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to coverMinorAxis_edit (see GCBO)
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

% Extract entries from GUI and check validity
handles.MB_state.data.domains.modelFilename = get(handles.domainModelFile_edit, 'String');
if exist(handles.MB_state.data.domains.modelFilename, 'file') ~= 2
    h = warndlg('Specified domain model file does not exist.', 'Input error');
    uiwait(h);
    domainModelBrowse_pushbutton_Callback(hObject, eventdata, handles);
    return
end

handles.MB_state.data.domains.defFilename = get(handles.domainDefFile_edit, 'String');
if exist(handles.MB_state.data.domains.defFilename, 'file') ~= 2
    h = warndlg('Specified domain definition file does not exist.', 'Input error');
    uiwait(h);
    domainDefBrowse_pushbutton_Callback(hObject, eventdata, handles);
    return
end

if handles.doPaint.doBuffers
    str = get(handles.domainOrientFile_edit, 'String');
    if exist(str, 'file') ~= 2
        handles.MB_state.data.domains.orientFilename = '';
    else
        handles.MB_state.data.domains.orientFilename = str;
    end
end

handles.MB_state.data.domains.doCover = logical(get(handles.doCover_checkbox, 'Value'));
if handles.MB_state.data.domains.doCover,
    handles.MB_state.data.domains.cover.topoModelIndex = get(handles.topoModel_popupmenu, 'Value');
    if handles.MB_state.data.domains.cover.topoModelIndex > handles.MB_state.topo.num,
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
    
    coverDepth = str2double(get(handles.depth_edit, 'String'));
    if isfinite(coverDepth),
        handles.MB_state.data.domains.cover.depth = get(handles.depth_edit, 'String');
    else
        h = warndlg('The cover depth value is invalid.', 'Input error');
        uiwait(h);
        return
    end

    ref = str2double(get(handles.coverRef_edit, 'String'));
    if isfinite(ref) && ref >= 0.0,
        handles.MB_state.data.domains.cover.ref = get(handles.coverRef_edit, 'String');
    else
        h = warndlg('The cover reference property value must be >= 0.', 'Input error');
        uiwait(h);
        return
    end

    ws = str2double(get(handles.coverSmall_edit, 'String'));
    if isfinite(ref) && ws >= 0.0,
        handles.MB_state.data.domains.cover.ws = get(handles.coverSmall_edit, 'String');
    else
        h = warndlg('The cover smallness or parameter weight must be >= 0.', 'Input error');
        uiwait(h);
        return
    end

    lb = str2double(get(handles.coverLb_edit, 'String'));
    if isfinite(lb) && lb >= 0.0,
        handles.MB_state.data.domains.cover.lb = get(handles.coverLb_edit, 'String');
    else
        h = warndlg('The cover lower bound value must be >= 0.', 'Input error');
        uiwait(h);
        return
    end

    ub = str2double(get(handles.coverUb_edit, 'String'));
    if isfinite(ub) && ub >= 0.0,
        handles.MB_state.data.domains.cover.ub = get(handles.coverUb_edit, 'String');
    else
        h = warndlg('The cover upper bound value must be >= 0.', 'Input error');
        uiwait(h);
        return
    end

    LS_EW = str2double(get(handles.coverLS_EW_edit, 'String'));
    if isfinite(LS_EW) && LS_EW >= 0.0,
        if LS_EW < min(handles.mesh.widthsX),
            button = questdlg('The cover''s east-west length scale is less than the smallest cell width. It will therefore have no effect on the model. Are you sure you want to continue?', 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end
        handles.MB_state.data.domains.cover.LS_EW = get(handles.coverLS_EW_edit, 'String');
    else
        h = warndlg('The east-west length scale value must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end

    LS_NS = str2double(get(handles.coverLS_NS_edit, 'String'));
    if isfinite(LS_NS) && LS_NS >= 0.0,
        if LS_NS < min(handles.mesh.widthsY),
            button = questdlg('The cover''s north-south length scale is less than the smallest cell width. It will therefore have no effect on the model. Are you sure you want to continue?', 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end
        handles.MB_state.data.domains.cover.LS_NS = get(handles.coverLS_NS_edit, 'String');
    else
        h = warndlg('The north-south length scale value must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end

    LS_vert = str2double(get(handles.coverLS_vert_edit, 'String'));
    if isfinite(LS_vert) && LS_vert >= 0.0,
        if LS_vert < min(handles.mesh.widthsZ),
            button = questdlg('The cover''s vertical length scale is less than the smallest cell width. It will therefore have no effect on the model. Are you sure you want to continue?', 'Input warning', 'Continue', 'Cancel', 'Cancel');
            if strcmp(button,'Cancel'),
                return
            end
        end
        handles.MB_state.data.domains.cover.LS_vert = get(handles.coverLS_vert_edit, 'String');
    else
        h = warndlg('The vertical length scale value must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end

    handles.MB_state.data.domains.cover.trustGeology = logical(get(handles.trustGeology_checkbox, 'Value'));
    
    if handles.doPaint.doBuffers
        strike = str2double(get(handles.coverStrike_edit, 'String'));
        if isfinite(strike) && strike >= 0.0 && strike <= 360.0,
            handles.MB_state.data.domains.cover.strike = get(handles.coverStrike_edit, 'String');
        else
            h = warndlg('The cover strike orientation must be between 0 and 360.', 'Input error');
            uiwait(h);
            return
        end
        
        dip = str2double(get(handles.coverDip_edit, 'String'));
        if isfinite(dip) && dip >= 0 && dip <= 90.0,
            handles.MB_state.data.domains.cover.dip = get(handles.coverDip_edit, 'String');
        else
            h = warndlg('The cover dip orientation must be between 0 and 90.', 'Input error');
            uiwait(h);
            return
        end

        pitch = str2double(get(handles.coverPitch_edit, 'String'));
        if isfinite(pitch) && pitch >= 0 && pitch <= 180.0,
            handles.MB_state.data.domains.cover.pitch = get(handles.coverPitch_edit, 'String');
        else
            h = warndlg('The cover pitch orientation must be between 0 and 180.', 'Input error');
            uiwait(h);
            return
        end
        
        intAxis = str2double(get(handles.coverIntAxis_edit, 'String'));
        if isfinite(intAxis) && intAxis >= 0 && intAxis <= 1.0,
            handles.MB_state.data.domains.cover.intAxis = get(handles.coverIntAxis_edit, 'String');
        else
            h = warndlg('The cover buffer intermediate axis length must be between 0 and 1.', 'Input error');
            uiwait(h);
            return
        end
        
        minorAxis = str2double(get(handles.coverMinorAxis_edit, 'String'));
        if isfinite(minorAxis) && minorAxis >= 0 && minorAxis <= 1.0,
            handles.MB_state.data.domains.cover.minorAxis = get(handles.coverMinorAxis_edit, 'String');
        else
            h = warndlg('The cover buffer minor axis length must be between 0 and 1.', 'Input error');
            uiwait(h);
            return
        end
        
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
    case 'coverProps'
        if turnOn
            set(handles.depth_text, 'Enable', 'on');
            set(handles.depth_edit, 'Enable', 'on');
            set(handles.coverRef_text, 'Enable', 'on');
            set(handles.coverRef_edit, 'Enable', 'on');
            set(handles.coverSmall_text, 'Enable', 'on');
            set(handles.coverSmall_edit, 'Enable', 'on');
            if handles.doBounds
                set(handles.coverLb_text, 'Enable', 'on');
                set(handles.coverLb_edit, 'Enable', 'on');
                set(handles.coverUb_text, 'Enable', 'on');
                set(handles.coverUb_edit, 'Enable', 'on');
            end    
            set(handles.coverLS_EW_text, 'Enable', 'on');
            set(handles.coverLS_EW_edit, 'Enable', 'on');
            set(handles.coverLS_NS_text, 'Enable', 'on');
            set(handles.coverLS_NS_edit, 'Enable', 'on');
            set(handles.coverLS_vert_text, 'Enable', 'on');
            set(handles.coverLS_vert_edit, 'Enable', 'on');
            if handles.doPaint.drillingLogs
                set(handles.trustGeology_checkbox, 'Enable', 'on');
            end
        else
            set(handles.depth_text, 'Enable', 'of');
            set(handles.depth_edit, 'Enable', 'of');
            set(handles.coverRef_text, 'Enable', 'off');
            set(handles.coverRef_edit, 'Enable', 'off');
            set(handles.coverSmall_text, 'Enable', 'off');
            set(handles.coverSmall_edit, 'Enable', 'off');
            set(handles.coverLb_text, 'Enable', 'off');
            set(handles.coverLb_edit, 'Enable', 'off');
            set(handles.coverUb_text, 'Enable', 'off');
            set(handles.coverUb_edit, 'Enable', 'off');
            set(handles.coverLS_EW_text, 'Enable', 'off');
            set(handles.coverLS_EW_edit, 'Enable', 'off');
            set(handles.coverLS_NS_text, 'Enable', 'off');
            set(handles.coverLS_NS_edit, 'Enable', 'off');
            set(handles.coverLS_vert_text, 'Enable', 'off');
            set(handles.coverLS_vert_edit, 'Enable', 'off');
            set(handles.trustGeology_checkbox, 'Enable', 'off');
        end
    case 'coverOrient'
        if turnOn && handles.doPaint.doBuffers
            set(handles.coverStrike_text, 'Enable', 'on');
            set(handles.coverStrike_edit, 'Enable', 'on');
            set(handles.coverDip_text, 'Enable', 'on');
            set(handles.coverDip_edit, 'Enable', 'on');
            set(handles.coverPitch_text, 'Enable', 'on');
            set(handles.coverPitch_edit, 'Enable', 'on');
            set(handles.coverIntAxis_text, 'Enable', 'on');
            set(handles.coverIntAxis_edit, 'Enable', 'on');
            set(handles.coverMinorAxis_text, 'Enable', 'on');
            set(handles.coverMinorAxis_edit, 'Enable', 'on');
            set(handles.ellipsoid_text, 'Enable', 'on');
            colormap(handles.ellipsoid_axes, 'jet');
            rotate3d(handles.ellipsoid_axes, 'on');
        else
            set(handles.coverStrike_text, 'Enable', 'off');
            set(handles.coverStrike_edit, 'Enable', 'off');
            set(handles.coverDip_text, 'Enable', 'off');
            set(handles.coverDip_edit, 'Enable', 'off');
            set(handles.coverPitch_text, 'Enable', 'off');
            set(handles.coverPitch_edit, 'Enable', 'off');
            set(handles.coverIntAxis_text, 'Enable', 'off');
            set(handles.coverIntAxis_edit, 'Enable', 'off');
            set(handles.coverMinorAxis_text, 'Enable', 'off');
            set(handles.coverMinorAxis_edit, 'Enable', 'off');
            set(handles.ellipsoid_text, 'Enable', 'off');
            colormap(handles.ellipsoid_axes, 'gray');
            rotate3d(handles.ellipsoid_axes, 'off');
        end
    otherwise
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function ellipsoid_axes_CreateFcn(hObject, eventdata, handles)
% hObject    handle to ellipsoid_axes (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: place code in OpeningFcn to populate ellipsoid_axes
axis equal tight off vis3d


% --- Executes during object creation, after setting all properties.
function doCover_checkbox_CreateFcn(hObject, eventdata, handles)
% hObject    handle to doCover_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called


% --- Executes during object creation, after setting all properties.
function plotEllipse(handles)

intAxis = str2double(get(handles.coverIntAxis_edit,'String'));
minorAxis = str2double(get(handles.coverMinorAxis_edit,'String'));
if isfinite(intAxis) && isfinite(minorAxis) && intAxis >= 0 && intAxis <= 1 && minorAxis >= 0 && minorAxis <= 1
    ellipsoid(handles.ellipsoid_axes, 0, 0, 0, 1, intAxis, minorAxis, 50);
    shading(handles.ellipsoid_axes, 'interp');
    material(handles.ellipsoid_axes, 'metal');
    axis equal tight off vis3d
    rotate3d(handles.ellipsoid_axes, 'on');
else
    rotate3d(handles.ellipsoid_axes, 'off');
    cla(handles.ellipsoid_axes);
end
