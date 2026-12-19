function [subPositions, subBlocks] = sub_array(positions, blocks, m)
%SUB_ARRAY  Positions and blocks of the sub-array of block-preserving smoothing.
%   [subPositions, subBlocks] = mimo.partcal.sub_array(positions, blocks, m) returns the
%   horizontal positions and 1-based block indices (columns) of the first m antennas of
%   every block, blocks in sorted order: the array whose covariance
%   mimo.partcal.rare_smoothed_covariance estimates.
%   Theory: docs/01_theory.md, section 1.15.
groups = mimo.partcal.block_groups(blocks);
idx = cell2mat(cellfun(@(g) g(1:m), groups, 'UniformOutput', false));
[x, ~] = mimo.array.xz(positions);
subPositions = x(idx);
subBlocks = blocks(idx);
subBlocks = subBlocks(:);
end
