function p = rare_spectrum(En, subPositions, subBlocks, theta)
%RARE_SPECTRUM  RARE spectrum 1 / lambda_min(T' En En' T / m) of a partly calibrated array.
%   p = mimo.partcal.rare_spectrum(En, subPositions, subBlocks, theta) for the noise
%   subspace En of the block-shift smoothed covariance, the sub-array's horizontal
%   positions and 1-based blocks (mimo.partcal.sub_array) and angles theta (radians).
%   Column b of T(theta) is the block-b part of the ideal steering vector (zero elsewhere),
%   so a(theta) = T(theta) h with h the unknown block phases. At a true angle
%   En' T h = 0 for that source's h, so the L x L matrix T' En En' T loses rank whatever
%   the block phases are, even when they differ between sources. Row, numel(theta).
%   Theory: docs/01_theory.md, section 1.15.
a = mimo.array.steering(subPositions, theta);
sb = subBlocks(:);
labels = unique(sb);
nB = numel(labels);
m = sum(sb == labels(1));
nA = size(a, 2);
W = zeros(size(En, 2), nB, nA);
for b = 1:nB
    W(:, b, :) = reshape(En' * (a .* (sb == labels(b))), [], 1, nA);
end
lam = zeros(1, nA);
for i = 1:nA
    G = W(:, :, i)' * W(:, :, i) / m;
    lam(i) = min(real(eig((G + G') / 2)));
end
p = 1 ./ max(lam, 1e-300);
end
