function v = speed_axis(radar, opts)
%SPEED_AXIS  Radial speed in m/s of each shifted Doppler bin, as a row (positive: moving away).
%   v = mimo.frontend.speed_axis(radar) is mimo.frontend.doppler_cycles(nFft) times
%   wavelength / (2 chirp repetition). Option 'nFft' (default [] for radar.loops).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    radar struct
    opts.nFft double = []
end
n = opts.nFft;
if isempty(n)
    n = radar.loops;
end
v = mimo.frontend.doppler_cycles(n) * radar.wavelengthM / (2 * radar.chirpRepetitionS);
end
