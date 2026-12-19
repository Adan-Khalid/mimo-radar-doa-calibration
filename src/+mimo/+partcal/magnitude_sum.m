function p = magnitude_sum(X, positions, blocks, theta)
%MAGNITUDE_SUM  One-source likelihood in angle with unknown block offsets.
%   p = mimo.partcal.magnitude_sum(X, positions, blocks, theta) is the row
%   sum over snapshots of (sum_b |b_b(theta)|)^2, with b_b the block beams
%   (mimo.partcal.block_beams): the full-array beam after the best offsets, because
%   |sum_b exp(-1j phi_b) b_b|^2 <= (sum_b |b_b|)^2 with equality for the right phases.
%   Theory: docs/01_theory.md, section 1.15.
Bm = mimo.partcal.block_beams(X, positions, blocks, theta);
p = sum(sum(abs(Bm), 1).^2, 3);
end
