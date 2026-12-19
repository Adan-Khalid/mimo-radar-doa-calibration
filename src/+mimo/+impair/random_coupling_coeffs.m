function c = random_coupling_coeffs(rs, levelsDb)
%RANDOM_COUPLING_COEFFS  Coupling coefficients of given magnitudes and random phases.
%   c = mimo.impair.random_coupling_coeffs(rs, levelsDb) returns one coefficient per level
%   (column): magnitude 10^(level / 20), phase uniform in [0, 2 pi), drawn from the
%   RandStream rs. levelsDb(k) is the coupling at a distance of k antenna spacings.
%   Theory: docs/01_theory.md, section 1.11.
lv = levelsDb(:);
c = 10.^(lv / 20) .* exp(2j * pi * rand(rs, numel(lv), 1));
end
