function res = music(X, k, opts)
%MUSIC  MUSIC with forward-backward averaging and spatial smoothing.
%   res = mimo.doa.music(X, k) estimates k azimuths from snapshots X (antennas x
%   snapshots) on a uniform half-wavelength line: the smoothed covariance
%   (mimo.doa.smoothed_covariance), its noise subspace (mimo.doa.noise_subspace), the
%   pseudo-spectrum (mimo.doa.music_spectrum) on a 0.25 degree grid and its k largest
%   peaks, each refined by maximising the pseudo-spectrum itself (mimo.doa.find_peaks).
%   Options (name-value):
%     'L'        subarray length (default M, no smoothing); needs k < L
%     'fb'       forward-backward averaging (true)
%     'grid'     azimuth grid (radians); default mimo.doa.grid_rad('stepDeg', 0.25)
%     'refine'   true (default) to refine every peak on the continuous spectrum
%   The options of the other estimators ('positions', 'manifold', 'tls', 'nIter', 'tol',
%   'noiseVar') are accepted and ignored, so one call can serve every method; MUSIC with
%   smoothing works on the data of a uniform line.
%   res is a struct: angles (1 x k or fewer, ascending, radians), grid (row), spectrum
%   (row, on the grid), info.L (the subarray length used).
%   Theory: docs/01_theory.md, section 1.6.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.L double {mustBeInteger} = []
    opts.fb (1, 1) logical = true
    opts.grid double = []
    opts.refine (1, 1) logical = true
    opts.positions = []
    opts.manifold = []
    opts.tls = []
    opts.nIter = []
    opts.tol = []
    opts.noiseVar = []
end
R = mimo.doa.smoothed_covariance(X, 'L', opts.L, 'fb', opts.fb);
L = size(R, 1);
if k >= L
    error('mimo:doa:tooManySources', 'MUSIC needs fewer sources than subarray antennas');
end
En = mimo.doa.noise_subspace(R, k);
thetaGrid = opts.grid;
if isempty(thetaGrid)
    thetaGrid = mimo.doa.grid_rad('stepDeg', 0.25);
end
thetaGrid = thetaGrid(:).';
p = mimo.doa.music_spectrum(En, thetaGrid);
f = [];
if opts.refine
    f = @(t) mimo.doa.music_spectrum(En, t);
end
ang = mimo.doa.find_peaks(thetaGrid, p, k, 'refine', f);
res = struct('angles', ang, 'grid', thetaGrid, 'spectrum', p, 'info', struct('L', L));
end
