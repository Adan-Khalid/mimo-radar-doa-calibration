function r = rmse(errors)
%RMSE  Root mean square of the finite values of errors (NaN when there are none).
%   r = mimo.eval.rmse(errors) takes all elements of errors; NaN and Inf are left out.
%   Theory: docs/01_theory.md, section 1.10.
e = double(errors(:));
e = e(isfinite(e));
if isempty(e)
    r = NaN;
else
    r = sqrt(mean(e.^2));
end
end
