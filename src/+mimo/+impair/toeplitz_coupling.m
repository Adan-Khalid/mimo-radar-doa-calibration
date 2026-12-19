function C = toeplitz_coupling(n, coeffs)
%TOEPLITZ_COUPLING  Banded symmetric Toeplitz coupling matrix with a unit diagonal.
%   C = mimo.impair.toeplitz_coupling(n, coeffs) is the n x n matrix with ones on the
%   diagonal and coeffs(k) on the k-th diagonals above and below (antennas k spacings
%   apart); coefficients beyond distance n - 1 are ignored. Coupling depends only on the
%   distance between two antennas, so the matrix is symmetric (not Hermitian: the
%   coefficients are complex and appear unconjugated on both sides).
%   Theory: docs/01_theory.md, section 1.11.
c = coeffs(:);
c = c(1:min(numel(c), n - 1));
col = [1; c; zeros(n - 1 - numel(c), 1)];
% Two-argument toeplitz with the same first column and row: symmetric for complex values.
C = toeplitz(col, col.');
end
