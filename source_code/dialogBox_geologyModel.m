function varargout = dialogBox_geologyModel(varargin)
% DIALOGBOX_GEOLOGYMODEL MATLAB code for dialogBox_geologyModel.fig
%      DIALOGBOX_GEOLOGYMODEL, by itself, creates a new DIALOGBOX_GEOLOGYMODEL or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_GEOLOGYMODEL returns the handle to a new DIALOGBOX_GEOLOGYMODEL or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_GEOLOGYMODEL('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_GEOLOGYMODEL.M with the given input arguments.
%
%      DIALOGBOX_GEOLOGYMODEL('Property','Value',...) creates a new DIALOGBOX_GEOLOGYMODEL or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_geologyModel_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_geologyModel_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_geologyModel

% Last Modified by GUIDE v2.5 10-Nov-2011 12:12:19

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_geologyModel_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_geologyModel_OutputFcn, ...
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


% --- Executes just before dialogBox_geologyModel is made visible.
function dialogBox_geologyModel_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_geologyModel (see VARARGIN)

% Choose default command line output for dialogBox_geologyModel
handles.ok = true;
handles.MB_state = varargin{1};
handles.numCells = varargin{2};
handles.model = [];

set(handles.modelFile_edit, 'String', handles.MB_state.data.geology.modelFilename);
set(handles.defFile_edit, 'String', handles.MB_state.data.geology.defFilename);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_geologyModel wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_geologyModel_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
varargout{3} = handles.model;

delete(handles.figure1);

% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
handles.MB_state.data.geology.modelFilename = get(handles.modelFile_edit, 'String');
if exist(handles.MB_state.data.geology.modelFilename, 'file') ~= 2
    h = warndlg('Specified geology model file does not exist.', 'Input error');
    uiwait(h);
    modelFile_pushbutton_Callback(hObject, eventdata, handles);
    return
end

handles.model = load(handles.MB_state.data.geology.modelFilename);
if numel(handles.model) ~= handles.numCells
    h = errordlg(sprintf('The specified geology model file does not match the current model mesh. The geology model file has %d cells instead of the expected %d cells.', numel(handles.model) ~= handles.numCells), 'Input error');
    uiwait(h);
    return
end

handles.MB_state.data.geology.defFilename = get(handles.defFile_edit, 'String');
if exist(handles.MB_state.data.geology.defFilename, 'file') ~= 2
    h = warndlg('Specified geology definition file does not exist.', 'Input error');
    uiwait(h);
    defFile_pushbutton_Callback(hObject, eventdata, handles);
    return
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



function modelFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to modelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of modelFile_edit as text
%        str2double(get(hObject,'String')) returns contents of modelFile_edit as a double


% --- Executes during object creation, after setting all properties.
function modelFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to modelFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in modelFile_pushbutton.
function modelFile_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to modelFile_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.modelFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, '3D geology UBC-GIF model file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.modelFile_edit,'String',fullfile(pathname, filename));
end

% Update handles structure
guidata(hObject, handles);



function defFile_edit_Callback(hObject, eventdata, handles)
% hObject    handle to defFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of defFile_edit as text
%        str2double(get(hObject,'String')) returns contents of defFile_edit as a double


% --- Executes during object creation, after setting all properties.
function defFile_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to defFile_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in defFile_pushbutton.
function defFile_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to defFile_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.defFile_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.txt';'*.*'}, '3D geology definition text file',defaultPath);
if(isequal(filename,0))
    return;
else
    set(handles.defFile_edit,'String',fullfile(pathname, filename));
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
