function varargout = dialogBox_shapefile(varargin)
% DIALOGBOX_SHAPEFILE MATLAB code for dialogBox_shapefile.fig
%      DIALOGBOX_SHAPEFILE, by itself, creates a new DIALOGBOX_SHAPEFILE or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_SHAPEFILE returns the handle to a new DIALOGBOX_SHAPEFILE or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_SHAPEFILE('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_SHAPEFILE.M with the given input arguments.
%
%      DIALOGBOX_SHAPEFILE('Property','Value',...) creates a new DIALOGBOX_SHAPEFILE or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_shapefile_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_shapefile_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_shapefile

% Last Modified by GUIDE v2.5 25-Aug-2011 16:48:30

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_shapefile_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_shapefile_OutputFcn, ...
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


% --- Executes just before dialogBox_shapefile is made visible.
function dialogBox_shapefile_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_shapefile (see VARARGIN)

% Choose default command line output for dialogBox_shapefile
handles.currMap = varargin{1};
handles.shapeIsLatLongs = varargin{2};
handles.iCharAttributes = varargin{3};
handles.attributes = varargin{4};
handles.doOutcrop = varargin{5};
handles.blockUtmZone = varargin{6};

handles.ok = true;

if handles.doOutcrop
    handles.maptype = 'outcropmap';
    set(handles.mapType_text, 'String', 'New outcrop geology map');
else
    handles.maptype = 'basementmap';
    set(handles.mapType_text, 'String', 'New basement geology map');
end

[p, f, e] = fileparts(handles.currMap.mapname);
f = [f e];
set(handles.pathname_text, 'String', p);
set(handles.filename_text, 'String', f);

fields = cellstr(handles.attributes(1,handles.iCharAttributes));
set(handles.fields_listbox, 'String', fields);
i = 1;
if ~isempty(handles.currMap.field)
    i = find(fields, 1, 'first', handles.currMap.field);
    if isempty(i)
        i = 1;
    end
end
set(handles.fields_listbox, 'Value', i);

set(handles.bb_west_edit, 'String', sprintf('%.2f', min(handles.currMap.info.BoundingBox(:,1))));
set(handles.bb_east_edit, 'String', sprintf('%.2f', max(handles.currMap.info.BoundingBox(:,1))));
set(handles.bb_south_edit, 'String', sprintf('%.2f', min(handles.currMap.info.BoundingBox(:,2))));
set(handles.bb_north_edit, 'String', sprintf('%.2f', max(handles.currMap.info.BoundingBox(:,2))));

turnOn = false;
if handles.shapeIsLatLongs && handles.currMap.convert2utm
    turnOn = true;
end
set(handles.utmzone_checkbox, 'Value', turnOn);
switch_section('convertUTM', turnOn, hObject, handles);

b = cell(60,1);
for i = 1:60,
    b{i,1} = sprintf('%d', i);
end
set(handles.utmzone_popupmenu, 'String', b);
set(handles.utmzone_popupmenu, 'Value', str2double(handles.currMap.utmzone(1:2)));
set(handles.utmhemi_popupmenu, 'String', {'N';'S'});
if handles.currMap.utmzone(4) == 'N'
    set(handles.utmhemi_popupmenu, 'Value', 1);
else
    set(handles.utmhemi_popupmenu, 'Value', 2);
end
if handles.blockUtmZone
    set(handles.utmzone_text, 'Enable', 'off');
    set(handles.utmzone_text, 'TooltipString', 'Already set');
    set(handles.utmzone_popupmenu, 'Enable', 'off');
    set(handles.utmzone_popupmenu, 'TooltipString', 'Already set');
    set(handles.utmhemi_popupmenu, 'Enable', 'off');
    set(handles.utmhemi_popupmenu, 'TooltipString', 'Already set');
end
    
% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_shapefile wait for user response (see UIRESUME)
uiwait(handles.shapefile_dialog);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_shapefile_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.currMap;

% The figure can be deleted now
delete(handles.shapefile_dialog);


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Update handles structure
guidata(hObject, handles);

allfields = get(handles.fields_listbox, 'String');
handles.currMap.field = allfields{get(handles.fields_listbox, 'Value')};

if get(handles.utmzone_checkbox, 'Value')
    handles.currMap.convert2utm = true;
    if get(handles.utmhemi_popupmenu, 'Value') == 1
        handles.currMap.utmzone = sprintf('%02d N', get(handles.utmzone_popupmenu, 'Value'));
    else
        handles.currMap.utmzone = sprintf('%02d S', get(handles.utmzone_popupmenu, 'Value'));
    end        
else
    handles.currMap.convert2utm = false;
end

% Update handles structure
guidata(hObject, handles);

uiresume(handles.shapefile_dialog);


% --- Executes on button press in cancel_pushbutton.
function cancel_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to cancel_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
handles.currMap.include = false;
uiresume(handles.shapefile_dialog);


% --- Executes on selection change in fields_listbox.
function fields_listbox_Callback(hObject, eventdata, handles)
% hObject    handle to fields_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns fields_listbox contents as cell array
%        contents{get(hObject,'Value')} returns selected item from fields_listbox


% --- Executes during object creation, after setting all properties.
function fields_listbox_CreateFcn(hObject, eventdata, handles)
% hObject    handle to fields_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: listbox controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in utmzone_checkbox.
function utmzone_checkbox_Callback(hObject, eventdata, handles)
% hObject    handle to utmzone_checkbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hint: get(hObject,'Value') returns toggle state of utmzone_checkbox
switch_section('convertUTM', get(hObject,'Value'), hObject, handles);


% --- Executes on selection change in utmzone_popupmenu.
function utmzone_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to utmzone_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns utmzone_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from utmzone_popupmenu


% --- Executes during object creation, after setting all properties.
function utmzone_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to utmzone_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function bb_north_edit_Callback(hObject, eventdata, handles)
% hObject    handle to bb_north_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of bb_north_edit as text
%        str2double(get(hObject,'String')) returns contents of bb_north_edit as a double


% --- Executes during object creation, after setting all properties.
function bb_north_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to bb_north_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function bb_south_edit_Callback(hObject, eventdata, handles)
% hObject    handle to bb_south_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of bb_south_edit as text
%        str2double(get(hObject,'String')) returns contents of bb_south_edit as a double


% --- Executes during object creation, after setting all properties.
function bb_south_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to bb_south_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function bb_west_edit_Callback(hObject, eventdata, handles)
% hObject    handle to bb_west_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of bb_west_edit as text
%        str2double(get(hObject,'String')) returns contents of bb_west_edit as a double


% --- Executes during object creation, after setting all properties.
function bb_west_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to bb_west_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function bb_east_edit_Callback(hObject, eventdata, handles)
% hObject    handle to bb_east_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of bb_east_edit as text
%        str2double(get(hObject,'String')) returns contents of bb_east_edit as a double


% --- Executes during object creation, after setting all properties.
function bb_east_edit_CreateFcn(hObject, eventdata, handles)
% hObject    handle to bb_east_edit (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end

% --- Executes when user attempts to close shapefile_dialog.
function shapefile_dialog_CloseRequestFcn(hObject, eventdata, handles)
% hObject    handle to shapefile_dialog (see GCBO)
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
        if isequal(get(handles.shapefile_dialog, 'waitstatus'), 'waiting')
            % The GUI is still in UIWAIT, us UIRESUME
            uiresume(handles.shapefile_dialog);
        else
            % The GUI is no longer waiting, just close it
            delete(handles.shapefile_dialog);
        end
    case 'No'
        return
end

function switch_section(sectionName, turnOn, hObject, handles)

switch sectionName
    case 'convertUTM'
        if turnOn
            set(handles.utmzone_text, 'Enable', 'on');
            set(handles.utmzone_popupmenu, 'Enable', 'on');
            set(handles.utmhemi_popupmenu, 'Enable', 'on');
        else
            set(handles.utmzone_text, 'Enable', 'off');
            set(handles.utmzone_popupmenu, 'Enable', 'off');
            set(handles.utmhemi_popupmenu, 'Enable', 'off');
        end
end

% Update handles structure
guidata(hObject, handles);


% --- Executes on selection change in utmhemi_popupmenu.
function utmhemi_popupmenu_Callback(hObject, eventdata, handles)
% hObject    handle to utmhemi_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns utmhemi_popupmenu contents as cell array
%        contents{get(hObject,'Value')} returns selected item from utmhemi_popupmenu


% --- Executes during object creation, after setting all properties.
function utmhemi_popupmenu_CreateFcn(hObject, eventdata, handles)
% hObject    handle to utmhemi_popupmenu (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: popupmenu controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end
