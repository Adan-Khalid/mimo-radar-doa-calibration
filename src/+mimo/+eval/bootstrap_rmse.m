function [lo, hi] = bootstrap_rmse(rs, errors, opts)
%BOOTSTRAP_RMSE  Percentile bootstrap interval for the RMSE, resampling trials.
%   [lo, hi] = mimo.eval.bootstrap_rmse(rs, errors) takes errors with one row per trial
%   (a vector is one error per trial; a matrix holds, for example, one column per source)
%   and drops every trial with a NaN or Inf. It draws nBoot resamples of the n trials
%   with replacement from the RandStream rs (an nBoot x n matrix of indices from randi),
%   computes the RMSE over all errors of each resample, and returns the (1 - level) / 2
%   and 1 - (1 - level) / 2 quantiles of these values (mimo.eval.quantile). With no
%   finite trial it returns NaN, NaN.
%   Options: 'nBoot' (1000), 'level' (0.95).
%   Theory: docs/01_theory.md, section 1.10.
arguments
    rs (1, 1) RandStream
    errors double
    opts.nBoot (1, 1) double {mustBeInteger, mustBePositive} = 1000
    opts.level (1, 1) double = 0.95
end
e = errors;
if isvector(e)
    e = e(:);
end
e = reshape(e, size(e, 1), []);
e = e(all(isfinite(e), 2), :);
n = size(e, 1);
if n == 0
    lo = NaN;
    hi = NaN;
    return
end
idx = randi(rs, n, opts.nBoot, n);
% Mean square of a resample = sum over its trials of the trial's sum of squares,
% divided by the number of errors in it.
sq = sum(e.^2, 2);
picked = reshape(sq(idx), size(idx));
vals = sqrt(sum(picked, 2) / numel(e));
a = (1 - opts.level) / 2;
lo = mimo.eval.quantile(vals, a);
hi = mimo.eval.quantile(vals, 1 - a);
end
