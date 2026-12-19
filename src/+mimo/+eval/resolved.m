function tf = resolved(est, truth)
%RESOLVED  Whether two sources are resolved.
%   tf = mimo.eval.resolved(est, truth) is true when there are exactly two true angles and
%   exactly two estimates and, after sorting both, each estimate lies strictly within half
%   the separation of the true angles from its source. The rule needs no spectrum, so it
%   applies to every method alike.
%   Theory: docs/01_theory.md, section 1.10.
truth = sort(double(truth(:).'));
est = sort(double(est(:).'));
if numel(truth) ~= 2 || numel(est) ~= 2
    tf = false;
    return
end
half = 0.5 * abs(truth(2) - truth(1));
tf = all(abs(est - truth) < half);
end
