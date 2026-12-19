function V = virtual_response(arr, theta, b)
%VIRTUAL_RESPONSE  Two-way response of a MIMO virtual array behind a bumper.
%   V = mimo.bumper.virtual_response(arr, theta, b) for a layout struct arr
%   (mimo.array.load_layout), angles theta (radians) and a bumper struct b
%   (mimo.bumper.load_bumper) returns nVirtual x numel(theta). The transmitted wave crosses
%   the bumper on the way out and the echo on the way back, so virtual antenna (t, r) sees
%   the transmitter's one-way factor times the receiver's: each column is the transmit
%   response kron the receive response (transmitter-major), both from
%   mimo.bumper.response with one common centre, the mean of all physical x positions.
%   Theory: docs/01_theory.md, section 1.13.
centre = mean([arr.tx(:, 1); arr.rx(:, 1)]);
rTx = mimo.bumper.response(arr.tx, theta, b, centre);
rRx = mimo.bumper.response(arr.rx, theta, b, centre);
V = repelem(rTx, arr.nRx, 1) .* repmat(rRx, arr.nTx, 1);
end
