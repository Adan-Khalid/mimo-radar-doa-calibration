function p = tdm_phasor(dopplerCycles, nTx, nRx)
%TDM_PHASOR  Factors that undo the motion phase between transmitters, one row per detection.
%   p = mimo.frontend.tdm_phasor(dopplerCycles, nTx, nRx) returns numel(dopplerCycles) x
%   (nTx * nRx) factors to multiply onto rows of virtual-array values (transmitter-major).
%   Transmitter t (1-based) fires (t - 1) / nTx of a loop after the first one, so a target
%   whose phase advances by f cycles per loop has gained 2 pi f (t - 1) / nTx more on it:
%       p(i, k) = exp(-j 2 pi f_i (t_k - 1) / nTx).
%   Theory: docs/01_theory.md, section 1.3.
arguments
    dopplerCycles double
    nTx (1, 1) double {mustBeInteger, mustBePositive}
    nRx (1, 1) double {mustBeInteger, mustBePositive}
end
txOfK = repelem(0:nTx - 1, nRx);
p = exp(-2j * pi * dopplerCycles(:) .* txOfK / nTx);
end
