function w = wrap_cycles(f)
%WRAP_CYCLES  What the Doppler FFT measures: f folded into [-0.5, 0.5).
%   w = mimo.tdm.wrap_cycles(f) for Doppler f in cycles per loop (any shape). mod keeps
%   the result in [0, 1) for negative f too.
%   Theory: docs/01_theory.md, section 1.3.
w = mod(f + 0.5, 1) - 0.5;
end
