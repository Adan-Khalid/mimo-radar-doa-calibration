function Phi = virtual_matrix(arr, err)
%VIRTUAL_MATRIX  Distortion of the virtual array: (G_tx C_tx) kron (G_rx C_rx).
%   Phi = mimo.impair.virtual_matrix(arr, err) for a layout struct arr
%   (mimo.array.load_layout) and an error struct err (mimo.impair.array_errors). The
%   Kronecker order matches the transmitter-major virtual antennas, k = (t - 1) nRx + r.
%   Position errors are not included: they change with angle, so no matrix holds them
%   (mimo.impair.response does).
%   Theory: docs/01_theory.md, section 1.11.
Phi = kron(mimo.impair.tx_matrix(err, arr.nTx), mimo.impair.rx_matrix(err, arr.nRx));
end
