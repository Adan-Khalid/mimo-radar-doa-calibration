function psi = block_phase(X, theta, shift, opts)
%BLOCK_PHASE  Residual phase of the second transmitter's block against the first, per snapshot.
%   psi = mimo.real.block_phase(X, theta, shift) for snapshots X (virtual antennas x n,
%   transmitter-major) at labelled azimuths theta (radians, n values):
%       psi = angle( sum_r X(nRx + r, :) conj(X(r, :)) exp(-j pi shift sin(theta)) ),
%   a row of n phases. shift is the assumed horizontal distance between the two
%   transmitters in half wavelengths; its geometric phase is removed with the label angle.
%   With no errors psi is zero; a fixed transmitter offset makes it constant; the TDM
%   motion phase makes it grow with radial speed. Receiver gains cancel in the sum.
%   Option 'nRx' (default 4).
%   Theory: docs/01_theory.md, sections 1.3 and 1.16.
arguments
    X double
    theta double
    shift (1, 1) double
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
n = opts.nRx;
z = sum(X(n + 1:2 * n, :) .* conj(X(1:n, :)), 1);
psi = angle(z .* exp(-1j * pi * shift * sin(theta(:).')));
end
