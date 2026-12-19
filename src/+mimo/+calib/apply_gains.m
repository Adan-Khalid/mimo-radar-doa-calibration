function X = apply_gains(X, g)
%APPLY_GAINS  Calibrated data: every antenna's samples divided by its gain.
%   X = mimo.calib.apply_gains(X, g) for X (M x snapshots, or one column) and gains g
%   (M values).
%   Theory: docs/01_theory.md, section 1.12.
X = X ./ g(:);
end
