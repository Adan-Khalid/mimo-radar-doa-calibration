function B = fourier_basis(theta, order, period)
%FOURIER_BASIS  Fourier modes exp(1j 2 pi n theta / T), n = -order, ..., order.
%   B = mimo.calib.fourier_basis(theta, order, period) is numel(theta) x (2 order + 1), row
%   i for angle theta(i) (radians), column order + 1 + n for mode n, period T in radians.
%   Theory: docs/01_theory.md, section 1.14.
B = exp(2j * pi * theta(:) * (-order:order) / period);
end
