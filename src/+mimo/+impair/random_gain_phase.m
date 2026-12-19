function g = random_gain_phase(rs, n, gainDbStd, phaseDegStd)
%RANDOM_GAIN_PHASE  Random complex gains: Gaussian gain in dB and Gaussian phase.
%   g = mimo.impair.random_gain_phase(rs, n, gainDbStd, phaseDegStd) draws n gains (column)
%   from the RandStream rs: 10^(gDb / 20) exp(1j ph), with gDb of standard deviation
%   gainDbStd (dB) and ph of standard deviation phaseDegStd (degrees). The gains in dB are
%   drawn first, then the phases.
%   Theory: docs/01_theory.md, section 1.11.
gDb = gainDbStd * randn(rs, n, 1);
ph = deg2rad(phaseDegStd) * randn(rs, n, 1);
g = 10.^(gDb / 20) .* exp(1j * ph);
end
