function V = response(arr, theta, err)
%RESPONSE  Virtual-array response of an imperfect MIMO array, at elevation 0.
%   V = mimo.impair.response(arr, theta) is the ideal response
%   mimo.array.steering(arr.virtual, theta), nVirtual x numel(theta).
%   V = mimo.impair.response(arr, theta, err) applies the errors err
%   (mimo.impair.array_errors) on the physical antennas: column j is
%       (G_tx C_tx a_tx(theta_j)) kron (G_rx C_rx a_rx(theta_j)),
%   where a_tx and a_rx are the steering vectors of the transmitters and receivers moved
%   by their position errors. Angles in radians.
%   Theory: docs/01_theory.md, section 1.11.
arguments
    arr struct
    theta double
    err = []
end
if isempty(err)
    V = mimo.array.steering(arr.virtual, theta);
    return
end
tx = arr.tx;
rx = arr.rx;
if ~isempty(err.txShift)
    tx(:, 1) = tx(:, 1) + err.txShift(:);
end
if ~isempty(err.rxShift)
    rx(:, 1) = rx(:, 1) + err.rxShift(:);
end
aTx = mimo.impair.tx_matrix(err, arr.nTx) * mimo.array.steering(tx, theta);
aRx = mimo.impair.rx_matrix(err, arr.nRx) * mimo.array.steering(rx, theta);
% Column-wise Kronecker product, transmitter-major: row (t - 1) nRx + r is aTx(t) aRx(r).
V = repelem(aTx, arr.nRx, 1) .* repmat(aRx, arr.nTx, 1);
end
