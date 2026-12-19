function C = crb_stochastic(positions, theta, P, nSnapshots, opts)
%CRB_STOCHASTIC  Stochastic (unconditional) Cramer-Rao bound on the azimuths.
%   C = mimo.bounds.crb_stochastic(positions, theta, P, nSnapshots) is the K x K bound
%   matrix (rad^2) for Gaussian sources with covariance P (K x K) at azimuths theta (K
%   values, radians), antennas at positions (M x 1 or M x 2, half wavelengths), nSnapshots
%   snapshots and white noise of unit power:
%       CRB = sigma2 / (2 N) inv(Re[(D^H Po D) .* (P A^H R^-1 A P).']),
%   with R = A P A^H + sigma2 I and Po the projector onto the complement of the columns of
%   A. This is the right bound for many snapshots.
%   C = mimo.bounds.crb_stochastic(..., 'sigma2', s2) sets the noise power per antenna.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    positions double
    theta double
    P double
    nSnapshots (1, 1) double {mustBePositive}
    opts.sigma2 (1, 1) double = 1
end
th = theta(:).';
A = mimo.array.steering(positions, th);
D = mimo.array.steering_derivative(positions, th);
M = size(A, 1);
Po = eye(M) - A * pinv(A);
R = A * P * A' + opts.sigma2 * eye(M);
G = P * A' * (R \ (A * P));
F = real((D' * Po * D) .* G.');
C = opts.sigma2 / (2 * nSnapshots) * inv(F);
end
