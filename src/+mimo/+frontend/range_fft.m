function x = range_fft(frame, opts)
%RANGE_FFT  FFT over the samples of each chirp (dimension 1), scaled to keep a tone's amplitude.
%   x = mimo.frontend.range_fft(frame) with frame samples x loops x RX x TX (complex)
%   multiplies every chirp by a periodic Hann window, takes the FFT along dimension 1 and
%   divides by the window sum. Options:
%     'window'  'hann' (default) or 'rect' (mimo.frontend.get_window)
%     'nFft'    FFT size; [] (default) for the number of samples, larger values zero-pad
%   With complex samples every bin is a positive range: bin b (1-based) is at
%   (b - 1) c fs / (2 S nFft) metres (mimo.frontend.range_axis).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    frame
    opts.window {mustBeTextScalar} = 'hann'
    opts.nFft double = []
end
w = mimo.frontend.get_window(opts.window, size(frame, 1));
x = fft(double(frame) .* w, opts.nFft, 1) / sum(w);
end
