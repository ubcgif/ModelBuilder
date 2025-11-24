function [in, index] = inpolygons_NW(x,y,xv,yv)
%INPOLYGONS Performs inpolygon_NW on multiple polygons, holes possible
%
%   in = inpolygons(x,y,xv,yv)
%   [in, index] = inpolygons(x,y,xv,yv)
%
% Returns a matrix in the same size as x and y where in(p,q) = 1 if the
% point (x(p,q), y(p,q)) is inside any of the polygons defined by xv and
% yv.  Index (optional) returns a cell array with the same dimensions as x
% and y holding the indices of the polygons in which each point was found
% (0 for point outside all polygons).
%
%   x: x coordinates of points, any dimensions
%
%   y: y coordinates of points, same dimensions as x
%
%   xv: x coordinates of polygon vertices, vector.  Separate polygons by
%   NaN.  List vertices of polygons clockwise and holes counterclockwise
%   (use ispolycw to test this).  Holes must immediately follow the polygon
%   with which they are associated.
%
%   yv: y coordinates of polygon vertices, vector same length and format as
%   xv.
%
% Example:
%
% xv = [1 1 7 7 1 NaN 2 3 3 2 2 NaN 5 6 5 5 NaN 7 8 9 8 7];
% yv = [1 4 4 1 1 NaN 2 2 3 3 2 NaN 2 2 3 2 NaN 8 9 8 7 8];
% x = 10 * rand(20,10); y = 10 * rand(20,10);
% [in, index] = inpolygons(x, y, xv, yv);
% index = cell2mat(index);  % No overlapping polygons allows this.
% [f, v] = poly2fv(xv, yv);
% hold on;
% patch('Faces', f, 'Vertices', v, 'FaceColor', [.9 .9 .9], ...
%       'EdgeColor', 'none');
% plot(x(in), y(in), 'r.', x(~in), y(~in), 'b.');
% plot(x(index==1), y(index==1), 'go', x(index==2), y(index==2), 'mo');


% Copyright 2005 Kelly Kearney

%-----------------------------
% Check inputs
%-----------------------------

if size(x) ~= size(y)
    error('x and y must have the same dimensions');
end

if ~isvector(xv) || ~isvector(yv) || length(xv) ~= length(yv)
    error('xv and yv must be vectors of the same length');
end

%-----------------------------
% Find number of and starting
% indices of polygons
%-----------------------------

% [xsplit, ysplit] = polysplit(xv, yv); % ORIGINAL
[ysplit, xsplit] = polysplit(yv, xv); % New 20180907 to match help description. They seemed flipped.
isCw = ispolycw(xsplit, ysplit);
mainPolyIndices = find(isCw);
nHolesPer = diff([mainPolyIndices;length(isCw)+1]) - 1;

%-----------------------------
% Test if points are in each
% polygon
%-----------------------------

originalSize = size(x);
x = x(:);
y = y(:);

n = length(mainPolyIndices);

isIn = zeros(length(x),1);
currStatusBar = statusbar('Interrogating shapefile...');
for ipoly = 1:n
    % Update progress bar
    currStatusBar = statusbar((ipoly-1)/n,currStatusBar);

    isInMain = inpolygon(x, y, xsplit{mainPolyIndices(ipoly)}, ysplit{mainPolyIndices(ipoly)});
    if nHolesPer(ipoly) > 0
        isInHole = false(length(x),1);
        for ihole = 1:nHolesPer(ipoly)
            isInHole = isInHole | inpolygon(x, y, xsplit{mainPolyIndices(ipoly)+ihole}, ysplit{mainPolyIndices(ipoly)+ihole});
        end
        isIn(isInMain & ~isInHole) = ipoly;
    else
        isIn(isInMain) = ipoly;
    end
end
delete(statusbar)

% in = any(isIn, 2);
in = reshape(isIn, originalSize);

if nargout == 2

    index = num2cell(in);
%     for ipoint = 1:length(x)
%         loc = find(isIn(ipoint,:));
%         if ~isempty(loc)
%             index{ipoint} = loc;
%         end
%     end
%     
%     index = reshape(index, originalSize);
end







