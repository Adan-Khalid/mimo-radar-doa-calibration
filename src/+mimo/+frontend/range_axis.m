function r = range_axis(radar, opts)
%RANGE_AXIS  Range in metres of each range bin, as a column.
%   r = mimo.frontend.range_axis(radar) for radar = mimo.frontend.radar_config(): bin b
%   (1-based) holds the beat frequency (b - 1) fs / nFft, which is the range
%   (b - 1) fs / nFft * c / (2 S). Option 'nFft' (default [] for radar.adcSamples).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    radar struct
    opts.nFft double = []
end
n = opts.nFft;
if isempty(n)
    n = radar.adcSamples;
end
beat = (0:n - 1).' * radar.sampleRateHz / n;
r = beat * radar.c / (2 * radar.slopeHzPerS);
end
