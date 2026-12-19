function g = unstructured_gains(rs, n, gainDbStd, phaseDegStd)
%UNSTRUCTURED_GAINS  One independent gain and phase per virtual antenna.
%   g = mimo.impair.unstructured_gains(rs, n, gainDbStd, phaseDegStd) draws n gains as
%   mimo.impair.random_gain_phase: the error model that ignores the transmit and receive
%   structure of a MIMO array.
%   Theory: docs/01_theory.md, section 1.11.
g = mimo.impair.random_gain_phase(rs, n, gainDbStd, phaseDegStd);
end
