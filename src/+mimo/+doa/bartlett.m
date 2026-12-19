function res = bartlett(X, k, opts)
%BARTLETT  Bartlett beamformer (the angle FFT), the baseline estimator.
%   res = mimo.doa.bartlett(X, k) estimates k azimuths from snapshots X (antennas x
%   snapshots) of a half-wavelength line 0, 1, ..., M - 1: the Bartlett spectrum
%   (mimo.doa.bartlett_spectrum) on a 0.25 degree grid over [-90, 90] degrees, its k
%   largest peaks, each refined by maximising the spectrum itself (mimo.doa.find_peaks).
%   On such a line the spectrum equals the zero-padded FFT across the antennas.
%   Options (name-value):
%     'positions'  antenna positions (M x 1 or M x 2, half wavelengths) for the ideal
%                  manifold; default 0, 1, ..., M - 1
%     'manifold'   handle theta -> steering matrix; replaces positions (for example a
%                  calibrated array response)
%     'grid'       azimuth grid (radians); default mimo.doa.grid_rad('stepDeg', 0.25)
%     'refine'     true (default) to refine every peak on the continuous spectrum; false
%                  for the parabola through three grid values
%   res is a struct: angles (1 x k or fewer, ascending, radians), grid (row), spectrum
%   (row, on the grid), info (an empty struct).
%   Theory: docs/01_theory.md, section 1.5.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.positions double = []
    opts.manifold = []
    opts.grid double = []
    opts.refine (1, 1) logical = true
end
manifold = opts.manifold;
if isempty(manifold)
    pos = opts.positions;
    if isempty(pos)
        pos = mimo.array.ula(size(X, 1));
    end
    manifold = mimo.array.ideal_manifold(pos);
end
thetaGrid = opts.grid;
if isempty(thetaGrid)
    thetaGrid = mimo.doa.grid_rad('stepDeg', 0.25);
end
thetaGrid = thetaGrid(:).';
p = mimo.doa.bartlett_spectrum(X, manifold, thetaGrid);
f = [];
if opts.refine
    f = @(t) mimo.doa.bartlett_spectrum(X, manifold, t);
end
ang = mimo.doa.find_peaks(thetaGrid, p, k, 'refine', f);
res = struct('angles', ang, 'grid', thetaGrid, 'spectrum', p, 'info', struct());
end
