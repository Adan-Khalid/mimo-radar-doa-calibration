function p = music_spectrum(En, theta)
%MUSIC_SPECTRUM  MUSIC pseudo-spectrum 1 / |En^H a(theta)|^2 on a half-wavelength line.
%   p = mimo.doa.music_spectrum(En, theta) uses the noise subspace En (L x (L - k)) of an
%   L-antenna line at 0, 1, ..., L - 1 and returns a row with one value per angle theta
%   (radians). The denominator is floored at 1e-300.
%   Theory: docs/01_theory.md, section 1.6.
a = mimo.array.steering(mimo.array.ula(size(En, 1)), theta);
p = 1 ./ max(sum(abs(En' * a).^2, 1), 1e-300, 'includenan');
end
