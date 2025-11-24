function varargout = dialogBox_sampling(varargin)
% DIALOGBOX_SAMPLING MATLAB code for dialogBox_sampling.fig
%      DIALOGBOX_SAMPLING, by itself, creates a new DIALOGBOX_SAMPLING or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_SAMPLING returns the handle to a new DIALOGBOX_SAMPLING or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_SAMPLING('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_SAMPLING.M with the given input arguments.
%
%      DIALOGBOX_SAMPLING('Property','Value',...) creates a new DIALOGBOX_SAMPLING or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_sampling_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_sampling_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_sampling

% Last Modified by GUIDE v2.5 10-Aug-2011 09:02:44

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_sampling_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_sampling_OutputFcn, ...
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


% --- Executes just before dialogBox_sampling is made visible.
function dialogBox_sampling_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_sampling (see VARARGIN)

% Choose default command line output for dialogBox_sampling
handles.ok = true;
handles.MB_state = varargin{1};
handles.doPaint = varargin{2};
handles.doBounds = varargin{3};
handles.cellSizeMode = varargin{4};
handles.cellSize3D = varargin{5};
handles.nBlocks = 1;

set(handles.pointMerge_popupmenu, 'Value', handles.MB_state.sampling.mergePointsMethod);
set(handles.boundsConf_popupmenu, 'Value', handles.MB_state.sampling.boundsConf);

set(handles.blockSize_slider, 'Min', 0.03 ./ handles.cellSizeMode);
set(handles.blockSize_slider, 'SliderStep', [1 10] ./ (handles.cellSizeMode - 0.03));
set(handles.blockSize_slider, 'Value', str2double(handles.MB_state.sampling.blockWidth) ./ handles.cellSizeMode);
set(handles.blockSize_edit, 'String', handles.MB_state.sampling.blockWidth);
set(handles.samplesPerCell_text, 'String', ' ');

set(handles.blockThreshold_slider, 'Min', 0.0);
set(handles.blockThreshold_slider, 'Max', 1.0);
set(handles.blockThreshold_slider, 'Value', str2double(handles.MB_state.sampling.blockThreshold) / 100);
set(handles.blockThreshold_edit, 'String', handles.MB_state.sampling.blockThreshold);
set(handles.numBlocksPerCell_text, 'String', ' ');

if ~handles.doPaint.surfaceSamples && ~handles.doPaint.drillingSamples
    if ~handles.doPaint.drillingLogs
        set(handles.pointMerge_text, 'Enable', 'off');
        set(handles.pointMerge_popupmenu, 'Enable', 'off');
    end
    set(handles.boundsConf_text, 'Enable', 'off');
    set(handles.boundsConf_popupmenu, 'Enable', 'off');
end
if ~(handles.doPaint.surfaceSamples || handles.doPaint.drillingSamples || handles.doPaint.drillingLogs)
    set(handles.sampling_text, 'Enable', 'off');
    set(handles.blockSize_text, 'Enable', 'off');
    set(handles.blockSize_text2, 'Enable', 'off');
    set(handles.blockSize_slider, 'Enable', 'off');
    set(handles.blockSize_edit, 'Enable', 'off');
    set(handles.samplesPerCell_text, 'Enable', 'off');

    set(handles.blockThreshold_text, 'Enable', 'off');
    set(handles.blockThreshold_text2, 'Enable', 'off');
    set(handles.blockThreshold_slider, 'Enable', 'off');
    set(handles.blockThreshold_edit, 'Enable', 'off');
    set(handles.numBlocksPerCell_text, 'Enable', 'off');
end
if ~handles.doBounds
    set(handles.boundsConf_text, 'Enable', 'off');
    set(handles.boundsConf_popupmenu, 'Enable', 'off');
    set(handles.blockThreshold_text, 'Enable', 'off');
    set(handles.blockThreshold_text2, 'Enable', 'off');
    set(handles.blockThreshold_slider, 'Enable', 'off');
    set(handles.blockThreshold_edit, 'Enable', 'off');
    set(handles.numBlocksPerCell_text, 'Enable', 'off');
end

handles.nBlocks = round(prod(handles.cellSize3D ./ str2double(handles.MB_state.sampling.blockWidth)));

% Update handles structure
guidata(hObject, handles);

updateNumBlocks(hObject, handles);
updateSampledBlocks(hObject, handles);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_sampling wait for user response (see UIRESUME)
uiwait(handles.figure1);

% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_sampling_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
varargout{3} = get(handles.pointMerge_popupmenu,'String');
varargout{4} = handles.nBlocks;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on slider movement.
function blockSize_slider_Callback(hObject, eventdata, handles)
% hObject    handle to blockSize_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'Value') returns position of slider
%        get(hObject,'Min') and get(hObject,'Max') to determine range of slider
value = get(hObject,'Value') * handles.cellSizeMode;

set(handles.blockSize_edit, 'String', num2str(value,'%.3g'));

handles.nBlocks = round(prod(handles.cellSize3D ./ value));

