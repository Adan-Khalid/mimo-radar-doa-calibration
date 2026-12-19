function Y = shifted_snapshots(X, blocks, m, opts)
%SHIFTED_SNAPSHOTS  Sub-vectors with the same shift in every block (block-preserving smoothing).
%   Y = mimo.partcal.shifted_snapshots(X, blocks, m) for X (antennas x snapshots, or one
%   column) and the 1-based block index of every antenna. For every shift p = 0, ..., n - m
%   (n antennas per block) it stacks antennas p + 1, ..., p + m of every block (blocks in
%   sorted order, antennas in index order); the shift multiplies each source by
%   exp(1j pi p sin(theta)) in all blocks alike, so the block phases survive and the
%   sources decorrelate. Returns (L m) x ((n - m + 1) snapshots), L blocks, shift-major.
%   Y = mimo.partcal.shifted_snapshots(..., 'positions', pos) also checks that every block
%   is a half-wavelength line in index order.
%   Requires blocks of equal size n and 2 <= m <= n (error mimo:partcal:badBlocks).
%   Theory: docs/01_theory.md, section 1.15.
arguments
    X double
    blocks double
    m (1, 1) double {mustBeInteger}
    opts.positions double = []
end
groups = mimo.partcal.block_groups(blocks);
n = check_blocks(opts.positions, groups, m);
nB = numel(groups);
Y = zeros(nB * m, (n - m + 1) * size(X, 2));
for p = 0:n - m
    cols = p * size(X, 2) + (1:size(X, 2));
    for b = 1:nB
        g = groups{b};
        Y((b - 1) * m + (1:m), cols) = X(g(p + 1:p + m), :);
    end
end
end

function n = check_blocks(positions, groups, m)
% Equal block sizes, 2 <= m <= n, and (with positions) unit spacing inside every block.
n = numel(groups{1});
if any(cellfun(@numel, groups) ~= n)
    error('mimo:partcal:badBlocks', 'every block needs the same number of antennas');
end
if m < 2 || m > n
    error('mimo:partcal:badBlocks', 'sub-array length m = %d must be between 2 and %d', m, n);
end
if ~isempty(positions)
    [x, ~] = mimo.array.xz(positions);
    for b = 1:numel(groups)
        step = diff(x(groups{b}));
        if any(abs(step - 1) > 1e-8 + 1e-5)
            error('mimo:partcal:badBlocks', ...
                'every block must be a half-wavelength line, in order');
        end
    end
end
end
