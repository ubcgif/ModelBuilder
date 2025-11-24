function [sampleCoords, resampleDepths] = calculateDrillTrace_minCurve(collar, drillHoleLength, depth, inclination, azimuth, interval, holename)
% CALCULATEDRILLTRACE_MINCURVE Calculate minimum curvature drill hole trace for a single hole.
%
% Takes as input the collar and survey information for a drill hole and
% calculates the minimum curvature trace. Handles straight holes. Returns
% the XYZ coordinates at the user-defined sample intervals down the whole.
% Routine based primarily on Sawaryn & Thorogood (SPE Drilling and Completion, 2005)
%
% CONVENTIONS FOR SUPPLIED DATA:
% Inclination is degrees above horizontal. Negative values indicate
% degrees below horizontal.
% Azimuth is degrees clockwise from North.
%
% (c) Nick Williams, Mar 2008
% Mineral Deposit Research Unit & Geophysical Inversion Facility
% The University of British Columbia

% ERROR CHECKING CODE: Turned off to help speed runtime.
% nIn = nargin;
% 
% if nIn < 6,
%     error('MATLAB:CALCULATEDRILLTRACE_MINCURVE:TooFewArguments', 'Requires at least 6 arguments.');
% elseif nIn > 6,
%     error('MATLAB:CALCULATEDRILLTRACE_MINCURVE:TooManyArguments', 'Requires at most 6 arguments.');
% end
% 
% if (length(depth) ~= length(inclination) || length(inclination) ~= length(azimuth))
%     error('MATLAB:CALCULATEDRILLTRACE_MINCURVE:InvalidSurveyData', 'Depth, inclination, and azimuth must contain same number of elements.');
% end
% 
% if length(collar) ~= 3,
%     error('MATLAB:CALCULATEDRILLTRACE_MINCURVE:InvalidCollar', 'Collar must be length 3 vector with collar [X, Y, Z].');
% end

% Test snippet ------------------------------------------------------------
% clear all
% close all
% 
% load testholes.mat
% hole = 'LPU940-29';
% a = find(strcmp(allCollarIds,hole));
% b = find(strcmp(allSurveyIds,hole));
% collar = allCollar(a,:);
% drillHoleLength = allCollarDepths(a);
% inclination = allSurveyInclinations(b);
% azimuth = allSurveyAzimuths(b);
% depth = allSurveyDepths(b);
% interval = 2;
% -------------------------------------------------------------------------

% Cutoff value to prevent instabilities for straight-hole segments where
% the subtended angle phi approaches zero. For angles less than cutoff, a
% series expansion is used instead of the usual shape factor calculation.
cutOff = 1e-6; % Subtended angle in radians

% Troubleshoot survey
if(length(depth) == 1)
    % Catch bad surveys where survey information is only available for the top or bottom of hole.
    % Reproduce the bottom-of-hole survey at the top of the hole.
    depth = [0; drillHoleLength];
    inclination = [inclination; inclination(end)];
    azimuth = [azimuth; azimuth(end)];
elseif(depth(end) < drillHoleLength)
    % Catch older surveys where no survey information is taken at the end of
    % the hole. Reproduce the top-of-hole survey at the bottom of the hole.
    depth = [depth; drillHoleLength];
    inclination = [inclination; inclination(end)];
    azimuth = [azimuth; azimuth(end)];
end

% Top survey point for each segment
segmentTopI = (1:1:(length(depth) - 1))';
% Bottom survey point for each segment
segmentBotI = (2:1:length(depth))';
% Length of each segment
segmentLength = diff(depth);

% =========================================================================
% GET DRILL HOLE TRACE, PT I: Coordinates at survey locations
% -------------------------
% Calculate hole orientation vector at top survey location. 
% A axis is North. B axis is East. Z axis is Down. Equations use
% inclination with respect to vertical down.
Va = sind(90+inclination(segmentTopI)) .* cosd(azimuth(segmentTopI));
Vb = sind(90+inclination(segmentTopI)) .* sind(azimuth(segmentTopI));
Vz = cosd(90+inclination(segmentTopI));

% Calculate hole orientation vector at bottom survey location. 
% A axis is North. B axis is East. Z axis is Down. Equations use
% inclination with respect to vertical down.
Ua = sind(90+inclination(segmentBotI)) .* cosd(azimuth(segmentBotI));
Ub = sind(90+inclination(segmentBotI)) .* sind(azimuth(segmentBotI));
Uz = cosd(90+inclination(segmentBotI));

% Calculate subtended angle between survey locations. 
phi = acos((Ub .* Vb) + (Ua .* Va) + (Uz .* Vz));
% Use more accurate series expansion for straight-hole segments where
% the subtended angle phi approaches zero. After Thorogood,
% World Oil Magazine, 1986
lNearZero = phi < cutOff;
if all(lNearZero == 0)
    % Calculate standard shape factor
    gamma = (2 ./ phi) .* tan(phi ./ 2);
