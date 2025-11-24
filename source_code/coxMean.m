function [mean_cox, CI_lower, CI_upper] = coxMean(vals, statScores)
% COXMEAN calculates the more robust Cox Mean and confidence intervals for lognormal data
% 
% Use Cox's method to determine the mean & confidence intervals for a
% lognormal distribution. For large sample sizes, the naive mean approaches
% the Cox mean, but the Cox mean is generally more reliable for lognormal data.
% Likewise, Cox confidence intervals are less biased and provide better
% coverage of the true value.
%
% NOTE that the formulas are for base e
% logs (natural log, ln), but the underlying distribution for
% susceptibilities is base 10. This is okay because:
% If Y = log10(X) has a normal distribution, then Y = ln(X) is
% also normally distributed because Y = log10(X) = ln(X) /
% ln(10), and ln(10) is just a constant. Note also that for
% small sample numbers, a t-modified Cox method is used here
% (implemented by variable statScore) as described by Olsson (
% Journal of Statistics Education 13, 2005)
%
% Also NOTE that the Cox mean is a poor estimator (giving extreme mean values)
% when sample sizes are
% relatively small and variances are relatively large. To mitigate against
% this, the mean is taken as the naive mean when the Cox mean falls outside
% of the supplied range of sample values.
%
% USAGE:
%    mean_cox = coxMean(vals);
%       Returns just the mean.
%    [mean_cox, CI_lower, CI_upper] = coxMean(vals, statScores);
%       Returns the mean and confidence intervals on that mean. statScores
%       is either the Z or t score for the appropriate number of samples.

    error(nargchk(1, 2, nargin, 'struct'))
    error(nargoutchk(1, 3, nargin, 'struct'))
    
    NEAR_ZERO_VALUE = 1e-7;
    
    % Take natural log watching for 0 values
    valsNatLog = log(max(vals, NEAR_ZERO_VALUE));

    mu = mean(valsNatLog);
    variance = var(valsNatLog);

    % ORIGINAL ------
    % Calculate candidate Cox mean
    partA = mu + (variance / 2);
    % Note: candidateMean = exp(partA);
    if exp(partA) > max(vals)
        % candidate mean is outside range of sample values so
        % revert to naive mean estimate
        mean_cox = mean(vals); 
        partA = log(max(mean_cox, NEAR_ZERO_VALUE));
    else
        % keep the Cox estimate
        mean_cox = exp(partA);
    end
    
    % Only calculate confidence intervals if output args are supplied
    if nargout > 1
        nPoints = length(vals);
        partB = statScores .* sqrt((variance / nPoints) + (variance .* variance ./ (2 * (nPoints - 1))));
        CI_lower = max(0.0,exp(partA - partB));
        CI_upper = exp(partA + partB);
    end
