function res = esprit_in_blocks(X, k, opts)
%ESPRIT_IN_BLOCKS  ESPRIT with the shift taken inside every transmitter block.
%   res = mimo.partcal.esprit_in_blocks(X, k, 'blocks', blocks) estimates k angles from X
%   (antennas x snapshots, or one snapshot) of a virtual array whose blocks (1-based block
%   index of every antenna) may carry unknown phases, even different ones per source. On
%   the block-shift smoothed covariance (mimo.partcal.rare_smoothed_covariance), rows
%   1..m-1 and 2..m of every block of the signal subspace are shifted copies of each other
%   for every source, so the eigenvalues of the rotation between them are
%   exp(1j pi sin(theta_k)) whatever the block phases; the aperture between the blocks is
%   given up.
%   Options: 'positions' (checks the blocks, see mimo.partcal.shifted_snapshots), 'm'
%   (antennas per block in the sub-arrays, default 3), 'fb' (forward-backward averaging,
%   default false), 'tls' (total least squares for the rotation, default true).
%   Returns a struct: angles (1 x k, ascending, radians), grid and spectrum empty, and info
%   with the rotation eigenvalues and m.
%   Theory: docs/01_theory.md, sections 1.7 and 1.15.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBePositive}
    opts.positions double = []
    opts.blocks double = []
    opts.m (1, 1) double {mustBeInteger} = 3
    opts.fb (1, 1) logical = false
    opts.tls (1, 1) logical = true
end
if isempty(opts.blocks)
    error('mimo:partcal:needBlocks', ...
        'ESPRIT in blocks needs the block index of every antenna');
end
m = opts.m;
R = mimo.partcal.rare_smoothed_covariance(X, opts.blocks, m, 'fb', opts.fb, ...
    'positions', opts.positions);
nBlocks = floor(size(R, 1) / m);
if k > nBlocks * (m - 1)
    error('mimo:partcal:tooManySources', 'too many sources for the shifted rows of the blocks');
end
[V, D] = eig((R + R') / 2);
[~, order] = sort(real(diag(D)), 'descend');
Es = V(:, order(1:k));                                  % signal subspace
rows = reshape((0:nBlocks - 1) * m + (1:m - 1).', [], 1);
Psi = mimo.doa.esprit_rotation_pair(Es(rows, :), Es(rows + 1, :), 'tls', opts.tls);
lam = eig(Psi);
u = min(max(angle(lam) / pi, -1), 1);
res = struct();
res.angles = sort(asin(u)).';
res.grid = [];
res.spectrum = [];
res.info = struct('eigenvalues', lam, 'm', m);
end
