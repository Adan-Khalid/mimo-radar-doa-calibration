function g = gain_phase(Y, A)
%GAIN_PHASE  One complex gain per virtual antenna from pilots at known angles.
%   g = mimo.calib.gain_phase(Y, A) with Y (M x P) the pilot snapshots and A (M x P) the
%   ideal steering vectors at the pilot angles. Each ratio y_p .* conj(a_p) points along the
%   gain vector (times the pilot's unknown amplitude), so the best rank-one fit of the
%   ratios, the first left singular vector, is the estimate. Returned as a column scaled so
%   the first antenna has gain 1 (calibration cannot fix a common complex factor).
%   Theory: docs/01_theory.md, section 1.12.
[U, ~, ~] = svd(Y .* conj(A), 'econ');
g = U(:, 1) / U(1, 1);
end
