function A = normalise_columns(A)
%NORMALISE_COLUMNS  Scale every steering vector to norm sqrt(M), as for an ideal array.
%   A = mimo.calib.normalise_columns(A) for A (M x angles). A calibrated manifold also
%   carries how the gain changes with angle; an estimator that divides by the steering
%   vector's norm (Bartlett divides by ||a||^4) would then favour angles of low gain, so the
%   direction search uses the shape of the response only.
%   Theory: docs/01_theory.md, section 1.14.
A = A * sqrt(size(A, 1)) ./ vecnorm(A, 2, 1);
end
