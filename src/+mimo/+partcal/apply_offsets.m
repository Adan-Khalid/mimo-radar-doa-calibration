function X = apply_offsets(X, blocks, offsets)
%APPLY_OFFSETS  Give every block of antennas its phase offset.
%   X = mimo.partcal.apply_offsets(X, blocks, offsets) multiplies the rows of X (antennas x
%   snapshots, or one column) by mimo.partcal.block_phasor(blocks, offsets); blocks are
%   1-based.
%   Theory: docs/01_theory.md, section 1.15.
X = X .* mimo.partcal.block_phasor(blocks, offsets);
end
