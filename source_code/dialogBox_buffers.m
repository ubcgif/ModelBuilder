function varargout = dialogBox_buffers(varargin)
% DIALOGBOX_BUFFERS MATLAB code for dialogBox_buffers.fig
%      DIALOGBOX_BUFFERS, by itself, creates a new DIALOGBOX_BUFFERS or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_BUFFERS returns the handle to a new DIALOGBOX_BUFFERS or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_BUFFERS('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_BUFFERS.M with the given input arguments.
%
%      DIALOGBOX_BUFFERS('Property','Value',...) creates a new DIALOGBOX_BUFFERS or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_buffers_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_buffers_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_buffers

% Last Modified by GUIDE v2.5 22-Feb-2012 15:25:23

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_buffers_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_buffers_OutputFcn, ...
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


% --- Executes just before dialogBox_buffers is made visible.
function dialogBox_buffers_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_buffers (see VARARGIN)

% Choose default command line output for dialogBox_buffers
handles.MB_state = varargin{1};
handles.doPaint = varargin{2};
handles.doBounds = varargin{3};
handles.needDefaultEllipsoid = varargin{4};

% Set default values
set(handles.refMethod_popupmenu, 'Value', handles.MB_state.buffer.refMethod);
set(handles.useDefaultWs_checkbox, 'Value', handles.MB_state.buffer.useDefaultWs);
if handles.doBounds
    set(handles.boundsMethod_popupmenu, 'Value', handles.MB_state.buffer.boundsMethod);
else
    set(handles.boundsMethod_popupmenu, 'Value', handles.MB_state.buffer.boundsMethod);
    set(handles.boundsMethod_text, 'Enable', 'off');
    set(handles.boundsMethod_popupmenu, 'Enable', 'off');
end

set(handles.strike_edit, 'String', handles.MB_state.buffer.strike);
set(handles.dip_edit, 'String', handles.MB_state.buffer.dip);
set(handles.pitch_edit, 'String', handles.MB_state.buffer.pitch);
set(handles.intAxis_edit, 'String', handles.MB_state.buffer.intAxis);
set(handles.minorAxis_edit, 'String', handles.MB_state.buffer.minorAxis);
if ~handles.needDefaultEllipsoid
    set(handles.strike_edit, 'Enable', 'off');
    set(handles.dip_edit, 'Enable', 'off');
    set(handles.pitch_edit, 'Enable', 'off');
    set(handles.intAxis_edit, 'Enable', 'off');
    set(handles.minorAxis_edit, 'Enable', 'off');
    set(handles.surfaceSampsBuffer_edit, 'Enable', 'off');
    colormap(handles.ellipsoid_axes, 'gray');
    rotate3d(handles.ellipsoid_axes, 'off');
end

set(handles.surfaceSampsBuffer_edit, 'String', handles.MB_state.buffer.size.surfaceSamps);
if ~handles.doPaint.surfaceSamples
    set(handles.surfaceSampsBuffer_edit, 'Enable', 'off');
    set(handles.surfaceSampsBuffer_text, 'Enable', 'off');
end 

set(handles.drillingPropsBuffer_edit, 'String', handles.MB_state.buffer.size.drillingProps);
if ~handles.doPaint.drillingSamples
    set(handles.drillingPropsBuffer_edit, 'Enable', 'off');
    set(handles.drillingPropsBuffer_text, 'Enable', 'off');
end 

set(handles.drillingLogsBuffer_edit, 'String', handles.MB_state.buffer.size.drillingLogs);
if ~handles.doPaint.drillingLogs
    set(handles.drillingLogsBuffer_edit, 'Enable', 'off');
    set(handles.drillingLogsBuffer_text, 'Enable', 'off');
end    
set(handles.outcropBuffer_edit, 'String', handles.MB_state.buffer.size.outcropMap);
if ~handles.doPaint.outcropMap
    set(handles.outcropBuffer_edit, 'Enable', 'off');
    set(handles.outcropBuffer_text, 'Enable', 'off');
end

set(handles.basementBuffer_edit, 'String', handles.MB_state.buffer.size.basementMap);
if ~handles.doPaint.basementMap
    set(handles.basementBuffer_edit, 'Enable', 'off');
    set(handles.basementBuffer_text, 'Enable', 'off');
end

set(handles.crossSectionBuffer_edit, 'String', handles.MB_state.buffer.size.crossSections);
if ~handles.doPaint.seismic
    set(handles.crossSectionBuffer_edit, 'Enable', 'off');
    set(handles.crossSectionBuffer_text, 'Enable', 'off');
end    

% Validate logic

plotEllipse(handles);

handles.ok = true;

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_buffers wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_buffers_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;
varargout{3} = get(handles.refMethod_popupmenu,'String');
varargout{4} = get(handles.boundsMethod_popupmenu,'String');

% The figure can be deleted now
delete(handles.figure1);



% --- Executes on selection change in refMethod_popupmenu.
function refMethod_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to refMethod_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns refMethod_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from refMethod_popupmenu


% --- Executes during object creation, after setting all properties.
function refMethod_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to refMethod_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on selection change in boundsMethod_popupmenu.
function boundsMethod_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to boundsMethod_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns boundsMethod_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from boundsMethod_popupmenu


% --- Executes during object creation, after setting all properties.
function boundsMethod_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to boundsMethod_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function surfaceSampsBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to surfaceSampsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of surfaceSampsBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of surfaceSampsBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function surfaceSampsBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to surfaceSampsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function drillingPropsBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillingPropsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillingPropsBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of drillingPropsBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function drillingPropsBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillingPropsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function drillingLogsBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to drillingLogsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of drillingLogsBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of drillingLogsBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function drillingLogsBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to drillingLogsBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function outcropBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to outcropBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of outcropBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of outcropBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function outcropBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to outcropBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function basementBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to basementBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of basementBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of basementBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function basementBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to basementBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function crossSectionBuffer_edit_Callback(hObject, eventdata, handles)
% hObject    handle to crossSectionBuffer_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of crossSectionBuffer_edit as text
%        str2double(get(hObject,'String')) returns contents of crossSectionBuffer_edit as a double


% --- Executes during object creation, after setting all properties.
function crossSectionBuffer_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to crossSectionBuffer_edit (see GCBO)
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

handles.MB_state.buffer.refMethod = get(handles.refMethod_popupmenu, 'Value');
handles.MB_state.buffer.useDefaultWs = get(handles.useDefaultWs_checkbox, 'Value');
if handles.doBounds
    handles.MB_state.buffer.boundsMethod = get(handles.boundsMethod_popupmenu, 'Value');
end

strike = str2double(get(handles.strike_edit, 'String'));
if isfinite(strike) && strike >= 0.0 && strike <= 360.0,
    handles.MB_state.buffer.strike = get(handles.strike_edit, 'String');
else
    h = warndlg('The buffer strike orientation must be between 0 and 360.', 'Input error');
    uiwait(h);
    return
end

dip = str2double(get(handles.dip_edit, 'String'));
if isfinite(dip) && dip >= 0 && dip <= 90.0,
    handles.MB_state.buffer.dip = get(handles.dip_edit, 'String');
else
    h = warndlg('The buffer dip orientation must be between 0 and 90.', 'Input error');
    uiwait(h);
    return
end

pitch = str2double(get(handles.pitch_edit, 'String'));
if isfinite(pitch) && pitch >= 0 && pitch <= 180.0,
    handles.MB_state.buffer.pitch = get(handles.pitch_edit, 'String');
else
    h = warndlg('The buffer pitch orientation must be between 0 and 180.', 'Input error');
    uiwait(h);
    return
end

intAxis = str2double(get(handles.intAxis_edit, 'String'));
if isfinite(intAxis) && intAxis >= 0 && intAxis <= 1.0,
    handles.MB_state.buffer.intAxis = get(handles.intAxis_edit, 'String');
else
    h = warndlg('The buffer intermediate axis length must be between 0 and 1.', 'Input error');
    uiwait(h);
    return
end

minorAxis = str2double(get(handles.minorAxis_edit, 'String'));
if isfinite(minorAxis) && minorAxis >= 0 && minorAxis <= 1.0,
    handles.MB_state.buffer.minorAxis = get(handles.minorAxis_edit, 'String');
else
    h = warndlg('The buffer minor axis length must be between 0 and 1.', 'Input error');
    uiwait(h);
    return
end

if handles.doPaint.surfaceSamples
    distance = str2double(get(handles.surfaceSampsBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.surfaceSamps = get(handles.surfaceSampsBuffer_edit, 'String');
    else
        h = warndlg('The surface sample buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end 

if handles.doPaint.drillingSamples
    distance = str2double(get(handles.drillingPropsBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.drillingProps = get(handles.drillingPropsBuffer_edit, 'String');
    else
        h = warndlg('The drilling measurements buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end 

if handles.doPaint.drillingLogs
    distance = str2double(get(handles.drillingLogsBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.drillingLogs = get(handles.drillingLogsBuffer_edit, 'String');
    else
        h = warndlg('The drilling geology logs buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end    

if handles.doPaint.outcropMap
    distance = str2double(get(handles.outcropBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.outcropMap = get(handles.outcropBuffer_edit, 'String');
    else
        h = warndlg('The outcrop map buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end

if handles.doPaint.basementMap
    distance = str2double(get(handles.basementBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.basementMap = get(handles.basementBuffer_edit, 'String');
    else
        h = warndlg('The basement map buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end

if handles.doPaint.seismic
    distance = str2double(get(handles.crossSectionBuffer_edit, 'String'));
    if isfinite(distance) && distance >= 0,
        handles.MB_state.buffer.size.crossSections = get(handles.crossSectionBuffer_edit, 'String');
    else
        h = warndlg('The cross sections buffer size must be >= 0 m.', 'Input error');
        uiwait(h);
        return
    end
end    

% Update handles structure
guidata(hObject, handles);

% Use UIRESUME instead of delete because the OutputFcn needs
% to get the updated handles structure.
uiresume(handles.figure1)

% --- Executes on button press in quit_pushbutton.
function quit_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to quit_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
uiresume(handles.figure1)


function strike_edit_Callback(hObject, eventdata, handles)
% hObject    handle to strike_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of strike_edit as text
%        str2double(get(hObject,'String')) returns contents of strike_edit as a double


% --- Executes during object creation, after setting all properties.
function strike_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to strike_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function dip_edit_Callback(hObject, eventdata, handles)
% hObject    handle to dip_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of dip_edit as text
%        str2double(get(hObject,'String')) returns contents of dip_edit as a double


% --- Executes during object creation, after setting all properties.
function dip_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to dip_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function pitch_edit_Callback(hObject, eventdata, handles)
% hObject    handle to pitch_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of pitch_edit as text
%        str2double(get(hObject,'String')) returns contents of pitch_edit as a double


% --- Executes during object creation, after setting all properties.
function pitch_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to pitch_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function intAxis_edit_Callback(hObject, eventdata, handles)
% hObject    handle to intAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of intAxis_edit as text
%        str2double(get(hObject,'String')) returns contents of intAxis_edit as a double

plotEllipse(handles);


% --- Executes during object creation, after setting all properties.
function intAxis_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to intAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function minorAxis_edit_Callback(hObject, eventdata, handles)
% hObject    handle to minorAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of minorAxis_edit as text
%        str2double(get(hObject,'String')) returns contents of minorAxis_edit as a double

plotEllipse(handles);


% --- Executes during object creation, after setting all properties.
function minorAxis_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to minorAxis_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in useDefaultWs_checkbox.
function useDefaultWs_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to useDefaultWs_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of useDefaultWs_checkbox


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

% --- Executes during object creation, after setting all properties.
function plotEllipse(handles)

intAxis = str2double(get(handles.intAxis_edit,'String'));
minorAxis = str2double(get(handles.minorAxis_edit,'String'));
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


% --- Executes during object creation, after setting all properties.
function figure1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

width = [489, 417];   
fig = gcbo;
old_units = get(fig,'Units');
set(fig,'Units','pixels');
figpos = get(fig,'Position');
figpos(3:4) = width;
set(fig,'Position',figpos);
set(fig,'Units',old_units);
movegui('center');
