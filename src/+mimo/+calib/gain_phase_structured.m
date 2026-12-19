function g = gain_phase_structured(Y, A, nTx, nRx)
%GAIN_PHASE_STRUCTURED  Virtual-antenna gains with the MIMO structure g = gTx kron gRx.
%   g = mimo.calib.gain_phase_structured(Y, A, nTx, nRx): the per-antenna gains of
%   mimo.calib.gain_phase(Y, A), replaced by their nearest transmit-kron-receive product
%   (mimo.calib.kron_rank_one). nTx + nRx - 1 complex unknowns instead of nTx nRx - 1.
%   Column, first antenna at gain 1.
%   Theory: docs/01_theory.md, section 1.12.
[gTx, gRx] = mimo.calib.kron_rank_one(mimo.calib.gain_phase(Y, A), nTx, nRx);
g = kron(gTx, gRx);
g = g / g(1);
end
