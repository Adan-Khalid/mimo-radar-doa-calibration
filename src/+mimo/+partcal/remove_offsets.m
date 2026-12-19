function X = remove_offsets(X, blocks, offsets)
%REMOVE_OFFSETS  Undo the phase offset of every block of antennas.
%   X = mimo.partcal.remove_offsets(X, blocks, offsets) multiplies the rows of X (antennas
%   x snapshots, or one column) by conj(mimo.partcal.block_phasor(blocks, offsets)); blocks
%   are 1-based.
%   Theory: docs/01_theory.md, section 1.15.
X = X .* conj(mimo.partcal.block_phasor(blocks, offsets));
end
