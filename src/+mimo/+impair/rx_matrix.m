function M = rx_matrix(err, nRx)
%RX_MATRIX  Distortion G_rx C_rx of the receive array.
%   M = mimo.impair.rx_matrix(err, nRx) for an error struct from mimo.impair.array_errors.
%   Theory: docs/01_theory.md, section 1.11.
M = mimo.impair.gain_coupling_matrix(nRx, err.rxGain, err.rxCoupling);
end
