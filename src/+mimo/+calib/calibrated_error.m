function e = calibrated_error(PhiTrue, PhiEst)
%CALIBRATED_ERROR  Relative error of the calibrated array, ignoring the common scale.
%   e = mimo.calib.calibrated_error(PhiTrue, PhiEst) is
%       || c PhiEst^-1 PhiTrue - I ||_F / sqrt(M),   c = M / trace(PhiEst^-1 PhiTrue),
%   so a calibration that is right up to one complex factor scores 0.
%   Theory: docs/01_theory.md, section 1.12.
E = PhiEst \ PhiTrue;
m = size(E, 1);
c = trace(E) / m;
e = norm(E / c - eye(m), 'fro') / sqrt(m);
end
