function spec = angle_fft(xVirtual, opts)
%ANGLE_FFT  Zero-padded FFT across the virtual array, zero angle at the centre bin.
%   spec = mimo.frontend.angle_fft(xVirtual) takes the FFT along the last dimension of
%   xVirtual (one row of virtual-antenna values per detection, n x 8), moves zero angle to
%   the centre (fftshift) and divides by the window sum. A column is taken as one row.
%   Options:
%     'nFft'    FFT size (default 64)
%     'window'  window across the antennas, 'rect' (default) or 'hann'
%   Bin a (1-based) has the phase step (a - 1 - floor(nFft / 2)) / nFft cycles per antenna,
%   which is spacing sin(azimuth) (mimo.frontend.bin_to_azimuth_deg). On a half-wavelength
%   line this is the Bartlett spectrum on a grid in sin(azimuth).
%   Theory: docs/01_theory.md, sections 1.1 and 1.5.
arguments
    xVirtual
    opts.nFft (1, 1) double {mustBeInteger, mustBePositive} = 64
    opts.window {mustBeTextScalar} = 'rect'
end
x = double(xVirtual);
if iscolumn(x)
    x = x.';
end
dim = ndims(x);
w = mimo.frontend.get_window(opts.window, size(x, dim));
w = reshape(w, [ones(1, dim - 1), numel(w)]);
spec = fftshift(fft(x .* w, opts.nFft, dim), dim) / sum(w);
end
