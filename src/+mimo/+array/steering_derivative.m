function D = steering_derivative(positions, theta, phi)
%STEERING_DERIVATIVE  Derivative of the steering vectors with respect to azimuth.
%   D = mimo.array.steering_derivative(positions, theta, phi) returns dA/dtheta, the same
%   size as mimo.array.steering(positions, theta, phi).
arguments
    positions double
    theta double
    phi double = 0
end
[x, ~] = mimo.array.xz(positions);
th = theta(:).';
ph = phi(:).';
if isscalar(ph)
    ph = repmat(ph, size(th));
end
A = mimo.array.steering(positions, th, ph);
D = 1j * pi * (x * (cos(th) .* cos(ph))) .* A;
end
