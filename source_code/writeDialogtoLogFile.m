function [] = writeDialogtoLogFile(dialogTitle, dialogPrompts, dialogChoices)
% WRITEDIALOGTOLOGFILE Write the options from an input dialog box to a logfile.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

global optionsLogFid

% Remove TeX characters
promptStr = strrep(strrep(dialogPrompts,'{\bf',''),'}','');

% Write options
fprintf(optionsLogFid, '-----------------------------------\nDIALOG BOX %s\n', dialogTitle);
for i = 1:length(dialogChoices),
    fprintf(optionsLogFid, '%s %s\n', promptStr{i}, dialogChoices{i});
end
fprintf(optionsLogFid, '\n');
    
    