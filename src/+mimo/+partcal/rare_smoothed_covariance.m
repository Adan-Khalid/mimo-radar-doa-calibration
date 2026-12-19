function R = rare_smoothed_covariance(X, blocks, m, opts)
%RARE_SMOOTHED_COVARIANCE  Covariance of the block-shifted sub-vectors.
%   R = mimo.partcal.rare_smoothed_covariance(X, blocks, m) is Y Y' / N for the sub-vectors
%   Y (N columns) of mimo.partcal.shifted_snapshots(X, blocks, m): (L m) x (L m) for L
%   blocks. Options:
%     'fb', true        average with the backward version J conj(R) J (default false). It
%                       keeps the block phases only when the sub-array is symmetric and the
%                       phases grow linearly with the block index (two blocks always do)
%     'positions', pos  check the blocks as mimo.partcal.shifted_snapshots does
%   Theory: docs/01_theory.md, sections 1.6 and 1.15.
arguments
    X double
    blocks double
    m (1, 1) double {mustBeInteger}
    opts.fb (1, 1) logical = false
    opts.positions double = []
end
Y = mimo.partcal.shifted_snapshots(X, blocks, m, 'positions', opts.positions);
R = Y * Y' / size(Y, 2);
if opts.fb
    J = flipud(eye(size(R, 1)));
    R = 0.5 * (R + J * conj(R) * J);
end
end
