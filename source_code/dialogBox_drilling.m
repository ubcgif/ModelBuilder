function varargout = dialogBox_drilling(varargin)
% DIALOGBOX_DRILLING MATLAB code for dialogBox_drilling.fig
%      DIALOGBOX_DRILLING, by itself, creates a new DIALOGBOX_DRILLING or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_DRILLING returns the handle to a new DIALOGBOX_DRILLING or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_DRILLING('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_DRILLING.M with the given input arguments.
%
%      DIALOGBOX_DRILLING('Property','Value',...) creates a new DIALOGBOX_DRILLING or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_drilling_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_drilling_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_drilling

% Last Modified by GUIDE v2.5 15-Jul-2011 12:31:51

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_drilling_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_drilling_OutputFcn, ...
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


% --- Executes just before dialogBox_drilling is made visible.
function dialogBox_drilling_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_drilling (see VARARGIN)

handles.MB_state = varargin{1};
handles.doPaint = varargin{2};

% Set default values
set(handles.priorDrillTraces_checkbox, 'Value', handles.MB_state.data.drilling.usePriorTraces);
set(handles.priorDrillTracesFile_edit, 'String', handles.MB_state.data.drilling.priorTracesfile);
set(handles.drillHoleCollarFile_edit, 'String', handles.MB_state.data.drilling.collarfile);
set(handles.drillHoleSurveyFile_edit, 'String', handles.MB_state.data.drilling.surveyfile);
set(handles.saveTraces_checkbox, 'Value', handles.MB_state.data.drilling.saveTraces);
set(handles.saveTracesFile_edit, 'String', handles.MB_state.data.drilling.saveTracesFile);
set(handles.drillHolePropertyFile_edit, 'String', handles.MB_state.data.drilling.propertyfile);
set(handles.drillHoleGeologyFile_edit, 'String', handles.MB_state.data.drilling.geologyfile);
set(handles.drillingInterval_edit, 'String', handles.MB_state.data.drilling.interval);
set(handles.plotDrillTraces_checkbox, 'Value', handles.MB_state.data.drilling.plotTraces);

% Update handles structure
guidata(hObject, handles);

% Validate logic
if get(handles.priorDrillTraces_checkbox, 'Value')
    switch_section('priorTraces', true, hObject, handles);
    set(handles.saveTraces_checkbox, 'Value', false);
    set(handles.saveTraces_checkbox, 'Enable', 'off');
    switch_section('saveTraces', false, hObject, handles);
else
    switch_section('priorTraces', false, hObject, handles);
    set(handles.saveTraces_checkbox, 'Enable', 'on');
    switch_section('saveTraces', true, hObject, handles);
end

if ~handles.doPaint.drillingSamples
    set(handles.drillHoleProperty_text, 'Enable', 'off');
    set(handles.drillHolePropertyFile_edit, 'Enable', 'off');
    set(handles.drillHolePropertyBrowse_pushbutton, 'Enable', 'off');
end

if ~handles.doPaint.drillingLogs
    set(handles.drillHoleGeology_text, 'Enable', 'off');
    set(handles.drillHoleGeologyFile_edit, 'Enable', 'off');
    set(handles.drillHoleGeologyBrowse_pushbutton, 'Enable', 'off');
end

% Choose default command line output for dialogBox_drilling
handles.ok = true;

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_drilling wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_drilling_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on button press in priorDrillTraces_checkbox.
function priorDrillTraces_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to priorDrillTraces_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of priorDrillTraces_checkbox
if get(hObject,'Value')
    switch_section('priorTraces', true, hObject, handles);
    set(handles.saveTraces_checkbox, 'Value', false);
    set(handles.saveTraces_checkbox, 'Enable', 'off');
    switch_section('saveTraces', false, hObject, handles);
else
    switch_section('priorTraces', false, hObject, handles);
    set(handles.saveTraces_checkbox, 'Enable', 'on');
    saveTraces_checkbox_Callback(handles.saveTraces_checkbox, eventdata, handles);
end



function priorDrillTracesFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to priorDrillTracesFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of priorDrillTracesFile_edit as text
%        str2double(get(hObject,'String')) returns contents of priorDrillTracesFile_edit as a double


% --- Executes during object creation, after setting all properties.
function priorDrillTracesFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to priorDrillTracesFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in priorDrillTracesBrowse_pushbutton.
function priorDrillTracesBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to priorDrillTracesBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.priorDrillTracesFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.mat'}, 'Prior drill hole traces MAT file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.priorDrillTracesFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function drillHoleCollarFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleCollarFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillHoleCollarFile_edit as text
%        str2double(get(hObject,'String')) returns contents of drillHoleCollarFile_edit as a double


% --- Executes during object creation, after setting all properties.
function drillHoleCollarFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillHoleCollarFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in drillHoleCollarBrowse_pushbutton.
function drillHoleCollarBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleCollarBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.drillHoleCollarFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Collar file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.drillHoleCollarFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


function drillHoleSurveyFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleSurveyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillHoleSurveyFile_edit as text
%        str2double(get(hObject,'String')) returns contents of drillHoleSurveyFile_edit as a double


% --- Executes during object creation, after setting all properties.
function drillHoleSurveyFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillHoleSurveyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in drillHoleSurveyBrowse_pushbutton.
function drillHoleSurveyBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleSurveyBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.drillHoleSurveyFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Survey file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.drillHoleSurveyFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


function drillingInterval_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillingInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillingInterval_edit as text
%        str2double(get(hObject,'String')) returns contents of drillingInterval_edit as a double


% --- Executes during object creation, after setting all properties.
function drillingInterval_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillingInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in drillingPlot_checkbox.
function drillingPlot_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to drillingPlot_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of drillingPlot_checkbox



function drillHolePropertyFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillHolePropertyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillHolePropertyFile_edit as text
%        str2double(get(hObject,'String')) returns contents of drillHolePropertyFile_edit as a double


% --- Executes during object creation, after setting all properties.
function drillHolePropertyFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillHolePropertyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in drillHolePropertyBrowse_pushbutton.
function drillHolePropertyBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to drillHolePropertyBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.drillHolePropertyFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Physical property log file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.drillHolePropertyFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


function drillHoleGeologyFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleGeologyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillHoleGeologyFile_edit as text
%        str2double(get(hObject,'String')) returns contents of drillHoleGeologyFile_edit as a double


% --- Executes during object creation, after setting all properties.
function drillHoleGeologyFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillHoleGeologyFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in drillHoleGeologyBrowse_pushbutton.
function drillHoleGeologyBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to drillHoleGeologyBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.drillHoleGeologyFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Geology log file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.drillHoleGeologyFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

if get(handles.priorDrillTraces_checkbox, 'Value')
    if exist(get(handles.priorDrillTracesFile_edit, 'String'), 'file') ~= 2
        h = warndlg('Specified drill hole traces MAT file does not exist.', 'Input error');
        uiwait(h);
        priorDrillTracesBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    end
    handles.MB_state.data.drilling.usePriorTraces = true;
    handles.MB_state.data.drilling.priorTracesfile = get(handles.priorDrillTracesFile_edit, 'String');
else
    handles.MB_state.data.drilling.usePriorTraces = false;
    
    if exist(get(handles.drillHoleCollarFile_edit, 'String'), 'file') ~= 2
        h = warndlg('Specified drill hole collar file does not exist.', 'Input error');
        uiwait(h);
        drillHoleCollarBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    else
        handles.MB_state.data.drilling.collarfile = get(handles.drillHoleCollarFile_edit, 'String');
    end
    
    if exist(get(handles.drillHoleSurveyFile_edit, 'String'), 'file') ~= 2
        button = questdlg('A valid drill hole survey file has not been specified. Continue assuming all holes are vertical?', 'Input warning', 'Continue', 'Cancel', 'Continue');
        if strcmp(button, 'Cancel')
            return
        end
        handles.MB_state.data.drilling.surveyfile = '';
    else
        handles.MB_state.data.drilling.surveyfile = get(handles.drillHoleSurveyFile_edit, 'String');
    end
    
    if get(handles.saveTraces_checkbox, 'Value')
        [~, f, e] = fileparts(get(handles.saveTracesFile_edit, 'String'));
        if isempty(f)
            h = warndlg('Specified output drill hole traces MAT file is not valid.', 'Input error');
            uiwait(h);
            saveTracesBrowse_pushbutton_Callback(hObject, eventdata, handles);
            return
        elseif ~isempty(e) && ~strcmpi(e,'.MAT')
            h = warndlg('Output drill hole traces file must be a .MAT file.', 'Input error');
            uiwait(h);
            saveTracesBrowse_pushbutton_Callback(hObject, eventdata, handles);
            return
        else
            handles.MB_state.data.drilling.saveTracesFile = get(handles.saveTracesFile_edit, 'String');
        end
    end
end

if handles.doPaint.drillingSamples
    if exist(get(handles.drillHolePropertyFile_edit, 'String'), 'file') ~= 2
        h = warndlg('Specified drill hole property log file does not exist.', 'Input error');
        uiwait(h);
        drillHolePropertyBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    else
        handles.MB_state.data.drilling.propertyfile = get(handles.drillHolePropertyFile_edit, 'String');
    end
end

if handles.doPaint.drillingLogs
    if exist(get(handles.drillHoleGeologyFile_edit, 'String'), 'file') ~= 2
        h = warndlg('Specified drill hole geology log file does not exist.', 'Input error');
        uiwait(h);
        drillHoleGeologyBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    else
        handles.MB_state.data.drilling.geologyfile = get(handles.drillHoleGeologyFile_edit, 'String');
    end
end

interval = str2double(get(handles.drillingInterval_edit, 'String'));
if isfinite(interval) && interval > 0,
    handles.MB_state.data.drilling.interval = get(handles.drillingInterval_edit, 'String');
else
    h = warndlg('The drilling resampling interval must be > 0.0 m.', 'Input error');
    uiwait(h);
    return
end

handles.MB_state.data.drilling.plotTraces = get(handles.plotDrillTraces_checkbox, 'Value');

% Update handles structure
guidata(hObject, handles);

uiresume(handles.figure1);


% --- Executes on button press in quit_pushbutton.
function quit_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to quit_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
uiresume(handles.figure1);



function edit12_Callback(hObject, eventdata, handles)
% hObject    handle to drillingInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillingInterval_edit as text
%        str2double(get(hObject,'String')) returns contents of drillingInterval_edit as a double


% --- Executes during object creation, after setting all properties.
function edit12_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillingInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in plotDrillTraces_checkbox.
function plotDrillTraces_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to plotDrillTraces_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of plotDrillTraces_checkbox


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
    case 'priorTraces'
        if turnOn
            set(handles.priorDrillTraces_text, 'Enable', 'on');
            set(handles.priorDrillTracesFile_edit, 'Enable', 'on');
            set(handles.priorDrillTracesBrowse_pushbutton, 'Enable', 'on');
            switch_section('newTraces', false, hObject, handles);
        else
            set(handles.priorDrillTraces_text, 'Enable', 'off');
            set(handles.priorDrillTracesFile_edit, 'Enable', 'off');
            set(handles.priorDrillTracesBrowse_pushbutton, 'Enable', 'off');
            switch_section('newTraces', true, hObject, handles);
        end
    case 'saveTraces'
        if turnOn
            set(handles.saveTraces_text, 'Enable', 'on');
            set(handles.saveTracesFile_edit, 'Enable', 'on');
            set(handles.saveTracesBrowse_pushbutton, 'Enable', 'on');
        else
            set(handles.saveTraces_text, 'Enable', 'off');
            set(handles.saveTracesFile_edit, 'Enable', 'off');
            set(handles.saveTracesBrowse_pushbutton, 'Enable', 'off');
        end
    case 'newTraces'
        if turnOn
            set(handles.drillHoleCollar_text, 'Enable', 'on');
            set(handles.drillHoleCollarFile_edit, 'Enable', 'on');
            set(handles.drillHoleCollarBrowse_pushbutton, 'Enable', 'on');
            set(handles.drillHoleSurvey_text, 'Enable', 'on');
            set(handles.drillHoleSurveyFile_edit, 'Enable', 'on');
            set(handles.drillHoleSurveyBrowse_pushbutton, 'Enable', 'on');
        else
            set(handles.drillHoleCollar_text, 'Enable', 'off');
            set(handles.drillHoleCollarFile_edit, 'Enable', 'off');
            set(handles.drillHoleCollarBrowse_pushbutton, 'Enable', 'off');
            set(handles.drillHoleSurvey_text, 'Enable', 'off');
            set(handles.drillHoleSurveyFile_edit, 'Enable', 'off');
            set(handles.drillHoleSurveyBrowse_pushbutton, 'Enable', 'off');
        end
end


% --- Executes on button press in saveTraces_checkbox.
function saveTraces_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to saveTraces_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of saveTraces_checkbox

switch_section('saveTraces', get(hObject,'Value'), hObject, handles)


function saveTracesFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to saveTracesFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of saveTracesFile_edit as text
%        str2double(get(hObject,'String')) returns contents of saveTracesFile_edit as a double


% --- Executes during object creation, after setting all properties.
function saveTracesFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to saveTracesFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in saveTracesBrowse_pushbutton.
function saveTracesBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to saveTracesBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.saveTracesFile_edit,'String');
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
        
[filename, pathname] = uiputfile({'*.mat'}, 'Output drill hole traces MAT file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.saveTracesFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);
