function [offsets, theta] = offsets_from_peak(X, positions, blocks, opts)
%OFFSETS_FROM_PEAK  One-source maximum-likelihood block offsets and the angle they are read at.
%   [offsets, theta] = mimo.partcal.offsets_from_peak(X, positions, blocks) for X (antennas
%   x snapshots, or one column), horizontal positions (units of half a wavelength) and the
%   1-based block index of every antenna. The joint maximum of the full-array beam over
%   angle and offsets is at theta, the peak of mimo.partcal.magnitude_sum (searched on a
%   0.25 degree grid over +-90 degrees, refined between grid points); the offsets are then
%   offsets(b) = angle(sum_n b_b(theta, n) conj(b_1(theta, n))), so block 1 has offset 0.
%   offsets is a column, one value per block (sorted block order); theta in radians.
%   [offsets, theta] = mimo.partcal.offsets_from_peak(..., 'grid', g) searches the angles g.
%   For one source the full-array beam of the corrected data peaks at the same theta: these
%   offsets give no better angle than the estimate they start from.
%   Theory: docs/01_theory.md, section 1.15.
arguments
    X double
    positions double
    blocks double
    opts.grid double = []
end
grid = opts.grid;
if isempty(grid)
    grid = mimo.doa.grid_rad('stepDeg', 0.25, 'limitDeg', 90);
end
p = mimo.partcal.magnitude_sum(X, positions, blocks, grid);
f = @(t) mimo.partcal.magnitude_sum(X, positions, blocks, t);
peak = mimo.doa.find_peaks(grid, p, 1, 'refine', f);
if isempty(peak)
    [~, i] = max(p);
    theta = grid(i);
else
    theta = peak(1);
end
Bm = mimo.partcal.block_beams(X, positions, blocks, theta);
Bm = reshape(Bm, size(Bm, 1), size(Bm, 3));             % blocks x snapshots
offsets = angle(sum(Bm .* conj(Bm(1, :)), 2));
end