% Update handles structure
guidata(hObject, handles);

updateNumBlocks(hObject, handles);
updateSampledBlocks(hObject, handles);

% --- Executes during object creation, after setting all properties.
function blockSize_slider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to blockSize_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end


% --- Executes on slider movement.
function blockThreshold_slider_Callback(hObject, eventdata, handles)
% hObject    handle to blockThreshold_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'Value') returns position of slider
%        get(hObject,'Min') and get(hObject,'Max') to determine range of slider
value = round(get(hObject,'Value') * 100);
set(handles.blockThreshold_edit, 'String', num2str(value,'%d'));

% Update handles structure
guidata(hObject, handles);

updateSampledBlocks(hObject, handles);



% --- Executes during object creation, after setting all properties.
function blockThreshold_slider_CreateFcn(hObject, eventdata, handles)
% hObject    handle to blockThreshold_slider (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: slider controls usually have a light gray background.
if isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor',[.9 .9 .9]);
end



function blockSize_edit_Callback(hObject, eventdata, handles)
% hObject    handle to blockSize_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of blockSize_edit as text
%        str2double(get(hObject,'String')) returns contents of blockSize_edit as a double

value_old = str2double(get(hObject,'String')) / handles.cellSizeMode;
value = max(value_old, get(handles.blockSize_slider, 'Min'));
value = min(value, get(handles.blockSize_slider, 'Max'));

if value_old ~= value
    set(handles.blockSize_edit, 'String', num2str(value * handles.cellSizeMode, '%3g'));
end
set(handles.blockSize_slider, 'Value', value);

handles.nBlocks = round(prod(handles.cellSize3D ./ (value .* handles.cellSizeMode)));

updateNumBlocks(hObject, handles);
updateSampledBlocks(hObject, handles);

% Update handles structure
guidata(hObject, handles);


% --- Executes during object creation, after setting all properties.
function blockSize_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to blockSize_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function blockThreshold_edit_Callback(hObject, eventdata, handles)
% hObject    handle to blockThreshold_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of blockThreshold_edit as text
%        str2double(get(hObject,'String')) returns contents of blockThreshold_edit as a double

value = str2double(get(hObject,'String')) / 100;

value = max(value, get(handles.blockThreshold_slider, 'Min'));
value = min(value, get(handles.blockThreshold_slider, 'Max'));

set(handles.blockThreshold_slider, 'Value', value);
set(handles.blockThreshold_edit, 'String', num2str(round(value * 100), '%d'));

% Update handles structure
guidata(hObject, handles);

updateSampledBlocks(hObject, handles);


% --- Executes during object creation, after setting all properties.
function blockThreshold_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to blockThreshold_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in pointMerge_popupmenu.
function pointMerge_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to pointMerge_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns pointMerge_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from pointMerge_popupmenu


% --- Executes during object creation, after setting all properties.
function pointMerge_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to pointMerge_popupmenu (see GCBO)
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

if handles.doPaint.surfaceSamples || handles.doPaint.drillingSamples
    if handles.doPaint.drillingLogs
        handles.MB_state.sampling.mergePointsMethod = get(handles.pointMerge_popupmenu, 'Value');
    end
    if handles.doBounds
        handles.MB_state.sampling.boundsConf = get(handles.boundsConf_popupmenu, 'Value');
    end
end

if handles.doPaint.drillingLogs || handles.doPaint.surfaceSamples || handles.doPaint.drillingSamples
    handles.MB_state.sampling.blockWidth = get(handles.blockSize_edit, 'String');
    handles.MB_state.sampling.blockThreshold = get(handles.blockThreshold_edit, 'String');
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


% --- Executes on selection change in boundsConf_popupmenu.
function boundsConf_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to boundsConf_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns boundsConf_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from boundsConf_popupmenu


% --- Executes during object creation, after setting all properties.
function boundsConf_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to boundsConf_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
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

function updateSampledBlocks(hObject, handles)

sampledBlocks = max(round(handles.nBlocks * get(handles.blockThreshold_slider, 'Value')), 1);
if sampledBlocks < 1e6
    number = sprintf('>%d', sampledBlocks);
else
    number = '> a million';
end    
if sampledBlocks == 1
    plural = '';
else
    plural = 's';
end
set(handles.numBlocksPerCell_text, 'String', sprintf('(%s block%s needed)', number, plural));

% Update handles structure
guidata(hObject, handles);

function updateNumBlocks(hObject, handles)

if handles.nBlocks < 1e6
    number = sprintf('~%d', handles.nBlocks);
else
    number = '> a million';
end    
if handles.nBlocks == 1
    plural = '';
else
    plural = 's';
end
set(handles.samplesPerCell_text, 'String', sprintf('(%s block%s per cell)', number, plural));
if handles.nBlocks < 30
    set(handles.samplesPerCell_text, 'ForegroundColor', 'r');
else
    set(handles.samplesPerCell_text, 'ForegroundColor', 'k');
end
% Update handles structure
guidata(hObject, handles);
