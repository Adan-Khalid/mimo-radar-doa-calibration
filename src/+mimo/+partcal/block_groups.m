function groups = block_groups(blocks)
%BLOCK_GROUPS  Antenna indices of every block, in sorted block order.
%   groups = mimo.partcal.block_groups(blocks) for the 1-based block index of every antenna
%   returns a column cell array; groups{i} holds the indices (column, ascending) of the
%   antennas of the i-th block label.
%   Theory: docs/01_theory.md, section 1.15.
labels = unique(blocks(:));
groups = cell(numel(labels), 1);
for i = 1:numel(labels)
    groups{i} = find(blocks(:) == labels(i));
end
end
