function [] = writeLog(varargin)

myString = feval(@sprintf, varargin{:});
if ~isempty(myString)
    C = textscan(myString, '%s', 'delimiter',sprintf('\n'), 'whitespace', '');
    C = C{1};
else
    C = {' '};
end
    
writeString(C);

    
function [] = writeString(myString)    
global LOG optionsLogFid

if ~isempty(LOG)
    str = get(LOG,'String');

    nOld = numel(str);
    nNew = nOld + numel(myString);

    str(nOld+1:nNew,1) = myString;
    set(LOG,'String', str);
    % set(LOG,'ListboxTop', max(1,nNew - 30));
    set(LOG,'Value', nNew);

    % Update handles structure
    guidata(LOG, LOG);
    drawnow;
end

fprintf(optionsLogFid, '%s\n', myString{:});

