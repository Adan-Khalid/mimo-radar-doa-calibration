function f = doppler_cycles(nFft)
%DOPPLER_CYCLES  Phase step per chirp loop, in cycles, of each shifted Doppler bin (a row).
%   f = mimo.frontend.doppler_cycles(nFft) gives (d - 1 - floor(nFft / 2)) / nFft for bins
%   d = 1, ..., nFft, from -0.5 up to just below 0.5.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    nFft (1, 1) double {mustBeInteger, mustBePositive}
end
f = ((0:nFft - 1) - floor(nFft / 2)) / nFft;
end
