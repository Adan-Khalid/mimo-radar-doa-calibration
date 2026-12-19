function En = noise_subspace(R, k)
%NOISE_SUBSPACE  Noise subspace of a covariance matrix for k sources.
%   En = mimo.doa.noise_subspace(R, k) returns the eigenvectors (columns) of the Hermitian
%   matrix R that belong to its M - k smallest eigenvalues, in ascending order of the
%   eigenvalues (M = size(R, 1)).
%   Theory: docs/01_theory.md, section 1.6.
V = eig_ascending(R);
En = V(:, 1:size(R, 1) - k);
end

function V = eig_ascending(R)
% Eigenvectors of a Hermitian matrix, eigenvalues in ascending order. Averaging with the
% conjugate transpose makes R exactly Hermitian, so eig returns real eigenvalues; the
% order eig returns is not guaranteed, so it is sorted here.
[V, D] = eig((R + R') / 2);
[~, order] = sort(real(diag(D)), 'ascend');
V = V(:, order);
end
