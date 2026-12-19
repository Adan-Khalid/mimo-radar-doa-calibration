function res = iaa(X, k, opts)
%IAA  Iterative adaptive approach (IAA) on an angle grid.
%   res = mimo.doa.iaa(X, k) estimates k azimuths from snapshots X (antennas x
%   snapshots). Starting from the Bartlett powers p on a 0.25 degree grid, it repeats:
%   build the covariance the powers imply, R = A diag(p) A^H (plus a loading of 1e-12
%   times its mean diagonal), and re-estimate every grid amplitude with the adaptive
%   filter it gives,
%       s_k = a_k^H R^-1 x / (a_k^H R^-1 a_k),   p_k = mean over snapshots of |s_k|^2,
%   until the relative change of p (2-norm) falls below tol. R comes from the powers, not
%   from averaging snapshots, so IAA works from a single snapshot. The k largest peaks of
%   p are refined by maximising the same power formula over a continuous angle, with R
%   built from the final powers (mimo.doa.find_peaks).
%   Options (name-value):
%     'positions', 'manifold', 'grid', 'refine'   as for mimo.doa.bartlett
%     'nIter'   most iterations (30)
%     'tol'     relative change that stops the iterations (1e-4)
%   res is a struct: angles (1 x k or fewer, ascending, radians), grid (row), spectrum
%   (row, the powers p), info.iterations.
%   Theory: docs/01_theory.md, section 1.8.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.positions double = []
    opts.manifold = []
    opts.grid double = []
    opts.nIter (1, 1) double {mustBeInteger, mustBeNonnegative} = 30
    opts.tol (1, 1) double = 1e-4
    opts.refine (1, 1) logical = true
end
m = size(X, 1);
manifold = opts.manifold;
if isempty(manifold)
    pos = opts.positions;
    if isempty(pos)
        pos = mimo.array.ula(m);
    end
    manifold = mimo.array.ideal_manifold(pos);
end
thetaGrid = opts.grid;
if isempty(thetaGrid)
    thetaGrid = mimo.doa.grid_rad('stepDeg', 0.25);
end
thetaGrid = thetaGrid(:).';
A = manifold(thetaGrid);
p = mean(abs(A' * X).^2, 2).' ./ sum(abs(A).^2, 1).^2;
iterations = 0;
for it = 1:opts.nIter
    Ri = inv(model_covariance(A, p, m));
    pNew = powers(X, A, Ri);
    change = norm(pNew - p) / max(norm(p), 1e-300, 'includenan');
    p = pNew;
    iterations = it;
    if change < opts.tol
        break
    end
end
Ri = inv(model_covariance(A, p, m));
f = [];
if opts.refine
    f = @(t) powers(X, manifold(t), Ri);
end
ang = mimo.doa.find_peaks(thetaGrid, p, k, 'refine', f);
res = struct('angles', ang, 'grid', thetaGrid, 'spectrum', p, ...
    'info', struct('iterations', iterations));
end

function R = model_covariance(A, p, m)
% R = A diag(p) A^H with a tiny diagonal loading, so that it can always be inverted.
R = (A .* p) * A';
R = R + 1e-12 * real(trace(R)) / m * eye(m);
end

function p = powers(X, A, Ri)
% p_k = mean over snapshots of |a_k^H R^-1 x / (a_k^H R^-1 a_k)|^2, one per column of A.
RiA = Ri * A;
num = A' * (Ri * X);
den = real(sum(conj(A) .* RiA, 1)).';
p = mean(abs(num ./ den).^2, 2).';
end
