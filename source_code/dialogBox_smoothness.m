function varargout = dialogBox_smoothness(varargin)
% DIALOGBOX_SMOOTHNESS MATLAB code for dialogBox_smoothness.fig
%      DIALOGBOX_SMOOTHNESS, by itself, creates a new DIALOGBOX_SMOOTHNESS or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_SMOOTHNESS returns the handle to a new DIALOGBOX_SMOOTHNESS or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_SMOOTHNESS('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_SMOOTHNESS.M with the given input arguments.
%
%      DIALOGBOX_SMOOTHNESS('Property','Value',...) creates a new DIALOGBOX_SMOOTHNESS or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_smoothness_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_smoothness_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_smoothness

% Last Modified by GUIDE v2.5 06-Sep-2011 17:18:41

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_smoothness_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_smoothness_OutputFcn, ...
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


% --- Executes just before dialogBox_smoothness is made visible.
function dialogBox_smoothness_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_smoothness (see VARARGIN)

% Choose default command line output for dialogBox_smoothness
handles.ok = true;
handles.MB_state = varargin{1};
handles.doPriorRef = varargin{2};
handles.do3DGeol = varargin{3};
handles.doCover = varargin{4};
handles.doBuffers = varargin{5};
handles.isChargeability = varargin{6};
handles.weightsList = 1;

% Update handles structure
guidata(hObject, handles);

set(handles.gradient_slider, 'Value', handles.MB_state.smoothness.gradientMag / 10);
if handles.doPriorRef
    set(handles.priorRef_checkbox, 'Value', handles.MB_state.smoothness.priorRef);
else
    set(handles.priorRef_checkbox, 'Enable', 'off');
    % If using the prior reference model, then the edge of the data is the
    % edge of the mesh, so of course the gradients will be included in the buffers 
end

set(handles.smthData_edit, 'String', handles.MB_state.smoothness.smthData);

set(handles.smthGeol_edit, 'String', handles.MB_state.smoothness.smthGeolContact);
if ~handles.do3DGeol
    set(handles.smthGeol_text, 'Enable', 'off');
    set(handles.smthGeol_edit, 'Enable', 'off');
end

set(handles.smthCover_edit, 'String', handles.MB_state.smoothness.smthCover);
if ~handles.doCover
    set(handles.smthCover_text, 'Enable', 'off');
    set(handles.smthCover_edit, 'Enable', 'off');
end

set(handles.smthBuffer_edit, 'String', handles.MB_state.smoothness.smthBuffer);
if handles.doBuffers
    set(handles.inBuffers_checkbox, 'Value', handles.MB_state.smoothness.inBuffers);
else
    set(handles.inBuffers_checkbox, 'Enable', 'off');
    set(handles.smthBuffer_text, 'Enable', 'off');
    set(handles.smthBuffer_edit, 'Enable', 'off');
end

set(handles.layerWeights_checkbox, 'Value', handles.MB_state.smoothness.charge.doWeights);
set(handles.topWeight_edit, 'String', handles.MB_state.smoothness.charge.topWeight);
set(handles.decay_edit, 'String', handles.MB_state.smoothness.charge.decay);
set(handles.weightsList_text, 'String', ' ');
handles.topoNames = [{handles.MB_state.topo.models(1:handles.MB_state.topo.num).name}'; 'Load a new topography model...'];
set(handles.topoModel_popupmenu, 'String', handles.topoNames);
set(handles.topoModel_popupmenu, 'Value', handles.MB_state.smoothness.charge.topoModelIndex);

if handles.isChargeability
    % Update handles structure
    guidata(hObject, handles);
    
    update_weightsList_string(hObject, handles);
    
    % Update handles structure
    handles = guidata(hObject);
    
    layerWeights_checkbox_Callback(handles.layerWeights_checkbox, eventdata, handles);
    topoModel_popupmenu_Callback(handles.topoModel_popupmenu, eventdata, handles);
else
    set(handles.layerWeights_checkbox, 'Enable', 'off');
    set(handles.topWeight_text, 'Enable', 'off');
    set(handles.topWeight_edit, 'Enable', 'off');
    set(handles.decay_text, 'Enable', 'off');
    set(handles.decay_edit, 'Enable', 'off');
    set(handles.weightsList_text, 'Enable', 'off');

    set(handles.topoModel_text, 'Enable', 'off');
    set(handles.topoModel_popupmenu, 'Enable', 'off');
    switch_section('layerWeights', false, hObject, handles)
end

% Update handles structure
guidata(hObject, handles);

gradient_slider_Callback(handles.gradient_slider, eventdata, handles);
if handles.doPriorRef
    priorRef_checkbox_Callback(handles.priorRef_checkbox, eventdata, handles);
end

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_smoothness wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_smoothness_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
varargout{3} = handles.weightsList;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

handles.MB_state.smoothness.gradientMag = get(handles.gradient_slider, 'Value') * 10;

if handles.doPriorRef
    handles.MB_state.smoothness.priorRef = get(handles.priorRef_checkbox, 'Value');
end

value = str2double(get(handles.smthData_edit, 'String'));
if isfinite(value) && value >= 0
    if value == 0
        button = questdlg('The smoothness weight assigned to the data edges is set to 0. This may have bizarre effects. Continue?', 'Input warning', 'Yes', 'Cancel', 'Cancel');
        if strcmp(button, 'Cancel')
            return;
        end
    end
    handles.MB_state.smoothness.smthData = get(handles.smthData_edit, 'String');
else
    h = warndlg('The smoothness weight assigned to the data edges is not valid.', 'Input error');
    uiwait(h);
    return;
end

if handles.doBuffers
    if ~handles.MB_state.smoothness.priorRef
        handles.MB_state.smoothness.inBuffers = logical(get(handles.inBuffers_checkbox, 'Value'));
    end
    value = str2double(get(handles.smthBuffer_edit, 'String'));
    if isfinite(value) && value >= 0
        if value == 0
            button = questdlg('The smoothness weight assigned to the buffer edges is set to 0. This may have bizarre effects. Continue?', 'Input warning', 'Yes', 'Cancel', 'Cancel');
            if strcmp(button, 'Cancel')
                return;
            end
        end
        handles.MB_state.smoothness.smthBuffer = get(handles.smthBuffer_edit, 'String');
    else
        h = warndlg('The smoothness weight assigned to the buffer edges is not valid.', 'Input error');
        uiwait(h);
        return;
    end
end

if handles.do3DGeol
    value = str2double(get(handles.smthGeol_edit, 'String'));
    if isfinite(value) && value >= 0
        if value == 0
            button = questdlg('The smoothness weight assigned to geological contacts is set to 0. This may have bizarre effects. Continue?', 'Input warning', 'Yes', 'Cancel', 'Cancel');
            if strcmp(button, 'Cancel')
                return;
            end
        end
        handles.MB_state.smoothness.smthGeolContact = get(handles.smthGeol_edit, 'String');
    else
        h = warndlg('The smoothness weight assigned to geological contacts is not valid.', 'Input error');
        uiwait(h);
        return;
    end
end

if handles.doCover
    value = str2double(get(handles.smthCover_edit, 'String'));
    if isfinite(value) && value >= 0
        if value == 0
            button = questdlg('The smoothness weight assigned to the base of the cover/weathering domain is set to 0. This may have bizarre effects. Continue?', 'Input warning', 'Yes', 'Cancel', 'Cancel');
            if strcmp(button, 'Cancel')
                return;
            end
        end
        handles.MB_state.smoothness.smthCover = get(handles.smthCover_edit, 'String');
    else
        h = warndlg('The smoothness weight assigned to the base of the cover/weathering domain is not valid.', 'Input error');
        uiwait(h);
        return;
    end
end

if handles.isChargeability
    handles.MB_state.smoothness.charge.doWeights = logical(get(handles.layerWeights_checkbox, 'Value'));
    if handles.MB_state.smoothness.charge.doWeights
        value = str2double(get(handles.topWeight_edit, 'String'));
        if ~isfinite(value) || value < 1
            h = warndlg('The smoothness weight assigned to the top layer for the chargeability model must be >= 1.', 'Input error');
            uiwait(h);
            return;
        else
            handles.MB_state.smoothness.charge.topWeight = get(handles.topWeight_edit, 'String');
        end
        
        value = str2double(get(handles.decay_edit, 'String'));
        if ~isfinite(value) || value <= 1
            h = warndlg('The smoothness weight decay factor for the chargeability model must be > 1.', 'Input error');
            uiwait(h);
            return;
        else
            handles.MB_state.smoothness.charge.decay = get(handles.decay_edit, 'String');
        end
    end
    
    handles.MB_state.smoothness.charge.topoModelIndex = get(handles.topoModel_popupmenu, 'Value');
    if handles.MB_state.smoothness.charge.topoModelIndex > handles.MB_state.topo.num,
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


function smthData_edit_Callback(hObject, eventdata, handles)
% hObject    handle to smthData_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of smthData_edit as text
%        str2double(get(hObject,'String')) returns contents of smthData_edit as a double


% --- Executes during object creation, after setting all properties.
function smthData_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to smthData_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function smthCover_edit_Callback(hObject, eventdata, handles)
% hObject    handle to smthCover_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of smthCover_edit as text
%        str2double(get(hObject,'String')) returns contents of smthCover_edit as a double


% --- Executes during object creation, after setting all properties.
function smthCover_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to smthCover_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function smthBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to smthBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of smthBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of smthBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function smthBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to smthBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function smthGeol_edit_Callback(hObject, eventdata, handles)
% hObject    handle to smthGeol_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of smthGeol_edit as text
%        str2double(get(hObject,'String')) returns contents of smthGeol_edit as a double


% --- Executes during object creation, after setting all properties.
function smthGeol_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to smthGeol_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on slider movement.
function gradient_slider_Callback(hObject, eventdata, handles)
% hObject    handle to gradient_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'Value') returns position of slider
%        get(hObject,'Min') and get(hObject,'Max') to determine range of slider
value = get(hObject,'Value') * 10;

set(handles.gradientMagNeg_text, 'String', num2str(-value,'%+.2f'));
set(handles.gradientMagPos_text, 'String', num2str(value,'%+.2f'));

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function gradient_slider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to gradient_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end


% --- Executes on button press in priorRef_checkbox.
function priorRef_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to priorRef_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of priorRef_checkbox
if get(hObject,'Value')
    set(handles.inBuffers_checkbox, 'Enable', 'off');
    set(handles.inBuffers_checkbox, 'ToolTip', 'Since the prior reference model is included in the calculation gradient weights will be computed to the edge of the mesh, including any buffer zones.');
elseif handles.doBuffers
    set(handles.inBuffers_checkbox, 'Enable', 'on');
    set(handles.inBuffers_checkbox, 'ToolTip', '');
end    

% Update handles structure
guidata(hObject, handles);
    

% --- Executes on button press in inBuffers_checkbox.
function inBuffers_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to inBuffers_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of inBuffers_checkbox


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


% --- Executes on button press in layerWeights_checkbox.
function layerWeights_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to layerWeights_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of layerWeights_checkbox

if get(hObject,'Value')
    switch_section('layerWeights', true, hObject, handles);
else
    switch_section('layerWeights', false, hObject, handles);
end

% Update handles structure
guidata(hObject, handles);



function topWeight_edit_Callback(hObject, eventdata, handles)
% hObject    handle to topWeight_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of topWeight_edit as text
%        str2double(get(hObject,'String')) returns contents of topWeight_edit as a double

update_weightsList_string(hObject, handles);


% --- Executes during object creation, after setting all properties.
function topWeight_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to topWeight_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function decay_edit_Callback(hObject, eventdata, handles)
% hObject    handle to decay_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of decay_edit as text
%        str2double(get(hObject,'String')) returns contents of decay_edit as a double

update_weightsList_string(hObject, handles);


% --- Executes during object creation, after setting all properties.
function decay_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to decay_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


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
    case 'layerWeights'
        if turnOn
            set(handles.topWeight_text, 'Enable', 'on');
            set(handles.topWeight_edit, 'Enable', 'on');
            set(handles.decay_text, 'Enable', 'on');
            set(handles.decay_edit, 'Enable', 'on');
            set(handles.weightsList_text, 'Enable', 'on');

            set(handles.topoModel_text, 'Enable', 'on');
            set(handles.topoModel_popupmenu, 'Enable', 'on');
            topoModel_popupmenu_Callback(handles.topoModel_popupmenu, [], handles);
        else
            set(handles.topWeight_text, 'Enable', 'off');
            set(handles.topWeight_edit, 'Enable', 'off');
            set(handles.decay_text, 'Enable', 'off');
            set(handles.decay_edit, 'Enable', 'off');
            set(handles.weightsList_text, 'Enable', 'off');

            set(handles.topoModel_text, 'Enable', 'off');
            set(handles.topoModel_popupmenu, 'Enable', 'off');
            switch_section('newTopo', false, hObject, handles);
        end
end

% Update handles structure
guidata(hObject, handles);

function update_weightsList_string(hObject, handles)

topWeight = str2double(get(handles.topWeight_edit, 'String'));
decay = str2double(get(handles.decay_edit, 'String'));
if ~isfinite(topWeight) || ~isfinite(decay) || topWeight <= 1 || decay <= 1
    set(handles.weightsList_text, 'String', 'X-Y smoothness weights for all layers = 1');
else
%     nLayers = log10(topWeight) / log10(decay);
    i = 1;
    list(i) = topWeight;
    val = list(i) ./ decay;
    while val > 1,
        i = i + 1;
        list(i) = val;
        val = list(i) ./ decay;
    end

    str = sprintf('%g', list(1));
    for i = 2:length(list)
        if length(str) > 45 && list(i) > 1
            str = sprintf('%s, %g, ...', str, list(i));
            break
        end
        str = sprintf('%s, %g', str, list(i));
    end
    set(handles.weightsList_text, 'String', sprintf('%d layers with X-Y smoothness weights = %s', length(list), str));
    handles.weightsList = list;
end

% Update handles structure
guidata(hObject, handles);
