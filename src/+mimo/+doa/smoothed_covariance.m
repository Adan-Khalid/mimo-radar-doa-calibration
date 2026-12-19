function R = smoothed_covariance(X, opts)
%SMOOTHED_COVARIANCE  Spatially smoothed, forward-backward averaged covariance.
%   R = mimo.doa.smoothed_covariance(X) splits the M antennas of a uniform
%   half-wavelength line (X is antennas x N snapshots) into the M - L + 1 overlapping
%   subarrays of length L, averages their sample covariances (spatial smoothing) and
%   averages the result with its flipped conjugate J R* J, J the exchange matrix
%   (forward-backward). R is L x L. This restores the rank of the source covariance for
%   coherent sources and for a single snapshot, at the cost of aperture.
%   Options: 'L' subarray length, 1 to M (default M, no smoothing); 'fb' (true) for the
%   forward-backward average.
%   Theory: docs/01_theory.md, section 1.6.
arguments
    X double
    opts.L double {mustBeInteger} = []
    opts.fb (1, 1) logical = true
end
[m, n] = size(X);
L = opts.L;
if isempty(L)
    L = m;
end
if ~(L >= 1 && L <= m)
    error('mimo:doa:badSubarray', 'subarray length %d must be between 1 and %d', L, m);
end
R = zeros(L);
for s = 1:m - L + 1
    Y = X(s:s + L - 1, :);
    R = R + Y * Y';
end
R = R / ((m - L + 1) * n);
if opts.fb
    J = flip(eye(L), 1);
    R = 0.5 * (R + J * conj(R) * J);
end
end
