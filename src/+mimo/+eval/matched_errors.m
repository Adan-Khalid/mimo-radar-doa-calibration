function e = matched_errors(est, truth)
%MATCHED_ERRORS  Errors of sorted estimates against sorted true angles.
%   e = mimo.eval.matched_errors(est, truth) sorts both and returns est - truth, a row with
%   one error per true angle. When a method returns a different number of angles, each
%   true angle is paired with the nearest estimate (the first one on a tie), so a merged
%   pair counts as an error on both sources. No estimate at all gives NaN errors.
%   Theory: docs/01_theory.md, section 1.10.
truth = sort(double(truth(:).'));
est = sort(double(est(:).'));
if isempty(est)
    e = nan(1, numel(truth));
elseif numel(est) == numel(truth)
    e = est - truth;
else
    [~, j] = min(abs(est - truth.'), [], 2);
    e = est(j(:).') - truth;
end
end
