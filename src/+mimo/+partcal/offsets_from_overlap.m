function offsets = offsets_from_overlap(X, positions, blocks)
%OFFSETS_FROM_OVERLAP  Block offsets from antennas of different blocks at the same position.
%   offsets = mimo.partcal.offsets_from_overlap(X, positions, blocks) for X (antennas x
%   snapshots, or one column), horizontal positions and the 1-based block index of every
%   antenna. Two antennas at the same horizontal position see the same steering phase (at
%   zero elevation), so sum x_u conj(x_v) over such pairs and the snapshots has the phase
%   offset(b) - offset(c), for any number of sources with a common offset. Each later block
%   is tied to the earlier block it shares most positions with (the first such block on
%   ties). Returns a column, one offset per block (sorted block order), block 1 at 0.
%   Errors (mimo:partcal:noSharedPosition) when a block shares no position with any earlier
%   block, as on the 2 x 4 line.
%   Theory: docs/01_theory.md, section 1.15.
[x, ~] = mimo.array.xz(positions);
blocks = blocks(:);
labels = unique(blocks);
offsets = zeros(numel(labels), 1);
for i = 2:numel(labels)
    uIdx = find(blocks == labels(i));
    bestJ = 0;
    bestU = [];
    bestV = [];
    for j = 1:i - 1
        vIdx = find(blocks == labels(j));
        % Pairs (u, v) at the same position, u-major as listed.
        [vv, uu] = ndgrid(vIdx, uIdx);
        same = abs(x(uu) - x(vv)) <= 1e-8 + 1e-5 * abs(x(vv));
        if any(same(:)) && nnz(same) > numel(bestU)
            bestJ = j;
            bestU = uu(same);
            bestV = vv(same);
        end
    end
    if bestJ == 0
        error('mimo:partcal:noSharedPosition', ...
            'block %d shares no position with an earlier block', labels(i));
    end
    offsets(i) = offsets(bestJ) + angle(sum(X(bestU, :) .* conj(X(bestV, :)), 'all'));
end
end
