function full_x_y_labels(which_axis,fmt)
% function full_x_y_labels(which_axis,fmt);
%
% format tick labels
%
% which_axis		string giving axis (ie 'x', 'y', or 'z')
% fmt               format string (eg 'i7' or '7.1f')
%
% (c) Richard Lane, 2000

if which_axis=='x' || which_axis=='X';
   eastticks=get(gca,'XTick');
   eastlabels=format_tick(eastticks,fmt);
   set(gca,'xtick',[]);
   set(gca,'XTickLabel',eastlabels,'XTick',eastticks)
end;

if which_axis=='y' || which_axis=='Y';
   northticks=get(gca,'YTick');
   northlabels=format_tick(northticks,fmt);
   set(gca,'YTickLabel',northlabels,'YTick',northticks)
end;

if which_axis=='z' || which_axis=='Z';
   verticalticks=get(gca,'ZTick');
   verticallabels=format_tick(verticalticks,fmt);
   set(gca,'ZTickLabel',verticallabels,'ZTick',verticalticks)
end;
