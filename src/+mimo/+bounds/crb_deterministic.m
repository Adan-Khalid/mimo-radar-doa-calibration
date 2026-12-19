function C = crb_deterministic(positions, theta, S, opts)
%CRB_DETERMINISTIC  Deterministic (conditional) Cramer-Rao bound on the azimuths.
%   C = mimo.bounds.crb_deterministic(positions, theta, S) is the K x K bound matrix (rad^2)
%   for the azimuths theta (K values, radians) of K sources with fixed but unknown
%   waveforms S (K x N; for one source any vector of N values) seen by antennas at
%   positions (M x 1 or M x 2, half wavelengths) in white noise of unit power:
%       CRB = sigma2 / (2 N) inv(Re[(D^H P D) .* Ps.']),
%   with D the azimuth derivatives of the steering vectors, P the projector onto the
%   complement of the columns of A and Ps = S S^H / N. This is the right bound for a
%   single snapshot.
%   C = mimo.bounds.crb_deterministic(..., 'sigma2', s2) sets the noise power per antenna.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    positions double
    theta double
    S double
    opts.sigma2 (1, 1) double = 1
end
th = theta(:).';
if isscalar(th)
    S = reshape(S, 1, []);
end
A = mimo.array.steering(positions, th);
D = mimo.array.steering_derivative(positions, th);
P = eye(size(A, 1)) - A * pinv(A);
n = size(S, 2);
Ps = S * S' / n;
% Plain transpose of Ps (not the conjugate one), as in the bound.
F = real((D' * P * D) .* Ps.');
C = opts.sigma2 / (2 * n) * inv(F);
end
