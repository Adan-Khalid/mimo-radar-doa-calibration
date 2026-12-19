function R = sample_covariance(X)
%SAMPLE_COVARIANCE  Sample covariance R = X X^H / N of snapshots X (antennas x N).
%   R = mimo.signal.sample_covariance(X) returns the antennas x antennas matrix.
%   Theory: docs/01_theory.md, section 1.5.
R = X * X' / size(X, 2);
end
