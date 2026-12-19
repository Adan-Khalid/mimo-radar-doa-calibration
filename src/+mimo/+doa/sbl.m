function res = sbl(X, k, opts)
%SBL  Sparse Bayesian learning on an angle grid, with off-grid refinement.
%   res = mimo.doa.sbl(X, k) estimates k azimuths from snapshots X (antennas x
%   snapshots). Model: every grid angle carries a zero-mean Gaussian source of power
%   gamma_i, so the data covariance is S = sigma2 I + A diag(gamma) A^H. Starting from the
%   Bartlett powers on a 0.5 degree grid, the powers follow the fixed point of the
%   evidence gradient,
%       gamma_i <- gamma_i (a_i^H S^-1 R S^-1 a_i) / (a_i^H S^-1 a_i),
%   R the sample covariance, until the relative change of gamma (1-norm) falls below tol.
%   Most powers go to zero, with no regularisation weight to tune.
%   Noise power: learned by default, starting from 0.1 times the mean diagonal of R; after
%   every update it is the power of R outside the span of the k strongest grid peaks,
%   trace(P R) / (M - k), at least 1e-10. With 'noiseVar' it is fixed.
%   Off-grid refinement: for each of the k largest peaks, the powers of its own hill
%   (the run of samples falling away on both sides) are set to zero in S, the others
%   stay, and the angle that maximises the gain of one source,
%       mean over snapshots of |a^H S^-1 x|^2 / (a^H S^-1 a),
%   is found within one grid step of the peak with fminbnd (tolerance 1e-10 rad).
%   Options (name-value):
%     'positions', 'manifold', 'grid'   as for mimo.doa.bartlett (grid default 0.5 degree)
%     'noiseVar'  fixed noise power; [] (default) learns it
%     'nIter'     most iterations (100)
%     'tol'       relative change that stops the iterations (1e-4)
%     'refine'    true (default); false returns the grid angles of the peaks
%   res is a struct: angles (1 x k or fewer, ascending, radians), grid (row), spectrum
%   (row, gamma), info.iterations and info.noiseVar (the noise power used last).
%   Theory: docs/01_theory.md, section 1.9.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.positions double = []
    opts.manifold = []
    opts.grid double = []
    opts.noiseVar double = []
    opts.nIter (1, 1) double {mustBeInteger, mustBeNonnegative} = 100
    opts.tol (1, 1) double = 1e-4
    opts.refine (1, 1) logical = true
end
[m, n] = size(X);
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
    % Neighbouring columns of a fine grid are nearly identical and converge slowly; a 0.5
    % degree grid with the off-grid refinement gives the same angles in fewer iterations.
    thetaGrid = mimo.doa.grid_rad('stepDeg', 0.5);
end
thetaGrid = thetaGrid(:).';
A = manifold(thetaGrid);
R = X * X' / n;
norm2 = sum(abs(A).^2, 1);
gam = real(sum(conj(A) .* (R * A), 1)) ./ norm2.^2;
learnNoise = isempty(opts.noiseVar);
if learnNoise
    sigma2 = 0.1 * real(trace(R)) / m;
else
    sigma2 = double(opts.noiseVar);
end
I = eye(m);
iterations = 0;
for it = 1:opts.nIter
    Si = inv(sigma2 * I + (A .* gam) * A');
    SiA = Si * A;
    num = real(sum(conj(SiA) .* (R * SiA), 1));
    den = real(sum(conj(A) .* SiA, 1));
    gamNew = gam .* num ./ max(den, 1e-300, 'includenan');
    if learnNoise
        top = largest_peaks(gamNew, k);
        Ak = A(:, top);
        Pk = I - Ak * pinv(Ak);
        sigma2 = real(trace(Pk * R)) / (m - numel(top));
        if 1e-10 > sigma2
            sigma2 = 1e-10;
        end
    end
    change = sum(abs(gamNew - gam)) / max(sum(abs(gam)), 1e-300, 'includenan');
    gam = gamNew;
    iterations = it;
    if change < opts.tol
        break
    end
end
top = largest_peaks(gam, k);
step = thetaGrid(2) - thetaGrid(1);
searchOpts = optimset('TolX', 1e-10, 'Display', 'off');
ang = zeros(1, numel(top));
for j = 1:numel(top)
    i = top(j);
    if ~opts.refine
        ang(j) = thetaGrid(i);
        continue
    end
    [lo, hi] = hill(gam, i);
    g = gam;
    g(lo:hi) = 0;
    Si = inv(sigma2 * I + (A .* g) * A');
    ang(j) = fminbnd(@(t) neg_gain(manifold(t), Si, X), max(thetaGrid(i) - step, ...
        thetaGrid(1)), min(thetaGrid(i) + step, thetaGrid(end)), searchOpts);
end
res = struct('angles', sort(ang), 'grid', thetaGrid, 'spectrum', gam, ...
    'info', struct('iterations', iterations, 'noiseVar', sigma2));
end

function top = largest_peaks(g, k)
% Indices of the k largest local maxima of g (largest first; among equal values the
% earlier index comes first).
pk = mimo.doa.local_maxima(g);
[~, order] = sort(g(pk), 'descend');
top = pk(order(1:min(k, numel(order))));
end

function [lo, hi] = hill(p, i)
% The contiguous hill around the local maximum i: inclusive bounds of the samples that
% fall away from it on both sides.
lo = i;
while lo > 1 && p(lo - 1) < p(lo)
    lo = lo - 1;
end
hi = i;
while hi < numel(p) && p(hi + 1) < p(hi)
    hi = hi + 1;
end
end

function v = neg_gain(a, Si, X)
% Minus the likelihood gain of one source with steering vector a.
q = a' * Si * X;
v = -mean(abs(q).^2) / real(a' * Si * a);
end
