function M = tx_matrix(err, nTx)
%TX_MATRIX  Distortion G_tx C_tx of the transmit array.
%   M = mimo.impair.tx_matrix(err, nTx) for an error struct from mimo.impair.array_errors.
%   Theory: docs/01_theory.md, section 1.11.
M = mimo.impair.gain_coupling_matrix(nTx, err.txGain, err.txCoupling);
end
