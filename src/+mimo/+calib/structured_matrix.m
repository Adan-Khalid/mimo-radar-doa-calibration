function Phi = structured_matrix(gTx, cTx, gRx, cRx)
%STRUCTURED_MATRIX  Virtual-array distortion (G_tx C_tx) kron (G_rx C_rx).
%   Phi = mimo.calib.structured_matrix(gTx, cTx, gRx, cRx) with gains gTx, gRx (one per
%   physical antenna) and coupling coefficients cTx, cRx at a distance of 1, 2, ...
%   spacings (empty: no coupling), each array's coupling a banded symmetric Toeplitz matrix
%   (mimo.impair.toeplitz_coupling).
%   Theory: docs/01_theory.md, sections 1.11 and 1.12.
T = diag(gTx(:)) * mimo.impair.toeplitz_coupling(numel(gTx), cTx);
R = diag(gRx(:)) * mimo.impair.toeplitz_coupling(numel(gRx), cRx);
Phi = kron(T, R);
end
