function M = gain_coupling_matrix(n, gain, coupling)
%GAIN_COUPLING_MATRIX  Distortion G C of one physical array (gains after coupling).
%   M = mimo.impair.gain_coupling_matrix(n, gain, coupling) is diag(gain) times
%   mimo.impair.toeplitz_coupling(n, coupling) for n antennas. An empty gain or coupling
%   means none (identity).
%   Theory: docs/01_theory.md, section 1.11.
if isempty(gain)
    G = eye(n);
else
    G = diag(gain(:));
end
if isempty(coupling)
    C = eye(n);
else
    C = mimo.impair.toeplitz_coupling(n, coupling);
end
M = G * C;
end
