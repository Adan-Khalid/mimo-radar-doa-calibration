function Bm = block_beams(X, positions, blocks, theta)
%BLOCK_BEAMS  Beam of every block of antennas on its own.
%   Bm = mimo.partcal.block_beams(X, positions, blocks, theta) returns
%   nBlocks x numel(theta) x snapshots, Bm(b, i, n) = a_b(theta_i)' * x_b(n): the ideal
%   steering vector of block b (its antennas only, horizontal positions only) applied to
%   that block's samples of snapshot n. X is antennas x snapshots (or one column), blocks
%   the 1-based block index of every antenna; blocks are taken in sorted order.
%   Theory: docs/01_theory.md, section 1.15.
[x, ~] = mimo.array.xz(positions);
A = mimo.array.steering(x, theta);
labels = unique(blocks(:));
Bm = zeros(numel(labels), size(A, 2), size(X, 2));
for i = 1:numel(labels)
    sel = blocks(:) == labels(i);
    Bm(i, :, :) = reshape(A(sel, :)' * X(sel, :), 1, size(A, 2), size(X, 2));
end
end