else
    lNonZero = phi >= cutOff;
    gamma = ones(length(phi),1);
    % Calculate standard shape factor for nonzero entries
    gamma(lNonZero) = (2 ./ phi(lNonZero)) .* tan(phi(lNonZero) ./ 2);
    % OPTIONAL: Calculate approximate shape factor for nearzero entries.
    % This can be approximated by 1 if necassary, and therefore skipped.
    gamma(lNearZero) = 1 + ((phi(lNearZero) .* phi(lNearZero) / 12) .*...
        (1 + (phi(lNearZero) .* phi(lNearZero) / 10) .*...
        (1 + (phi(lNearZero) .* phi(lNearZero) / 168) .*...
        (1 + (31 .* phi(lNearZero) .* phi(lNearZero) / 18)))));
end    

% Pre multiply
depthGamma = segmentLength .* gamma ./ 2;
% Steps is the X, Y, Z offset between each survey location. Add first row of
% zeros to store the collar coordinates.
steps = [0, 0, 0;...
    depthGamma .* (Ub + Vb), depthGamma .* (Ua + Va), -depthGamma .* (Uz + Vz)];
% Trace contains the collar coordinates plus the cumulative sum of all the
% offsets for each survey station. Therefore it is the X, Y, Z coordinates
% of each survey location.
trace = repmat(collar,length(depth),1) + cumsum(steps);
% trace = bsxfun(@plus, collar, cumsum(steps));

% =========================================================================
% GET DRILL HOLE TRACE, PT II: Coordinates at all resample locations
% -------------------------
% Resample depths. To try to avoid the awkward situation of having a
% resample point lying on the cusp between two intervals, we'll start the
% resample intervals at some small offset from the top. Most intervals will
% only be defined to ±1 cm, so this offset will almost gurantee that every
% resample point lies in only 1 interval.
resampleDepths = (1e-4:interval:drillHoleLength)';

% Pre-allocate sample coordinate storage 
sampleCoords = zeros(length(resampleDepths),3);
currSamplePos = 1;

% Loop for each segment between survey locations
for currSeg = 1:length(segmentLength)
    % Top survey location index
    topI = segmentTopI(currSeg);
    % Bottom survey location index
    botI = segmentBotI(currSeg);
    if segmentLength(currSeg) == 0.0
        % Handle trivial case where the length of the segment = 0 and
        % resample location is at the same depth as the survey location.
        % lSamplesOnSegment is a logical index which is nonzero for all
        % samples on the current segment. I don't expect the length of
        % lSamplesOnSegment to be > 1.
        lSamplesOnSegment = resampleDepths == depth(topI);
        if any(lSamplesOnSegment > 0)
            % Store the survey location as the sample location
            sampleCoords(currSamplePos,:) = trace(topI,:);
            currSamplePos = currSamplePos + 1;
        end
    else
        % Find which resample points are on this segment
        if currSeg < length(segmentLength)
            % general case
            lSamplesOnSegment = resampleDepths >= depth(topI) & resampleDepths < depth(botI);
        else
            % Include special case where resample point is on the end of the
            % hole
            lSamplesOnSegment = resampleDepths >= depth(topI) & resampleDepths <= depth(botI);
        end

        if any(lSamplesOnSegment)
            % depth below top of segment
            offsetDepth = resampleDepths(lSamplesOnSegment) - depth(topI);
            % Factor is the ratio of the depth of the resample point past the
            % top survey depth as a proportion of the total segment length.
            % Note the formulation here is slightly different from calculating
            % the survey locations above because here we are using the depth
            % from the top of the segment not depth from the top of the hole.
            factor = offsetDepth ./ (depth(botI) - depth(topI));

            % Calculate the hole orientation vector at each resample point on
            % the segment.
            if phi(currSeg) >= cutOff
                % General solution
                angle1 = sin((1 - factor) .* phi(currSeg)) ./ sin(phi(currSeg));
                angle2 = sin(factor .* phi(currSeg)) ./ sin(phi(currSeg));
                Ta = (Va(currSeg) .* angle1) + (Ua(currSeg) .* angle2);
                Tb = (Vb(currSeg) .* angle1) + (Ub(currSeg) .* angle2);
                Tz = (Va(currSeg) .* angle1) + (Uz(currSeg) .* angle2);
            else
                % Approximation for small phi to prevent numerical instability
                % near divide by zero. From Sawaryn & Thorogood, SPE Drilling &
                % Completion, 2005
                Ta = (Va(currSeg) .* (1 - factor)) + (Ua(currSeg) .* factor);
                Tb = (Vb(currSeg) .* (1 - factor)) + (Ub(currSeg) .* factor);
                Tz = (Vz(currSeg) .* (1 - factor)) + (Uz(currSeg) .* factor);
            end

            % Calculate new shape factor
            newPhi = acos((Tb .* Vb(currSeg)) + (Ta .* Va(currSeg)) + (Tz .* Vz(currSeg)));
            if ~isreal(newPhi)
