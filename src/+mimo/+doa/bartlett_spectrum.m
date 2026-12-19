function p = bartlett_spectrum(X, manifold, theta)
%BARTLETT_SPECTRUM  Bartlett beamformer spectrum a^H R a / |a|^4 at the given angles.
%   p = mimo.doa.bartlett_spectrum(X, manifold, theta) uses the sample covariance
%   R = X X^H / N of the snapshots X (antennas x N) and the steering vectors
%   A = manifold(theta), and returns a row with one value per angle. The division by
%   |a|^4 keeps the scale right for a calibrated manifold whose gain varies with angle.
%   Theory: docs/01_theory.md, section 1.5.
A = manifold(theta);
R = X * X' / size(X, 2);
nrm = sum(abs(A).^2, 1);
p = real(sum(conj(A) .* (R * A), 1)) ./ nrm.^2;
end
