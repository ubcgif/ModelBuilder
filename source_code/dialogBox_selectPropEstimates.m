function varargout = dialogBox_selectPropEstimates(varargin)
% DIALOGBOX_SELECTPROPESTIMATES MATLAB code for dialogBox_selectPropEstimates.fig
%      DIALOGBOX_SELECTPROPESTIMATES, by itself, creates a new DIALOGBOX_SELECTPROPESTIMATES or raises the existing
%      singleton*.
%
%      H = DIALOGBOX_SELECTPROPESTIMATES returns the handle to a new DIALOGBOX_SELECTPROPESTIMATES or the handle to
%      the existing singleton*.
%
%      DIALOGBOX_SELECTPROPESTIMATES('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in DIALOGBOX_SELECTPROPESTIMATES.M with the given input arguments.
%
%      DIALOGBOX_SELECTPROPESTIMATES('Property','Value',...) creates a new DIALOGBOX_SELECTPROPESTIMATES or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before dialogBox_selectPropEstimates_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to dialogBox_selectPropEstimates_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help dialogBox_selectPropEstimates

% Last Modified by GUIDE v2.5 30-Aug-2011 09:57:56

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @dialogBox_selectPropEstimates_OpeningFcn, ...
                   'gui_OutputFcn',  @dialogBox_selectPropEstimates_OutputFcn, ...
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


% --- Executes just before dialogBox_selectPropEstimates is made visible.
function dialogBox_selectPropEstimates_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to dialogBox_selectPropEstimates (see VARARGIN)

% Choose default command line output for dialogBox_selectPropEstimates
handles.ok = true;
handles.MB_state = varargin{1};
handles.data = varargin{2};

% c = listfonts;
% f = 'Lucida Sans Typewriter';
% if ~ismember(f, c),
%     f = get(0,'FixedWidthFontName');
% end
set(handles.codes_listbox, 'FontName', get(0,'FixedWidthFontName'));

handles.maxLabelLen = max(cellfun(@length, handles.data.geologyCodes));
handles.numberLen = length(sprintf('%d', max(handles.data.Number)));
handles.stdevLen = length(sprintf('%.4f', max(handles.data.Stdev)));
handles.meanLen = length(sprintf('%.4f', max(handles.data.Median)));
% handles.meanLen = length(sprintf('%.4f', max(handles.data.Median)));

handles.currSort = 'geologyCodes';
update_list(handles, hObject, 'geologyCodes', true);

set(handles.exclude_radiobutton, 'Value', handles.MB_state.propEstimates.selection.exclude);

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes dialogBox_selectPropEstimates wait for user response (see UIRESUME)
uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = dialogBox_selectPropEstimates_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.ok;
varargout{2} = handles.MB_state;

% The figure can be deleted now
delete(handles.figure1);


% --- Executes on selection change in codes_listbox.
function codes_listbox_Callback(hObject, eventdata, handles)
% hObject    handle to codes_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: contents = cellstr(get(hObject,'String')) returns codes_listbox contents as cell array
%        contents{get(hObject,'Value')} returns selected item from codes_listbox


% --- Executes during object creation, after setting all properties.
function codes_listbox_CreateFcn(hObject, eventdata, handles)
% hObject    handle to codes_listbox (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: listbox controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in sortByLabel_pushbutton.
function sortByLabel_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to sortByLabel_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

update_list(handles, hObject, 'geologyCodes', false);

% --- Executes on button press in sortByNum_pushbutton.
function sortByNum_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to sortByNum_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

update_list(handles, hObject, 'Number', false);

% --- Executes on button press in sortBySD_pushbutton.
function sortBySD_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to sortBySD_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

update_list(handles, hObject, 'Stdev', false);


% --- Executes on button press in selectAll_pushbutton.
function selectAll_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to selectAll_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

set(handles.codes_listbox, 'Value', 1:length(cellstr(get(handles.codes_listbox, 'String'))));

% Update handles structure
guidata(hObject, handles);


% --- Executes on button press in pushbutton6.
function pushbutton6_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in pushbutton7.
function pushbutton7_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in pushbutton8.
function pushbutton8_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in next_pushbutton.
function next_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to next_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% Update handles structure
guidata(hObject, handles);

[selection, selectedCodes] = getCurrentlySelectedCodes(handles, false);

handles.MB_state.propEstimates.selection.exclude = logical(get(handles.exclude_radiobutton, 'Value'));
if ((handles.MB_state.propEstimates.selection.exclude && length(selection) >= length(handles.data.geologyCodes)) || ... 
   (~handles.MB_state.propEstimates.selection.exclude && isempty(selection)))
    button = questdlg('You have chosen to remove ALL computed property estimates. Is this correct?','Remove all property estimates?','Yes','Cancel','Cancel');
    if strcmp(button, 'Cancel')
        return
    end
end
% handles.MB_state.propEstimates.selection.sortBy = handles.currSort;
handles.MB_state.propEstimates.selection.selectedCodes = selectedCodes;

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


% --- Executes on button press in selectNone_pushbutton.
function selectNone_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to selectNone_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

set(handles.codes_listbox, 'Value', []);

% Update handles structure
guidata(hObject, handles);


function update_list(handles, hObject, sortBy, initialise)

n = length(handles.data.geologyCodes);

[selection, selectedCodes] = getCurrentlySelectedCodes(handles, initialise);
    
switch sortBy
    case 'Number'
        [sortedData.Number, sortedIndices] = sort(handles.data.Number, 'ascend');
        sortedData.geologyCodes = handles.data.geologyCodes(sortedIndices);
        sortedData.Mean = handles.data.Median(sortedIndices);
        sortedData.Stdev = handles.data.Stdev(sortedIndices);
    case 'Stdev'
        [sortedData.Stdev, sortedIndices] = sort(handles.data.Stdev, 'descend');
        sortedData.Number = handles.data.Number(sortedIndices);
        sortedData.Mean = handles.data.Median(sortedIndices);
        sortedData.geologyCodes = handles.data.geologyCodes(sortedIndices);
    case 'Mean'
        [sortedData.Mean, sortedIndices] = sort(handles.data.Median, 'ascend');
        sortedData.Number = handles.data.Number(sortedIndices);
        sortedData.Stdev = handles.data.Stdev(sortedIndices);
        sortedData.geologyCodes = handles.data.geologyCodes(sortedIndices);
    otherwise
        [sortedData.geologyCodes, sortedIndices] = sort(handles.data.geologyCodes);
        sortedData.Number = handles.data.Number(sortedIndices);
        sortedData.Mean = handles.data.Median(sortedIndices);
        sortedData.Stdev = handles.data.Stdev(sortedIndices);
end
handles.currSort = sortBy;
        
newList = cell(n,1);
% formatStr = sprintf('%%%ds   ', handles.maxLabelLen);
for i = 1:n,
    A = [sortedData.geologyCodes{i} blanks(handles.maxLabelLen - length(sortedData.geologyCodes{i}))];
    B = sprintf('%d', sortedData.Number(i));
    B = strjust([B blanks(handles.numberLen - length(B) + 4)], 'right');
    C = sprintf('%.4f', sortedData.Stdev(i));
    C = strjust([C blanks(handles.stdevLen - length(C) + 5)], 'right');
    D = sprintf('%.4f', sortedData.Mean(i));
    D = strjust([D blanks(handles.meanLen - length(D) + 6)], 'right');
    newList{i} = [A blanks(4) B blanks(4) C blanks(4) D];
end
set(handles.codes_listbox, 'String', newList);

if isempty(selection)
    newSelection = [];
else
    [~, newSelection] = intersect(sortedData.geologyCodes, selectedCodes);
end
set(handles.codes_listbox, 'Value', newSelection);

% Update handles structure
guidata(hObject, handles);



function [selection, selectedCodes] = getCurrentlySelectedCodes(handles, initialise)

switch handles.currSort
    case 'Number'
        [~, sortedIndices] = sort(handles.data.Number, 'ascend');
        codeList = handles.data.geologyCodes(sortedIndices);
    case 'Stdev'
        [~, sortedIndices] = sort(handles.data.Stdev, 'descend');
        codeList = handles.data.geologyCodes(sortedIndices);
    case 'Mean'
        [~, sortedIndices] = sort(handles.data.Median, 'ascend');
        codeList = handles.data.geologyCodes(sortedIndices);
    otherwise
        [codeList] = sort(handles.data.geologyCodes);
end

if initialise
%     % On initialise the codes are still in their original alphabetical sort
%     % order 
%     codeList = sort(handles.data.geologyCodes);
    [~, selection] = intersect(codeList, handles.MB_state.propEstimates.selection.selectedCodes);
    selectedCodes = handles.MB_state.propEstimates.selection.selectedCodes;
else
    selection = get(handles.codes_listbox, 'Value');
    selectedCodes = codeList(selection);
end
    

% --- Executes on button press in ref_pushbutton.
function ref_pushbutton_Callback(hObject, eventdata, handles)
% hObject    handle to ref_pushbutton (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

update_list(handles, hObject, 'Mean', false);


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
