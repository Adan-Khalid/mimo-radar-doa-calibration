function A = steering(positions, theta, phi)
%STEERING  Steering vectors of an array, one column per direction.
%   A = mimo.array.steering(positions, theta) with positions M x 1 (x only) or M x 2
%   ([x z]) in units of half a wavelength and azimuths theta in radians (any shape;
%   used as a row) returns the M x numel(theta) matrix
%       A(m, i) = exp(1j * pi * (x_m sin(theta_i) cos(phi_i) + z_m sin(phi_i))).
%   A = mimo.array.steering(positions, theta, phi) adds elevation phi (radians, a scalar
%   or the same size as theta).
%   Theory: docs/01_theory.md, section 1.2.
arguments
    positions double
    theta double
    phi double = 0
end
[x, z] = mimo.array.xz(positions);
th = theta(:).';
ph = phi(:).';
if isscalar(ph)
    ph = repmat(ph, size(th));
end
A = exp(1j * pi * (x * (sin(th) .* cos(ph)) + z * sin(ph)));
end
