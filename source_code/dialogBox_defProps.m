function varargout = dialogBox_defProps(varargin)
% DIALOGBOX_DEFPROPS MATLAB code for dialogBox_defProps.fig
%      DIALOGBOX_DEFPROPS, by itself, creates a new DIALOGBOX_DEFPROPS or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_DEFPROPS returns the handle to a new DIALOGBOX_DEFPROPS or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_DEFPROPS('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_DEFPROPS.M with the given input arguments.
%
%      DIALOGBOX_DEFPROPS('Property','Value',...) creates a new DIALOGBOX_DEFPROPS or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_defProps_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_defProps_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_defProps

% Last Modified by GUIDE v2.5 13-May-2011 09:18:38

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_defProps_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_defProps_OutputFcn, ...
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


% --- Executes just before dialogBox_defProps is made visible.
function dialogBox_defProps_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_defProps (see VARARGIN)

% Choose default command line output for dialogBox_defProps
handles.ok = true;
handles.data = varargin{1};
handles.doBounds = varargin{2};
setappdata(handles.figure1,'data_property',handles.data);

set(handles.propertyName_text, 'String', sprintf('Default properties for: %s', handles.data.namesList{handles.data.index}));
set(handles.minCutoff_edit, 'String', handles.data.minCutoff{handles.data.index});
set(handles.maxCutoff_edit, 'String', handles.data.maxCutoff{handles.data.index});
set(handles.convFact_edit, 'String', handles.data.conversionFactor{handles.data.index});
set(handles.ref_edit, 'String', handles.data.background{handles.data.index});
set(handles.usePriorRefModel_checkbox, 'Value', handles.data.usePriorModel);
set(handles.priorRefModel_edit, 'String', handles.data.priorModelName);
set(handles.smallness_edit, 'String', handles.data.defaultWs);
set(handles.lowerBound_edit, 'String', handles.data.lowerBound{handles.data.index});
set(handles.upperBound_edit, 'String', handles.data.upperBound{handles.data.index});

if ~handles.doBounds
    set(handles.lowerBound_edit, 'Enable', 'off');
    set(handles.upperBound_edit, 'Enable', 'off');
end

usePriorRefModel_checkbox_Callback(handles.usePriorRefModel_checkbox, eventdata, handles);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_defProps wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_defProps_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.data;

% The figure can be deleted now
delete(handles.figure1);



function edit1_Callback(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit1 as text
%        str2double(get(hObject,'String')) returns contents of edit1 as a double


% --- Executes during object creation, after setting all properties.
function edit1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in pushbutton1.
function pushbutton1_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit2_Callback(hObject, eventdata, handles)
% hObject    handle to edit2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit2 as text
%        str2double(get(hObject,'String')) returns contents of edit2 as a double


% --- Executes during object creation, after setting all properties.
function edit2_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit3_Callback(hObject, eventdata, handles)
% hObject    handle to edit3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit3 as text
%        str2double(get(hObject,'String')) returns contents of edit3 as a double


% --- Executes during object creation, after setting all properties.
function edit3_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit4_Callback(hObject, eventdata, handles)
% hObject    handle to edit4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit4 as text
%        str2double(get(hObject,'String')) returns contents of edit4 as a double


% --- Executes during object creation, after setting all properties.
function edit4_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit5_Callback(hObject, eventdata, handles)
% hObject    handle to edit5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit5 as text
%        str2double(get(hObject,'String')) returns contents of edit5 as a double


% --- Executes during object creation, after setting all properties.
function edit5_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit6_Callback(hObject, eventdata, handles)
% hObject    handle to edit6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit6 as text
%        str2double(get(hObject,'String')) returns contents of edit6 as a double


% --- Executes during object creation, after setting all properties.
function edit6_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit7_Callback(hObject, eventdata, handles)
% hObject    handle to edit7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit7 as text
%        str2double(get(hObject,'String')) returns contents of edit7 as a double


% --- Executes during object creation, after setting all properties.
function edit7_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit8_Callback(hObject, eventdata, handles)
% hObject    handle to edit8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit8 as text
%        str2double(get(hObject,'String')) returns contents of edit8 as a double


% --- Executes during object creation, after setting all properties.
function edit8_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function priorRefModel_edit_Callback(hObject, eventdata, handles)
% hObject    handle to priorRefModel_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of priorRefModel_edit as text
%        str2double(get(hObject,'String')) returns contents of priorRefModel_edit as a double

set(handles.priorRefModel_edit,'String',get(hObject,'String'));


% --- Executes during object creation, after setting all properties.
function priorRefModel_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to priorRefModel_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in priorRefModel_pushbutton.
function priorRefModel_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to priorRefModel_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

currentPath = get(handles.priorRefModel_edit,'String');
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
        
[filename, pathname] = uigetfile({'*.*';'*.den';'*.sus';'*.mod'}, 'Choose a UBC-GIF format model file',defaultPath);
if(isequal(filename,0))
    set(handles.priorRefModel_edit,'String','');
else
    set(handles.priorRefModel_edit,'String',fullfile(pathname, filename));
end




function ref_edit_Callback(hObject, eventdata, handles)
% hObject    handle to ref_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of ref_edit as text
%        str2double(get(hObject,'String')) returns contents of ref_edit as a double


% --- Executes during object creation, after setting all properties.
function ref_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to ref_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function smallness_edit_Callback(hObject, eventdata, handles)
% hObject    handle to smallness_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of smallness_edit as text
%        str2double(get(hObject,'String')) returns contents of smallness_edit as a double


% --- Executes during object creation, after setting all properties.
function smallness_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to smallness_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function lowerBound_edit_Callback(hObject, eventdata, handles)
% hObject    handle to lowerBound_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of lowerBound_edit as text
%        str2double(get(hObject,'String')) returns contents of lowerBound_edit as a double


% --- Executes during object creation, after setting all properties.
function lowerBound_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to lowerBound_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function upperBound_edit_Callback(hObject, eventdata, handles)
% hObject    handle to upperBound_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of upperBound_edit as text
%        str2double(get(hObject,'String')) returns contents of upperBound_edit as a double


% --- Executes during object creation, after setting all properties.
function upperBound_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to upperBound_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function minCutoff_edit_Callback(hObject, eventdata, handles)
% hObject    handle to minCutoff_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of minCutoff_edit as text
%        str2double(get(hObject,'String')) returns contents of minCutoff_edit as a double


% --- Executes during object creation, after setting all properties.
function minCutoff_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to minCutoff_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function maxCutoff_edit_Callback(hObject, eventdata, handles)
% hObject    handle to maxCutoff_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of maxCutoff_edit as text
%        str2double(get(hObject,'String')) returns contents of maxCutoff_edit as a double


% --- Executes during object creation, after setting all properties.
function maxCutoff_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to maxCutoff_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function convFact_edit_Callback(hObject, eventdata, handles)
% hObject    handle to convFact_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of convFact_edit as text
%        str2double(get(hObject,'String')) returns contents of convFact_edit as a double


% --- Executes during object creation, after setting all properties.
function convFact_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to convFact_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in ok_pushbutton.
function ok_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to ok_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

data = getappdata(handles.figure1, 'data_property');

% Check for problems
minCutoff = str2double(get(handles.minCutoff_edit, 'String'));
if ~isfinite(minCutoff)
    h = warndlg('Entry for minimum valid measurement is not a number.', 'Input error');
    uiwait(h);
    return
end
maxCutoff = str2double(get(handles.maxCutoff_edit, 'String'));
if ~isfinite(maxCutoff)
    h = warndlg('Entry for maximum valid measurement is not a number.', 'Input error');
    uiwait(h);
    return
end
if minCutoff >= maxCutoff
    h = warndlg(sprintf('Minimum valid measurement (%g) must be < maximum valid measurement (%g).', minCutoff, maxCutoff), 'Input error');
    uiwait(h);
    return
end
data.minCutoff{data.index} = get(handles.minCutoff_edit, 'String');
data.maxCutoff{data.index} = get(handles.maxCutoff_edit, 'String');

convFact = str2double(get(handles.convFact_edit, 'String'));
if ~isfinite(convFact) 
    h = warndlg('Entry for conversion factor is not a number.', 'Input error');
    uiwait(h);
    return
end
if convFact < 0.0
    h = warndlg('Entry for conversion factor must be > 0.0.', 'Input error');
    uiwait(h);
    return
end
data.conversionFactor{data.index} = get(handles.convFact_edit, 'String');

background = str2double(get(handles.ref_edit, 'String'));
if ~isfinite(background) && get(handles.usePriorRefModel_checkbox, 'Value') < 1.0
    h = warndlg('Entry for reference property value is not a number.', 'Input error');
    uiwait(h);
    return
end
data.background{data.index} = get(handles.ref_edit, 'String');

ws = str2double(get(handles.smallness_edit, 'String'));
if ~isfinite(ws)
    h = warndlg('Entry for smallness or parameter weight is not a number.', 'Input error');
    uiwait(h);
    return
end
data.defaultWs = get(handles.smallness_edit, 'String');

data.usePriorModel = logical(get(handles.usePriorRefModel_checkbox, 'Value'));
data.priorModelName = get(handles.priorRefModel_edit, 'String');
if data.usePriorModel && exist(data.priorModelName, 'file') ~= 2
    h = warndlg('Specified model file does not exist.', 'Input error');
    uiwait(h);
    priorRefModel_pushbutton(hObject, eventdata, handles);
    return
end
if ~data.usePriorModel && exist(data.priorModelName, 'file') ~= 2
    data.priorModelName = '';
end

if handles.doBounds
    lb = str2double(get(handles.lowerBound_edit, 'String'));
    if ~isfinite(lb)
        h = warndlg('Entry for lower bound is not a number.', 'Input error');
        uiwait(h);
        return
    end
    ub = str2double(get(handles.upperBound_edit, 'String'));
    if ~isfinite(ub)
        h = warndlg('Entry for upper bound is not a number.', 'Input error');
        uiwait(h);
        return
    end
    if lb >= ub
        h = warndlg(sprintf('Lower bound (%g) must be < upper bound (%g).', lb, ub), 'Input error');
        uiwait(h);
        return
    end
    if ~data.usePriorModel && background < lb
        h = warndlg(sprintf('Reference property value (%g) must be >= the lower bound (%g).', background, lb), 'Input error');
        uiwait(h);
        return
    end
    if ~data.usePriorModel && background > ub
        h = warndlg(sprintf('Reference property value (%g) must be <= the upper bound (%g).', background, ub), 'Input error');
        uiwait(h);
        return
    end
end    
data.lowerBound{data.index} = get(handles.lowerBound_edit, 'String');
data.upperBound{data.index} = get(handles.upperBound_edit, 'String');

handles.data = data;

% Update handles structure
guidata(hObject, handles);

% Use UIRESUME instead of delete because the OutputFcn needs
% to get the updated handles structure.
uiresume(handles.figure1);


% --- Executes on button press in cancel_pushbutton.
function cancel_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to cancel_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Reset all the values to those in the input
handles.ok = false;

handles.data = getappdata(handles.figure1,'data_property');

% Update handles structure
guidata(hObject, handles);

uiresume(handles.figure1);


% --- Executes when user attempts to close figure1.
function figure1_CloseRequestFcn(hObject, eventdata, handles)
% hObject    handle to figure1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: delete(hObject) closes the figure

if isequal(get(handles.figure1, 'waitstatus'), 'waiting')
    % The GUI is still in UIWAIT, us UIRESUME
    uiresume(handles.figure1);
else
    % The GUI is no longer waiting, just close it
    delete(handles.figure1);
end


% --- Executes on button press in usePriorRefModel_checkbox.
function usePriorRefModel_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to usePriorRefModel_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of usePriorRefModel_checkbox
if get(hObject,'Value') > 0.0
    set(handles.ref_edit, 'Enable', 'off');
    set(handles.priorRefModel_edit, 'Enable', 'on');
    set(handles.priorRefModel_pushbutton, 'Enable', 'on');
else
    set(handles.ref_edit, 'Enable', 'on');
    set(handles.priorRefModel_edit, 'Enable', 'off');
    set(handles.priorRefModel_pushbutton, 'Enable', 'off');
end    