%                 str = sprintf('Warning: Hole %s has an unstable geometry. Check the dips and azimuths.', holename);
%                 h = warndlg(str, 'Geometry warning');
%                 uiwait(h);
                newPhi = acos(min(max((Tb .* Vb(currSeg)) + (Ta .* Va(currSeg)) + (Tz .* Vz(currSeg)),0),1));
            end
            % Use more accurate series expansion for straight-hole segments where
            % the subtended angle phi approaches zero. After Thorogood,
            % World Oil Magazine, 1986
            lNearZero = newPhi < cutOff;
            if all(lNearZero == 0)
                % Calculate standard shape factor
                gamma = (2 ./ newPhi) .* tan(newPhi ./ 2);
            else
                lNonZero = newPhi >= cutOff;
                gamma = ones(length(newPhi),1);
                % Calculate standard shape factor for nonzero entries
                gamma(lNonZero) = (2 ./ newPhi(lNonZero)) .* tan(newPhi(lNonZero) ./ 2);
                % OPTIONAL: Calculate approximate shape factor for nearzero entries.
                % This can be approximated by 1 if necassary, and therefore skipped.
                gamma(lNearZero) = 1 + ((newPhi(lNearZero) .* newPhi(lNearZero) / 12) .*...
                    (1 + (newPhi(lNearZero) .* newPhi(lNearZero) / 10) .*...
                    (1 + (newPhi(lNearZero) .* newPhi(lNearZero) / 168) .*...
                    (1 + (31 .* newPhi(lNearZero) .* newPhi(lNearZero) / 18)))));
            end    

            % Pre multiply
            depthGamma = offsetDepth .* gamma ./ 2;
            % Steps is the X, Y, Z offset off each resample point from 
            % the top survey point on the segment
            steps = [depthGamma .* (Tb + Vb(currSeg)), depthGamma .* (Ta + Va(currSeg)), -depthGamma .* (Tz + Vz(currSeg))];
            % sampleCoords contains the actualy X, Y, Z coordinates of each
            % resample point
            endSample = currSamplePos + length(offsetDepth) - 1;
            % Faster version of repmat
%             sampleCoords(currSamplePos:endSample,:) = bsxfun(@plus, trace(topI,:), steps);
            topSurveyCoords = trace(topI,:);
            sampleCoords(currSamplePos:endSample,:) = topSurveyCoords(ones(1,length(offsetDepth)),:) + steps;
    %         sampleCoords(currSamplePos:endSample,:) = repmat(trace(topI,:),length(offsetDepth),1) + steps;
            currSamplePos = endSample + 1;
        end
    end
end

% =========================================================================
% OPTIONAL PLOT ROUTINES
% -------------------------
% figure
% plot3(trace(:,1),trace(:,2),trace(:,3),'b-o')
% hold on
% plot3(sampleCoords(:,1),sampleCoords(:,2),sampleCoords(:,3),'k.')
% % plot3(trace(1,1),trace(1,2),trace(1,3),'r^','markerfacecolor','r')
% grid on
% axis equal
% 
% figure
% subplot(1,3,1)
% plot3(trace(:,1),trace(:,2),trace(:,3),'b-o')
% hold on
% plot3(sampleCoords(:,1),sampleCoords(:,2),sampleCoords(:,3),'k.')
% % plot3(trace(1,1),trace(1,2),trace(1,3),'r^','markerfacecolor','r')
% grid on
% view(270,0)
% axis tight equal
% title('WEST','fontweight','bold')
% 
% subplot(1,3,2)
% plot3(trace(:,1),trace(:,2),trace(:,3),'b-o')
% hold on
% plot3(sampleCoords(:,1),sampleCoords(:,2),sampleCoords(:,3),'k.')
% % plot3(trace(1,1),trace(1,2),trace(1,3),'r^','markerfacecolor','r')
% grid on
% view(0,90)
% axis tight equal
% title('DOWN','fontweight','bold')
% 
% subplot(1,3,3)
% plot3(trace(:,1),trace(:,2),trace(:,3),'b-o')
% hold on
% plot3(sampleCoords(:,1),sampleCoords(:,2),sampleCoords(:,3),'k.')
% % plot3(trace(1,1),trace(1,2),trace(1,3),'r^','markerfacecolor','r')
% grid on
% view(0,0)
% axis tight equal
% title('SOUTH','fontweight','bold')
