function res = esprit(X, k, opts)
%ESPRIT  ESPRIT on the smoothed, forward-backward averaged covariance.
%   res = mimo.doa.esprit(X, k) estimates k azimuths from snapshots X (antennas x
%   snapshots) on a uniform half-wavelength line. The signal subspace Es (eigenvectors of
%   the k largest eigenvalues of mimo.doa.smoothed_covariance) gives the rotation Psi
%   between its first and last L - 1 rows (mimo.doa.esprit_rotation); the eigenvalues
%   lambda of Psi give theta = asin(angle(lambda) / pi), with angle(lambda) / pi clipped
%   to [-1, 1]. No grid and no search.
%   Options (name-value):
%     'L'     subarray length (default M, no smoothing); needs k < L
%     'fb'    forward-backward averaging (true)
%     'tls'   total least squares for Psi (true); false for ordinary least squares
%   The options of the other estimators ('positions', 'manifold', 'grid', 'refine',
%   'nIter', 'tol', 'noiseVar') are accepted and ignored, so one call can serve every
%   method.
%   res is a struct: angles (1 x k, ascending, radians), grid and spectrum (empty rows),
%   info.eigenvalues (row, in the order eig returns them) and info.L.
%   Theory: docs/01_theory.md, section 1.7.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.L double {mustBeInteger} = []
    opts.fb (1, 1) logical = true
    opts.tls (1, 1) logical = true
    opts.positions = []
    opts.manifold = []
    opts.grid = []
    opts.refine = []
    opts.nIter = []
    opts.tol = []
    opts.noiseVar = []
end
R = mimo.doa.smoothed_covariance(X, 'L', opts.L, 'fb', opts.fb);
L = size(R, 1);
if k >= L
    error('mimo:doa:tooManySources', 'ESPRIT needs fewer sources than subarray antennas');
end
V = fliplr(eig_ascending(R));
Es = V(:, 1:k);
lam = eig(mimo.doa.esprit_rotation(Es, 'tls', opts.tls));
u = min(max(angle(lam) / pi, -1), 1);
ang = sort(asin(u(:).'));
res = struct('angles', ang, 'grid', zeros(1, 0), 'spectrum', zeros(1, 0), ...
    'info', struct('eigenvalues', lam(:).', 'L', L));
end

function V = eig_ascending(R)
% Eigenvectors of a Hermitian matrix, eigenvalues in ascending order (eig does not
% guarantee an order).
[V, D] = eig((R + R') / 2);
[~, order] = sort(real(diag(D)), 'ascend');
V = V(:, order);
end
