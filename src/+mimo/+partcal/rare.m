function res = rare(X, k, opts)
%RARE  Rank-reduction direction finding for a virtual array with unknown block phases.
%   res = mimo.partcal.rare(X, k, 'positions', pos, 'blocks', blocks) estimates k angles
%   from X (antennas x snapshots, or one snapshot) of a virtual array whose transmitter
%   blocks carry unknown phases: pos are the horizontal positions (units of half a
%   wavelength; M x 2 positions use their first column) and blocks the 1-based block index
%   of every antenna. Every block must be a half-wavelength line of the same length.
%   Steps: the block-shift smoothed covariance (mimo.partcal.rare_smoothed_covariance), its
%   noise subspace (all but the k largest eigenvalues), and the peaks of
%   mimo.partcal.rare_spectrum on the grid, refined between grid points.
%   Options:
%     m        antennas per block in the shifted sub-arrays (default 3); one snapshot
%              allows k <= n - m + 1 shifts, and the noise subspace needs at least as many
%              vectors as blocks
%     fb       forward-backward averaging (default false), see
%              mimo.partcal.rare_smoothed_covariance
%     grid     search angles, radians (default: 0.25 degree steps over +-90 degrees)
%     refine   refine every peak between grid points (default true)
%   Returns a struct: angles (1 x k at most, ascending, radians), grid, spectrum, and info
%   with m and the number of blocks.
%   Theory: docs/01_theory.md, section 1.15.
arguments
    X double
    k (1, 1) double {mustBeInteger, mustBePositive}
    opts.positions double = []
    opts.blocks double = []
    opts.m (1, 1) double {mustBeInteger} = 3
    opts.fb (1, 1) logical = false
    opts.grid double = []
    opts.refine (1, 1) logical = true
end
if isempty(opts.positions) || isempty(opts.blocks)
    error('mimo:partcal:needBlocks', ...
        'RARE needs the antenna positions and their block indices');
end
R = mimo.partcal.rare_smoothed_covariance(X, opts.blocks, opts.m, 'fb', opts.fb, ...
    'positions', opts.positions);
[subPos, subBlocks] = mimo.partcal.sub_array(opts.positions, opts.blocks, opts.m);
nBlocks = numel(unique(subBlocks));
if size(R, 1) - k < nBlocks
    error('mimo:partcal:tooManySources', ...
        'RARE needs at least as many noise eigenvectors as blocks');
end
En = mimo.doa.noise_subspace(R, k);
grid = opts.grid;
if isempty(grid)
    grid = mimo.doa.grid_rad('stepDeg', 0.25, 'limitDeg', 90);
end
grid = grid(:).';
p = mimo.partcal.rare_spectrum(En, subPos, subBlocks, grid);
if opts.refine
    f = @(t) mimo.partcal.rare_spectrum(En, subPos, subBlocks, t);
else
    f = [];
end
res = struct();
res.angles = mimo.doa.find_peaks(grid, p, k, 'refine', f);
res.grid = grid;
res.spectrum = p;
res.info = struct('m', opts.m, 'blocks', nBlocks);
end
