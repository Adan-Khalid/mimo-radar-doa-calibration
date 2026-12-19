function X = apply_matrix(X, Phi)
%APPLY_MATRIX  Calibrated data Phi^-1 X.
%   X = mimo.calib.apply_matrix(X, Phi) for X (M x snapshots, or one column) and a
%   calibration matrix Phi (M x M), solved without forming the inverse.
%   Theory: docs/01_theory.md, section 1.12.
X = Phi \ X;
end
