function out = split_phases(g, opts)
%SPLIT_PHASES  Transmitter offset and receiver phases from per-channel gains (two transmitters).
%   out = mimo.real.split_phases(g) for per-channel gains g (2 nRx values, transmitter-major)
%   returns a struct:
%     d         angle(g(TX2, r) / g(TX1, r)) for every receiver r (a row); all equal when
%               the errors have the transmit kron receive form
%     txOffset  their circular mean: the phase of the second transmitter
%     rxPhase   phase of every receiver relative to receiver 1 (a row), from the two blocks
%               combined (unit magnitudes) after the transmitter offset is removed
%   Options: 'nTx' (must be 2), 'nRx' (4).
%   Theory: docs/01_theory.md, sections 1.11 and 1.16.
arguments
    g double
    opts.nTx (1, 1) double = 2
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
if opts.nTx ~= 2
    error('mimo:real:twoTransmitters', 'written for two transmitters');
end
G = reshape(g, opts.nRx, opts.nTx).';
d = angle(G(2, :) ./ G(1, :));
txOffset = angle(mean(exp(1j * d)));
rx = G(1, :) ./ abs(G(1, :)) + G(2, :) ./ abs(G(2, :)) * exp(-1j * txOffset);
out = struct('d', d, 'txOffset', txOffset, 'rxPhase', angle(rx .* conj(rx(1))));
end
