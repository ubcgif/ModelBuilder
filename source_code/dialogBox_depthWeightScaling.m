function varargout = dialogBox_depthWeightScaling(varargin)
% DIALOGBOX_DEPTHWEIGHTSCALING MATLAB code for dialogBox_depthWeightScaling.fig
%      DIALOGBOX_DEPTHWEIGHTSCALING, by itself, creates a new DIALOGBOX_DEPTHWEIGHTSCALING or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_DEPTHWEIGHTSCALING returns the handle to a new DIALOGBOX_DEPTHWEIGHTSCALING or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_DEPTHWEIGHTSCALING('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_DEPTHWEIGHTSCALING.M with the given input arguments.
%
%      DIALOGBOX_DEPTHWEIGHTSCALING('Property','Value',...) creates a new DIALOGBOX_DEPTHWEIGHTSCALING or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_depthWeightScaling_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_depthWeightScaling_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_depthWeightScaling

% Last Modified by GUIDE v2.5 30-Aug-2011 13:36:44

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_depthWeightScaling_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_depthWeightScaling_OutputFcn, ...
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


% --- Executes just before dialogBox_depthWeightScaling is made visible.
function dialogBox_depthWeightScaling_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_depthWeightScaling (see VARARGIN)

% Choose default command line output for dialogBox_depthWeightScaling
handles.ok = true;
handles.MB_state = varargin{1};
handles.doBuffers = varargin{2};
handles.lists = varargin{3};
handles.nCellsTotal = varargin{4};
handles.weights = [];

set(handles.whichWeights_popupmenu, 'String', handles.lists.whichWeights);
set(handles.whichWeights_popupmenu, 'Value', min(handles.MB_state.weigthScaling.whichWeights, length(handles.lists.whichWeights)));
set(handles.type_popupmenu, 'String', handles.lists.type);
set(handles.type_popupmenu, 'Value', min(handles.MB_state.weigthScaling.type, length(handles.lists.type)));
set(handles.inBuffers_popupmenu, 'String', handles.lists.inBuffers);
set(handles.inBuffers_popupmenu, 'Value', handles.MB_state.weigthScaling.inBuffers);
if ~handles.doBuffers
    set(handles.inBuffers_text, 'Enable', 'off');
    set(handles.inBuffers_popupmenu, 'Enable', 'off');
end
set(handles.depthFile_edit, 'String', handles.MB_state.weigthScaling.depthFile);
set(handles.distFile_edit, 'String', handles.MB_state.weigthScaling.distFile);

% Update handles structure
guidata(hObject, handles);

whichWeights_popupmenu_Callback(handles.whichWeights_popupmenu, eventdata, handles);
type_popupmenu_Callback(handles.type_popupmenu, eventdata, handles);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_depthWeightScaling wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_depthWeightScaling_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
varargout{3} = handles.weights;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on selection change in whichWeights_popupmenu.
function whichWeights_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to whichWeights_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns whichWeights_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from whichWeights_popupmenu

val = get(hObject,'Value');

if val == 1
    set(handles.type_text, 'Enable', 'off');
    set(handles.type_popupmenu, 'Enable', 'off');
    set(handles.inBuffers_text, 'Enable', 'off');
    set(handles.inBuffers_popupmenu, 'Enable', 'off');
    set(handles.depthFile_text, 'Enable', 'off');
    set(handles.depthFile_edit, 'Enable', 'off');
    set(handles.depthFile_pushbutton, 'Enable', 'off');
    set(handles.distFile_text, 'Enable', 'off');
    set(handles.distFile_edit, 'Enable', 'off');
    set(handles.distFile_pushbutton, 'Enable', 'off');
else
    set(handles.type_text, 'Enable', 'on');
    set(handles.type_popupmenu, 'Enable', 'on');
    type = get(handles.type_popupmenu, 'Value');
%     if val < 3
%         % Remove the Hybrid option from the type_popupmenu
%         set(handles.type_popupmenu, 'String', handles.lists.type(1:2));
%         if type > 2
%             set(handles.type_popupmenu, 'Value', 1);
%         end
%     else
        set(handles.type_popupmenu, 'String', handles.lists.type);
        set(handles.type_popupmenu, 'Value', min(type, length(handles.lists.type)));
%     end
    if handles.doBuffers
        set(handles.inBuffers_text, 'Enable', 'on');
        set(handles.inBuffers_popupmenu, 'Enable', 'on');
    end

    % Update handles structure
    guidata(hObject, handles);

    type_popupmenu_Callback(handles.type_popupmenu, eventdata, handles);
end    

% Update handles structure
guidata(hObject, handles);
    
% --- Executes during object creation, after setting all properties.
function whichWeights_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to whichWeights_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in inBuffers_popupmenu.
function inBuffers_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to inBuffers_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns inBuffers_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from inBuffers_popupmenu


% --- Executes during object creation, after setting all properties.
function inBuffers_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to inBuffers_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in type_popupmenu.
function type_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to type_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns type_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from type_popupmenu
type = get(hObject,'Value');
if type == 2 || type == 3
    set(handles.depthFile_text, 'Enable', 'on');
    set(handles.depthFile_edit, 'Enable', 'on');
    set(handles.depthFile_pushbutton, 'Enable', 'on');
else
    set(handles.depthFile_text, 'Enable', 'off');
    set(handles.depthFile_edit, 'Enable', 'off');
    set(handles.depthFile_pushbutton, 'Enable', 'off');
end
if type == 1 || type == 3
    set(handles.distFile_text, 'Enable', 'on');
    set(handles.distFile_edit, 'Enable', 'on');
    set(handles.distFile_pushbutton, 'Enable', 'on');
else
    set(handles.distFile_text, 'Enable', 'off');
    set(handles.distFile_edit, 'Enable', 'off');
    set(handles.distFile_pushbutton, 'Enable', 'off');
end

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function type_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to type_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Update handles structure
guidata(hObject, handles);

handles.MB_state.weigthScaling.whichWeights = get(handles.whichWeights_popupmenu, 'Value');
if handles.MB_state.weigthScaling.whichWeights == 1
    % Update handles structure
    guidata(hObject, handles);
    uiresume(handles.figure1);
    return;
end

if handles.doBuffers
    handles.MB_state.weigthScaling.inBuffers = get(handles.inBuffers_popupmenu, 'Value');
end

handles.MB_state.weigthScaling.type = get(handles.type_popupmenu, 'Value');
% if handles.MB_state.weigthScaling.type == 3 && handles.MB_state.weigthScaling.whichWeights < 3
%     h = errordlg('Hybrid weight scaling is only available if both smallness and smoothness weights are being used.', 'Input error');
%     uiwait(h);
%     return;
% end

if handles.MB_state.weigthScaling.type == 2 || handles.MB_state.weigthScaling.type == 3
    handles.MB_state.weigthScaling.depthFile = get(handles.depthFile_edit, 'String');
    if exist(handles.MB_state.weigthScaling.depthFile, 'file') ~= 2
        h = warndlg('Specified depth weight model file does not exist.', 'Input error');
        uiwait(h);
        depthFile_pushbutton_Callback(hObject, eventdata, handles);
        return
    end
	handles.weights.depthWtz = load(handles.MB_state.weigthScaling.depthFile);
    if numel(handles.weights.depthWtz) ~= handles.nCellsTotal
        h = errordlg(sprintf('The specified depth weight file does not match the current model mesh. The weights file has %d cells instead of the expected %d cells.', numel(handles.weights.depthWtz), handles.nCellsTotal), 'Input error');
        uiwait(h);
        return;
    end
end

if handles.MB_state.weigthScaling.type == 1 || handles.MB_state.weigthScaling.type == 3
    handles.MB_state.weigthScaling.distFile = get(handles.distFile_edit, 'String');
    if exist(handles.MB_state.weigthScaling.distFile, 'file') ~= 2
        h = warndlg('Specified distance weight model file does not exist.', 'Input error');
        uiwait(h);
        distFile_pushbutton_Callback(hObject, eventdata, handles);
        return
    end
	handles.weights.distWtz = load(handles.MB_state.weigthScaling.distFile);
    if numel(handles.weights.distWtz) ~= handles.nCellsTotal
        h = errordlg(sprintf('The specified distance weight file does not match the current model mesh. The weights file has %d cells instead of the expected %d cells.', numel(handles.weights.distWtz), handles.nCellsTotal), 'Input error');
        uiwait(h);
        return;
    end
end

% Update handles structure
guidata(hObject, handles);

uiresume(handles.figure1);

% --- Executes on button press in quit_pushbutton.
function quit_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to quit_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
uiresume(handles.figure1);



function depthFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to depthFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of depthFile_edit as text
%        str2double(get(hObject,'String')) returns contents of depthFile_edit as a double


% --- Executes during object creation, after setting all properties.
function depthFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to depthFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in depthFile_pushbutton.
function depthFile_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to depthFile_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.depthFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt'}, 'Depth weight model file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.depthFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function distFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to distFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of distFile_edit as text
%        str2double(get(hObject,'String')) returns contents of distFile_edit as a double


% --- Executes during object creation, after setting all properties.
function distFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to distFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in distFile_pushbutton.
function distFile_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to distFile_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.distFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt'}, 'Distance weight model file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.distFile_edit,'String',fullfile(pathname, filename));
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
