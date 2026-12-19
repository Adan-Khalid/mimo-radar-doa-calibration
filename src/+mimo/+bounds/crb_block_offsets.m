function C = crb_block_offsets(positions, theta, S, blocks, opts)
%CRB_BLOCK_OFFSETS  Deterministic bound with an unknown phase on every block but the first.
%   C = mimo.bounds.crb_block_offsets(positions, theta, S, blocks) is the K x K bound
%   matrix (rad^2) on the azimuths theta (K values, radians) for waveforms S (K x N; for
%   one source any vector of N values), antennas at positions (M x 1 or M x 2, half
%   wavelengths) and white noise of unit power. blocks (M values, 1-based) is the block
%   of every antenna; for a TDM-MIMO virtual array it is the transmitter, arr.txOf.
%   The model is x = diag(exp(j phi(blocks))) A(theta) s + n at phi = 0. The unknowns
%   are the azimuths and the phases of blocks 2, 3, ..., max(blocks) (block 1 is the
%   reference); the waveforms are nuisance parameters removed by the projection P onto
%   the complement of the columns of A, so the Fisher matrix is
%       J(i, j) = 2 / sigma2 sum over snapshots of Re[(dA_i s)^H P (dA_j s)].
%   The bound is the azimuth block of inv(J).
%   Options: 'sigma2' (noise power, 1); 'knownOffsets' (false): with true the phases are
%   not estimated and the result equals mimo.bounds.crb_deterministic.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    positions double
    theta double
    S double
    blocks double {mustBeInteger, mustBePositive}
    opts.sigma2 (1, 1) double = 1
    opts.knownOffsets (1, 1) logical = false
end
th = theta(:).';
k = numel(th);
if k == 1
    S = reshape(S, 1, []);
end
blocks = blocks(:);
A = mimo.array.steering(positions, th);
D = mimo.array.steering_derivative(positions, th);
P = eye(size(A, 1)) - A * pinv(A);
nOffsets = 0;
if ~opts.knownOffsets
    nOffsets = max(blocks) - 1;
end
% Derivative of A S with respect to every parameter, one M x N matrix each.
derivs = cell(1, k + nOffsets);
for i = 1:k
    Di = zeros(size(A));
    Di(:, i) = D(:, i);
    derivs{i} = Di * S;
end
AS = A * S;
for b = 2:nOffsets + 1
    mask = double(blocks == b);
    derivs{k + b - 1} = 1j * mask .* AS;
end
nPar = numel(derivs);
PD = cell(1, nPar);
for i = 1:nPar
    PD{i} = P * derivs{i};
end
J = zeros(nPar);
for i = 1:nPar
    for j = i:nPar
        J(i, j) = 2 / opts.sigma2 * real(sum(conj(derivs{i}) .* PD{j}, 'all'));
        J(j, i) = J(i, j);
    end
end
Cfull = inv(J);
C = Cfull(1:k, 1:k);
end
