function P = tdm_phasor(dopplerCycles, opts)
%TDM_PHASOR  Motion phase of every virtual channel for measured Doppler values.
%   P = mimo.real.tdm_phasor(dopplerCycles) returns the (nTx * nRx) x n matrix
%       P(k, i) = exp(sign j 2 pi (t_k - 1) f_i / nTx)
%   for Doppler f_i in cycles per loop and t_k the transmitter (1-based) of virtual antenna
%   k, transmitter-major. Transmitter t fires (t - 1) / nTx of a loop after the first, so
%   with sign = 1 this is the phase the motion adds; snapshots are corrected by multiplying
%   with conj(P) (mimo.real.apply_chain).
%   Options: 'nTx' (2), 'nRx' (4), 'sign' (1).
%   Theory: docs/01_theory.md, section 1.3.
arguments
    dopplerCycles double
    opts.nTx (1, 1) double {mustBeInteger, mustBePositive} = 2
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
    opts.sign (1, 1) double = 1
end
tx = repelem((0:opts.nTx - 1).', opts.nRx);
f = dopplerCycles(:).';
P = exp(opts.sign * 2j * pi * tx .* f / opts.nTx);
end
