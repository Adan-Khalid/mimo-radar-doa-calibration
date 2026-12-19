function x = doppler_fft(rangeCube, opts)
%DOPPLER_FFT  FFT over chirp loops (dimension 2), with zero speed moved to the centre bin.
%   x = mimo.frontend.doppler_fft(rangeCube) with rangeCube range bins x loops x RX x TX
%   (mimo.frontend.range_fft) multiplies the loops by a periodic Hann window, takes the FFT
%   along dimension 2, moves zero Doppler to the centre (fftshift) and divides by the
%   window sum. Options:
%     'window'  'hann' (default) or 'rect'
%     'nFft'    FFT size; [] (default) for the number of loops
%   After the shift, bin d (1-based) has a phase step of (d - 1 - floor(nFft / 2)) / nFft
%   cycles per loop (mimo.frontend.doppler_cycles).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    rangeCube
    opts.window {mustBeTextScalar} = 'hann'
    opts.nFft double = []
end
w = mimo.frontend.get_window(opts.window, size(rangeCube, 2));
x = fft(double(rangeCube) .* reshape(w, 1, []), opts.nFft, 2);
x = fftshift(x, 2) / sum(w);
end
