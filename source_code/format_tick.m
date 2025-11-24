function xtl = format_tick(xt, fmt)
%FORMAT_TICK  formats the tick labels to be placed on a figure
%
%   xtl = format_tick(xt, fmt) will take the tick marks, xt, format them in the 
%   format stated, fmt, and return a cell array, xtl which can be used as
%   the tick labels which are formatted in the desired format.
%
%   How to define the variables:
%      First, plot your figure.
%      xt = get(gca, 'XTick')   - or YTick, or ZTick, depending on what you wish to format.
%      fmt = 3.1 (or any other format you wish - type "help format" at the MATLAB
%                 Command Window for more information).
%      Then, call the function as stated above.
%      Then, back at the MATLAB Command Window, type
%      set(gca, 'XTickLabel', xtl, 'XTick', xt)

%      or YTick, or ZTick, depending on what you are doing
%      and your Tick Labels are formatted!


%   written on November 20, 1997 by Rob Monteiro

% modified on 28 December 2000 by Richard Lane
% function name changed from fortick to format_tick
% fmt changed to a full specification eg fmt='7i' or fmt='7.1f'

a = size(xt);
b = a(2);
for i = 1:b
%   xtl{1, i} =  eval(['sprintf(','''%' num2str(fmt),'f''', ',xt(1,i)' , ')']);
%   xtl{1, i} =  eval(['sprintf(','''%' fmt, ''',xt(1,i)' , ')']);

% changed for standalone compilation - RJLL 040525
   xtl{1, i} =  sprintf(['%',fmt],xt(1,i));
end
