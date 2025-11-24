function [ellipsoidAxes_in_cartesianSpace] = defineEllipsoid(strike, dip, pitch, b, c)
% DEFINEELLIPSOID Calculates ellipsoid axes from geological orientations.
%
% The ellipsoid axes are defined as a major A axis, a B axis, and a minor C
% axis. The A-B-C vectors are given in cartesian coordinates (Z,X,Y). The
% rotation matrix (V' = MV) takes any cartesian coordinate vector V and
% rotates it into the ellipsoid reference frame with major axis A parallel
% to the Y axis, B parallel to Z, and C parallel to X. The standard
% ellipsoid equation can then be solved to determine whether the point
% represented by vector V is inside or outside the ellipsoid.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% Calculate dip direction (0-360 deg) of the plane
if strike < 270.0
    dipDir = strike + 90.0;
else
    dipDir = strike - 270.0;
end    

% Calculate plunge (0-90 deg) of the primary ellipsoid axis
plunge = asind(sind(dip) .* sind(pitch));

% Calculate trend (0-360 deg) of the primary ellipsoid axis and adjust
% for high angle wrap-around
trend = strike + acosd(cosd(pitch) ./ cosd(plunge));
if trend > 360
    trend = trend - 360.0;
end

% -------------
% Axes lengths are defined as proportions (0-1) of the primary axis length.
% The primary axis length is defined by the buffer distance for the
% appropriate data type. A sphere would have proportions of 1 for all
% axes.
aLengthMajorAxis = 1.0;
bLengthInterAxis = b;
cLengthMinorAxis = c;

% Formula from de Kemp, Schetselaar, and Sprague (Computers & Geosciences
% 32, 2006, p. 52–63):
% The ‘surfboard’ symbol is defined by a major A,
% intermediate B and minor axis C. 
% Axes A and B lie within the strike and dip plane. Subordinate axis C
% is perpendicular to the strike-dip plane. Axis A is defined as the
% lineation defined by the pitch within the plane. Axis B is
% perpendicular to the pitch, lying within the plane.
% The orientation and
% length of these vectors are computed from the structural
% measurements as follows.
% NOTE: the matrix access notation used throughout this code is in the
% form (Z,X,Y), so to be consistent here, the ordering of the
% components has been changed from (X,Y,Z) to (Z,X,Y).
A = [-sind(plunge);
     cosd(plunge) .* sind(trend);
     cosd(plunge) .* cosd(trend)];
C = [cosd(dip);
     sind(dip) .* sind(dipDir);
     sind(dip) .* cosd(dipDir)];

% Calculate the scaled components, and calculate the B axis which lies
% orthogonal to the A-C plane
aMajorAxis = aLengthMajorAxis .* A;
bInterAxis = bLengthInterAxis .* cross(A, C);
cMinorAxis = cLengthMinorAxis .* C;

% To determine whether a cell is within the ellipsoidal buffer the
% vector from the data cell to the buffer cell (Z-X-Y axes) has to be rotated into
% the ellipsoid frame of reference defined by the A-B-C axes. This
% transformation is done by calculating the rotation matrix from the
% two known coordinate system axes. The mapping rotates a vector from
% cartesian Z-X-Y space to the ellipsoid reference frame (B-C-A). The ellipsoid's main 
% A axis is rotated to Y'; ellipsoid axis B rotates to the Z' axis;
% ellipsoid axis C rotates to the X' axis.

% Define the axes of the ellipsoid frame of reference, and scale them
% as defined by the axes lengths
% ellipsoidAxes_in_ellipsoidSpace = [bLengthInterAxis 0 0;
%                                    0 cLengthMinorAxis 0;
%                                    0 0 aLengthMajorAxis];

% Define the axes of the ellipsoid in cartesian space
ellipsoidAxes_in_cartesianSpace = [bInterAxis, cMinorAxis, aMajorAxis];

% Calculate the rotation matrix. X = B / A solves for X in XA = B and
% is equivalent to X = B * inv(A)
% rotationMatrix = ellipsoidAxes_in_ellipsoidSpace / ellipsoidAxes_in_cartesianSpace;
