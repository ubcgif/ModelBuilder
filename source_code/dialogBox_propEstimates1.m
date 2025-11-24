function varargout = dialogBox_propEstimates1(varargin)
% DIALOGBOX_PROPESTIMATES1 MATLAB code for dialogBox_propEstimates1.fig
%      DIALOGBOX_PROPESTIMATES1, by itself, creates a new DIALOGBOX_PROPESTIMATES1 or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_PROPESTIMATES1 returns the handle to a new DIALOGBOX_PROPESTIMATES1 or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_PROPESTIMATES1('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_PROPESTIMATES1.M with the given input arguments.
%
%      DIALOGBOX_PROPESTIMATES1('Property','Value',...) creates a new DIALOGBOX_PROPESTIMATES1 or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_propEstimates1_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_propEstimates1_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above newDrillingGeol_text to modify the response to help dialogBox_propEstimates1

% Last Modified by GUIDE v2.5 30-Aug-2011 11:59:46

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_propEstimates1_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_propEstimates1_OutputFcn, ...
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


% --- Executes just before dialogBox_propEstimates1 is made visible.
function dialogBox_propEstimates1_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_propEstimates1 (see VARARGIN)

MB_state = varargin{1};
handles.doBounds = varargin{2};

set(handles.manual_checkbox, 'Value', MB_state.propEstimates.sources.manual);
set(handles.manualFile_edit, 'String', MB_state.propEstimates.sources.manualFile);
set(handles.auto_checkbox, 'Value', MB_state.propEstimates.sources.auto);
set(handles.load_radiobutton, 'Value', MB_state.propEstimates.sources.prior);
set(handles.compute_radiobutton, 'Value', ~MB_state.propEstimates.sources.prior);
set(handles.boundsStat_popupmenu, 'Value', MB_state.propEstimates.sources.boundsStat);
set(handles.exclude_checkbox, 'Value', MB_state.propEstimates.sources.refineList);
set(handles.priorPropsFile_edit, 'String', MB_state.propEstimates.sources.priorFile);
set(handles.newSurfSamp_checkbox, 'Value', MB_state.propEstimates.sources.surfSamp);
set(handles.newSurfSampFile_edit, 'String', MB_state.propEstimates.sources.surfSampFile);
set(handles.newDrilling_checkbox, 'Value', MB_state.propEstimates.sources.drilling);
set(handles.newDrillingGeolFile_edit, 'String', MB_state.propEstimates.sources.drillGeolFile);
set(handles.newDrillingPropsFile_edit, 'String', MB_state.propEstimates.sources.drillPropFile);
set(handles.drillInterval_edit, 'String', MB_state.propEstimates.sources.drillingInterval);
set(handles.translation_checkbox, 'Value', MB_state.propEstimates.sources.doTranslation);
set(handles.translationFile_edit, 'String', MB_state.propEstimates.sources.translationFile);

% Update handles structure
guidata(hObject, handles);

% Validate logic
manual_checkbox_Callback(handles.manual_checkbox, eventdata, handles);
auto_checkbox_Callback(handles.auto_checkbox, eventdata, handles);
newSurfSamp_checkbox_Callback(handles.newSurfSamp_checkbox, eventdata, handles);
newDrilling_checkbox_Callback(handles.newDrilling_checkbox, eventdata, handles);
translation_checkbox_Callback(handles.translation_checkbox, eventdata, handles);
if get(handles.load_radiobutton,'Value')
    refresh_radiobuttons(hObject, get(handles.load_radiobutton,'Tag'), handles);
else
    refresh_radiobuttons(hObject, get(handles.compute_radiobutton,'Tag'), handles);
end

% Choose default command line output for dialogBox_propEstimates1
% handles.output = hObject;
handles.ok = true;
handles.MB_state = MB_state;

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_propEstimates1 wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_propEstimates1_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
% varargout{3} = get(handles.boundsStat_popupmenu, 'String');

% The figure can be deleted now
delete(handles.figure1);



% --- Executes on button press in manual_checkbox.
function manual_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to manual_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of manual_checkbox
if get(hObject,'Value')
    switch_section('manualFile', true, hObject, handles);
else
    switch_section('manualFile', false, hObject, handles);
end    


function manualFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to manualFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of manualFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of manualFile_edit as a double

% set(handles.manualFile_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function manualFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to manualFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in manualBrowse_pushbutton.
function manualBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to manualBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.manualFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Manual properties text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.manualFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in auto_checkbox.
function auto_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to auto_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of auto_checkbox
if get(hObject,'Value')
    switch_section('sourceButtons', true, hObject, handles);
    if get(handles.load_radiobutton,'Value')
        refresh_radiobuttons(hObject, get(handles.load_radiobutton,'Tag'), handles);
    else
        refresh_radiobuttons(hObject, get(handles.compute_radiobutton,'Tag'), handles);
    end
    if handles.doBounds
        set(handles.boundsStat_text, 'Enable', 'on');
        set(handles.boundsStat_popupmenu, 'Enable', 'on');
    end
    set(handles.exclude_checkbox, 'Enable', 'on');
else
    set(handles.boundsStat_text, 'Enable', 'off');
    set(handles.boundsStat_popupmenu, 'Enable', 'off');
    set(handles.exclude_checkbox, 'Enable', 'off');

    switch_section('sourceButtons', false, hObject, handles);
    switch_section('loadPrior', false, hObject, handles);
    switch_section('newSurfSampHeader', false, hObject, handles);
    switch_section('newDrillingHeader', false, hObject, handles);
    switch_section('translationHeader', false, hObject, handles);
end



% --- Executes on button press in newDrilling_checkbox.
function newDrilling_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to newDrilling_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of newDrilling_checkbox
if get(hObject,'Value')
    switch_section('newDrilling', true, hObject, handles);
    switch_section('translationHeader', true, hObject, handles);
else
    switch_section('newDrilling', false, hObject, handles);
    if ~get(handles.newSurfSamp_checkbox,'Value');
        switch_section('translationHeader', false, hObject, handles);
    end
end


% --- Executes on button press in translation_checkbox.
function translation_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to translation_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of translation_checkbox
if get(hObject,'Value')
    switch_section('translation', true, hObject, handles);
else
    switch_section('translation', false, hObject, handles);
end


function priorPropsFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to priorPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of priorPropsFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of priorPropsFile_edit as a double

% set(handles.priorPropsFile_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function priorPropsFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to priorPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in priorPropsBrowse_pushbutton.
function priorPropsBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to priorPropsBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.priorPropsFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.mat'}, 'Prior properties file (MAT)',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.priorPropsFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function newSurfSampFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newSurfSampFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of newSurfSampFile_edit as a double

% set(handles.newSurfSampFile_edit,'String',get(hObject,'String'));


function newDrillingGeolFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newDrillingGeolFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of newDrillingGeolFile_edit as a double

% set(handles.newDrillingGeolFile_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function newDrillingGeolFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newDrillingGeolBrowse_pushbutton.
function newDrillingGeolBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.newDrillingGeolFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Drilling geology log text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.newDrillingGeolFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function newDrillingPropsFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newDrillingPropsFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of newDrillingPropsFile_edit as a double

% set(handles.newDrillingPropsFile_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function newDrillingPropsFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newDrillingPropsBrowse_pushbutton.
function newDrillingPropsBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.newDrillingPropsFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Drilling property log text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.newDrillingPropsFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function translationFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to translationFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of translationFile_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of translationFile_edit as a double

% set(handles.translationFile_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function translationFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to translationFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in translationBrowse_pushbutton.
function translationBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to translationBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.translationFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Translation table text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.translationFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function drillInterval_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillInterval_edit as newDrillingGeol_text
%        str2double(get(hObject,'String')) returns contents of drillInterval_edit as a double


% --- Executes during object creation, after setting all properties.
function drillInterval_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillInterval_edit (see GCBO)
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

if ~get(handles.manual_checkbox, 'Value') && ~get(handles.auto_checkbox, 'Value')
    button = questdlg('You have not specified any sources for physical property estimates. The program will run, and output a file of all the geology labels encountered so that you can specify property estimates yourself. However, no geology labels will be assigned any properties in the model.', 'No data', 'OK', 'Go back', 'OK');
    if ~strcmp(button, 'OK')
        return
    end
end

handles.MB_state.propEstimates.sources.manual = logical(get(handles.manual_checkbox, 'Value'));
if handles.MB_state.propEstimates.sources.manual
    handles.MB_state.propEstimates.sources.manualFile = get(handles.manualFile_edit, 'String');
    if exist(handles.MB_state.propEstimates.sources.manualFile, 'file') ~= 2
        h = warndlg('Specified manual properties file does not exist.', 'Input error');
        uiwait(h);
        manualBrowse_pushbutton_Callback(hObject, eventdata, handles);
        return
    end
end

handles.MB_state.propEstimates.sources.auto = logical(get(handles.auto_checkbox, 'Value'));
if handles.MB_state.propEstimates.sources.auto
    handles.MB_state.propEstimates.sources.prior = get(handles.load_radiobutton, 'Value');
    if handles.MB_state.propEstimates.sources.prior
        handles.MB_state.propEstimates.sources.priorFile = get(handles.priorPropsFile_edit, 'String');
        if exist(handles.MB_state.propEstimates.sources.priorFile, 'file') ~= 2
            h = warndlg('Specified computed property MAT file does not exist.', 'Input error');
            uiwait(h);
            priorPropsBrowse_pushbutton_Callback(hObject, eventdata, handles);
            return
        end
    else
        if ~get(handles.newSurfSamp_checkbox, 'Value') && ~get(handles.newDrilling_checkbox, 'Value')
            h = warndlg('You have chosen to compute new property estimates but have not specified any data sources.', 'Input error');
            uiwait(h);
            return
        end
        
        handles.MB_state.propEstimates.sources.surfSamp = logical(get(handles.newSurfSamp_checkbox, 'Value'));
        if handles.MB_state.propEstimates.sources.surfSamp
            handles.MB_state.propEstimates.sources.surfSampFile = get(handles.newSurfSampFile_edit, 'String');
            if exist(handles.MB_state.propEstimates.sources.surfSampFile, 'file') ~= 2
                h = warndlg('Specified surface sample file does not exist.', 'Input error');
                uiwait(h);
                newSurfSampBrowse_pushbutton_Callback(hObject, eventdata, handles);
                return
            end
        end
        
        handles.MB_state.propEstimates.sources.drilling = logical(get(handles.newDrilling_checkbox, 'Value'));
        if handles.MB_state.propEstimates.sources.drilling
            handles.MB_state.propEstimates.sources.drillGeolFile = get(handles.newDrillingGeolFile_edit, 'String');
            if exist(handles.MB_state.propEstimates.sources.drillGeolFile, 'file') ~= 2
                h = warndlg('Specified drilling geology log file does not exist.', 'Input error');
                uiwait(h);
                newDrillingGeolBrowse_pushbutton_Callback(hObject, eventdata, handles);
                return
            end

            handles.MB_state.propEstimates.sources.drillPropFile = get(handles.newDrillingPropsFile_edit, 'String');
            if exist(handles.MB_state.propEstimates.sources.drillPropFile, 'file') ~= 2
                h = warndlg('Specified drilling property log file does not exist.', 'Input error');
                uiwait(h);
                newDrillingPropsBrowse_pushbutton_Callback(hObject, eventdata, handles);
                return
            end
            
            if ~isfinite(str2double(get(handles.drillInterval_edit, 'String')))
                h = warndlg('Entry for drilling sample interval is not a number.', 'Input error');
                uiwait(h);
                return
            else
                handles.MB_state.propEstimates.sources.drillingInterval = get(handles.drillInterval_edit, 'String');
            end
        end
        
        handles.MB_state.propEstimates.sources.doTranslation = logical(get(handles.translation_checkbox, 'Value'));
        if handles.MB_state.propEstimates.sources.doTranslation
            handles.MB_state.propEstimates.sources.translationFile = get(handles.translationFile_edit, 'String');
            if exist(handles.MB_state.propEstimates.sources.translationFile, 'file') ~= 2
                h = warndlg('Specified translation table file does not exist.', 'Input error');
                uiwait(h);
                translationBrowse_pushbutton_Callback(hObject, eventdata, handles);
                return
            end
        end
    end
    
    handles.MB_state.propEstimates.sources.refineList = logical(get(handles.exclude_checkbox, 'Value'));
    handles.MB_state.propEstimates.sources.boundsStat = get(handles.boundsStat_popupmenu, 'Value');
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


% --- Executes on button press in next_pushbutton.
function pushbutton12_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in quit_pushbutton.
function pushbutton13_Callback(hObject, eventdata, handles)
% hObject    handle to quit_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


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


% --- Executes on button press in newDrilling_checkbox.
function checkbox9_Callback(hObject, eventdata, handles)
% hObject    handle to newDrilling_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of newDrilling_checkbox


% --- Executes on button press in translation_checkbox.
function checkbox10_Callback(hObject, eventdata, handles)
% hObject    handle to translation_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of translation_checkbox


% --- Executes on button press in newSurfSamp_checkbox.
function checkbox11_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSamp_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of newSurfSamp_checkbox



function edit9_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newSurfSampFile_edit as text
%        str2double(get(hObject,'String')) returns contents of newSurfSampFile_edit as a double


% --- Executes during object creation, after setting all properties.
function edit9_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newSurfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newSurfSampBrowse_pushbutton.
function pushbutton15_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSampBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit10_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newDrillingGeolFile_edit as text
%        str2double(get(hObject,'String')) returns contents of newDrillingGeolFile_edit as a double


% --- Executes during object creation, after setting all properties.
function edit10_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newDrillingGeolBrowse_pushbutton.
function pushbutton16_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingGeolBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit11_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of newDrillingPropsFile_edit as text
%        str2double(get(hObject,'String')) returns contents of newDrillingPropsFile_edit as a double


% --- Executes during object creation, after setting all properties.
function edit11_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newDrillingPropsBrowse_pushbutton.
function pushbutton17_Callback(hObject, eventdata, handles)
% hObject    handle to newDrillingPropsBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit12_Callback(hObject, eventdata, handles)
% hObject    handle to translationFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of translationFile_edit as text
%        str2double(get(hObject,'String')) returns contents of translationFile_edit as a double


% --- Executes during object creation, after setting all properties.
function edit12_CreateFcn(hObject, eventdata, handles)
% hObject    handle to translationFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in translationBrowse_pushbutton.
function pushbutton18_Callback(hObject, eventdata, handles)
% hObject    handle to translationBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit13_Callback(hObject, eventdata, handles)
% hObject    handle to drillInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillInterval_edit as text
%        str2double(get(hObject,'String')) returns contents of drillInterval_edit as a double


% --- Executes during object creation, after setting all properties.
function edit13_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillInterval_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit8_Callback(hObject, eventdata, handles)
% hObject    handle to priorPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of priorPropsFile_edit as text
%        str2double(get(hObject,'String')) returns contents of priorPropsFile_edit as a double


% --- Executes during object creation, after setting all properties.
function edit8_CreateFcn(hObject, eventdata, handles)
% hObject    handle to priorPropsFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in priorPropsBrowse_pushbutton.
function pushbutton14_Callback(hObject, eventdata, handles)
% hObject    handle to priorPropsBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes when selected object is changed in load_or_compute_uipanel.
function load_or_compute_uipanel_SelectionChangeFcn(hObject, eventdata, handles)
% hObject    handle to the selected object in load_or_compute_uipanel 
% eventdata  structure with the following fields (see UIBUTTONGROUP)
%	EventName: string 'SelectionChanged' (read only)
%	OldValue: handle of the previously selected object or empty if none was selected
%	NewValue: handle of the currently selected object
% handles    structure with handles and user data (see GUIDATA)

%retrieve GUI data, i.e. the handles structure
handles = guidata(hObject); 
 
refresh_radiobuttons(hObject, get(eventdata.NewValue,'Tag'), handles);

%updates the handles structure
guidata(hObject, handles);

function switch_section(sectionName, turnOn, hObject, handles)

switch sectionName
    case 'manualFile'
        if turnOn
            set(handles.manualFile_edit,'Enable','on');
            set(handles.manualBrowse_pushbutton,'Enable','on');
        else
            set(handles.manualFile_edit,'Enable','off');
            set(handles.manualBrowse_pushbutton,'Enable','off');
        end
    case 'loadPrior'
        if turnOn
            set(handles.priorProps_text,'Enable','on');
            set(handles.priorPropsFile_edit,'Enable','on');
            set(handles.priorPropsBrowse_pushbutton,'Enable','on');
        else
            set(handles.priorProps_text,'Enable','off');
            set(handles.priorPropsFile_edit,'Enable','off');
            set(handles.priorPropsBrowse_pushbutton,'Enable','off');
        end
    case 'newSurfSampHeader'
        if turnOn
            set(handles.newSurfSamp_checkbox,'Enable','on');
            switch_section('newSurfSamp', get(handles.newSurfSamp_checkbox,'Value'), hObject, handles);
            switch_section('translationHeader', turnOn, hObject, handles);
        else
            set(handles.newSurfSamp_checkbox,'Value',0);
            set(handles.newSurfSamp_checkbox,'Enable','off');
            switch_section('newSurfSamp', turnOn, hObject, handles);
            if ~get(handles.newDrilling_checkbox,'Value')
                switch_section('translationHeader', turnOn, hObject, handles);
            end
        end
    case 'newSurfSamp'
        if turnOn
            set(handles.newSurfSamp_text,'Enable','on');
            set(handles.newSurfSampFile_edit,'Enable','on');
            set(handles.newSurfSampBrowse_pushbutton,'Enable','on');
        else
            set(handles.newSurfSamp_text,'Enable','off');
            set(handles.newSurfSampFile_edit,'Enable','off');
            set(handles.newSurfSampBrowse_pushbutton,'Enable','off');
        end
    case 'newDrillingHeader'
        if turnOn
            set(handles.newDrilling_checkbox,'Enable','on');
            switch_section('newSurfSamp', get(handles.newDrilling_checkbox,'Value'), hObject, handles);
            switch_section('translationHeader', turnOn, hObject, handles);
        else
            set(handles.newDrilling_checkbox,'Value',0);
            set(handles.newDrilling_checkbox,'Enable','off');
            switch_section('newDrilling', turnOn, hObject, handles);
            if ~get(handles.newSurfSamp_checkbox,'Value')
                switch_section('translationHeader', turnOn, hObject, handles);
            end
        end
    case 'newDrilling'
        if turnOn
            set(handles.drillInterval_edit,'Enable','on');
            set(handles.drillInterval_text,'Enable','on');

            set(handles.newDrillingGeol_text,'Enable','on');
            set(handles.newDrillingGeolFile_edit,'Enable','on');
            set(handles.newDrillingGeolBrowse_pushbutton,'Enable','on');

            set(handles.newDrillingProps_text,'Enable','on');
            set(handles.newDrillingPropsFile_edit,'Enable','on');
            set(handles.newDrillingPropsBrowse_pushbutton,'Enable','on');
        else
            set(handles.drillInterval_edit,'Enable','off');
            set(handles.drillInterval_text,'Enable','off');

            set(handles.newDrillingGeol_text,'Enable','off');
            set(handles.newDrillingGeolFile_edit,'Enable','off');
            set(handles.newDrillingGeolBrowse_pushbutton,'Enable','off');

            set(handles.newDrillingProps_text,'Enable','off');
            set(handles.newDrillingPropsFile_edit,'Enable','off');
            set(handles.newDrillingPropsBrowse_pushbutton,'Enable','off');
        end
    case 'translationHeader'
        if turnOn
            set(handles.translation_checkbox,'Enable','on');
            switch_section('translation', get(handles.translation_checkbox,'Value'), hObject, handles);
        else
            set(handles.translation_checkbox,'Value',0);
            set(handles.translation_checkbox,'Enable','off');
            switch_section('translation', turnOn, hObject, handles);
        end
    case 'translation'
        if turnOn
            set(handles.translation_text,'Enable','on');
            set(handles.translationFile_edit,'Enable','on');
            set(handles.translationBrowse_pushbutton,'Enable','on');
        else
            set(handles.translation_text,'Enable','off');
            set(handles.translationFile_edit,'Enable','off');
            set(handles.translationBrowse_pushbutton,'Enable','off');
        end
    case 'sourceButtons'
        if turnOn
            set(handles.load_radiobutton,'Enable','on');
            set(handles.compute_radiobutton,'Enable','on');
        else
            set(handles.load_radiobutton,'Enable','off');
            set(handles.compute_radiobutton,'Enable','off');
        end
    otherwise
end

%updates the handles structure
guidata(hObject, handles);
        
function refresh_radiobuttons(hObject, tag, handles)
switch tag   % Get Tag of selected object
    case 'load_radiobutton'
      %execute this code when load_radiobutton is selected
        switch_section('loadPrior', true, hObject, handles);
        switch_section('newSurfSampHeader', false, hObject, handles);
        switch_section('newDrillingHeader', false, hObject, handles);
        switch_section('translationHeader', false, hObject, handles);
    case 'compute_radiobutton'
      %execute this code when fontsize12_radiobutton is selected
        switch_section('loadPrior', false, hObject, handles);
        switch_section('newSurfSampHeader', true, hObject, handles);
        switch_section('newDrillingHeader', true, hObject, handles);
        if get(handles.newSurfSamp_checkbox,'Value') || get(handles.newDrilling_checkbox,'Value')
            switch_section('translationHeader', true, hObject, handles);
        else
            switch_section('translationHeader', false, hObject, handles);
        end
    otherwise
       % Code for when there is no match.
end


% --- Executes on button press in newSurfSamp_checkbox.
function newSurfSamp_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSamp_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of newSurfSamp_checkbox
if get(hObject,'Value')
    switch_section('newSurfSamp', true, hObject, handles);
    switch_section('translationHeader', true, hObject, handles);
else
    switch_section('newSurfSamp', false, hObject, handles);
    if ~get(handles.newDrilling_checkbox,'Value');
        switch_section('translationHeader', false, hObject, handles);
    end
end



% --- Executes during object creation, after setting all properties.
function newSurfSampFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to newSurfSampFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in newSurfSampBrowse_pushbutton.
function newSurfSampBrowse_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to newSurfSampBrowse_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.newSurfSampFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, 'Surface sample text file (geology & properties)',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.newSurfSampFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on selection change in boundsStat_popupmenu.
function boundsStat_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to boundsStat_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns boundsStat_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from boundsStat_popupmenu


% --- Executes during object creation, after setting all properties.
function boundsStat_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to boundsStat_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in exclude_checkbox.
function exclude_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to exclude_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of exclude_checkbox
