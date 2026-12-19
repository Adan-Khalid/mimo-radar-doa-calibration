function [gTx, gRx] = kron_rank_one(g, nTx, nRx)
%KRON_RANK_ONE  Nearest gTx kron gRx to a vector of virtual-antenna gains.
%   [gTx, gRx] = mimo.calib.kron_rank_one(g, nTx, nRx) arranges g (nTx * nRx, transmitter-
%   major) as the nTx x nRx matrix G(t, r) = g((t - 1) nRx + r) and keeps its rank-one part
%   s u v' (largest singular value s). Returns columns gTx = u sqrt(s) / c (first
%   transmitter at gain 1) and gRx = conj(v) sqrt(s) c, with c the first entry of
%   u sqrt(s), so kron(gTx, gRx) is the rank-one part itself.
%   Theory: docs/01_theory.md, section 1.12.
G = reshape(g, nRx, nTx).';      % plain transpose: G(t, r) = g((t - 1) nRx + r)
[U, S, V] = svd(G);
gTx = U(:, 1) * sqrt(S(1, 1));
gRx = conj(V(:, 1)) * sqrt(S(1, 1));   % first row of V', as a column
c = gTx(1);
gTx = gTx / c;
gRx = gRx * c;
end
