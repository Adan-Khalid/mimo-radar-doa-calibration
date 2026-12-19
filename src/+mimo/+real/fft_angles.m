function theta = fft_angles(X, positions, opts)
%FFT_ANGLES  Angle of the beam peak for every snapshot, on a fine grid (radians, a row).
%   theta = mimo.real.fft_angles(X, positions) evaluates |a(theta)^H x|^2 for every column x
%   of X on the azimuth grid -limitDeg, -limitDeg + stepDeg, ... up to limitDeg degrees
%   and returns the grid angle of the largest value (the first one on ties). On a
%   half-wavelength line this is the peak of the zero-padded angle FFT. positions are the
%   antenna positions (mimo.array.steering).
%   Options: 'stepDeg' (0.05), 'limitDeg' (90).
%   Theory: docs/01_theory.md, sections 1.5 and 1.16.
arguments
    X double
    positions double
    opts.stepDeg (1, 1) double {mustBePositive} = 0.05
    opts.limitDeg (1, 1) double = 90
end
nGrid = ceil((2 * opts.limitDeg + 1e-9) / opts.stepDeg);
gridRad = (-opts.limitDeg + (0:nGrid - 1) * opts.stepDeg) * (pi / 180);
A = mimo.array.steering(positions, gridRad);
n = size(X, 2);
theta = zeros(1, n);
chunk = 2000;
for s = 1:chunk:n
    k = s:min(s + chunk - 1, n);
    [~, i] = max(abs(A' * X(:, k)).^2, [], 1);
    theta(k) = gridRad(i);
end
end
