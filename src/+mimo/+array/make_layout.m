function arr = make_layout(name, tx, rx)
%MAKE_LAYOUT  Layout struct from transmitter and receiver positions.
%   arr = mimo.array.make_layout(name, tx, rx), with tx (nTx x 2) and rx (nRx x 2)
%   positions [x z] in units of half a wavelength (an n x 1 input means z = 0).
%   Fields as described in mimo.array.load_layout.
tx = as_xz(tx);
rx = as_xz(rx);
nTx = size(tx, 1);
nRx = size(rx, 1);
[r, t] = ndgrid(1:nRx, 1:nTx);
arr = struct();
arr.name = char(name);
arr.tx = tx;
arr.rx = rx;
arr.nTx = nTx;
arr.nRx = nRx;
arr.nVirtual = nTx * nRx;
arr.txOf = t(:);
arr.rxOf = r(:);
arr.virtual = tx(arr.txOf, :) + rx(arr.rxOf, :);
end

function p = as_xz(p)
p = double(p);
if isvector(p) && size(p, 2) ~= 2
    p = [p(:), zeros(numel(p), 1)];
end
if size(p, 2) ~= 2
    error('mimo:array:badPositions', 'positions must be n x 2 [x z]');
end
end
