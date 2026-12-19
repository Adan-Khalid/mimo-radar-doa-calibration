function Psi = esprit_rotation_pair(E1, E2, opts)
%ESPRIT_ROTATION_PAIR  Rotation Psi with E1 Psi = E2, by total or ordinary least squares.
%   Psi = mimo.doa.esprit_rotation_pair(E1, E2) solves E1 Psi = E2 (both n x k) by total
%   least squares: with V the eigenvectors of [E1 E2]^H [E1 E2] in descending order of the
%   eigenvalues, split into k x k blocks [V11 V12; V21 V22], Psi = -V12 inv(V22). Total
%   least squares suits ESPRIT because both sides are estimated from noisy data.
%   Psi = mimo.doa.esprit_rotation_pair(E1, E2, 'tls', false) uses ordinary least squares
%   (the minimum-norm solution, pinv(E1) E2).
%   Theory: docs/01_theory.md, section 1.7.
arguments
    E1 double
    E2 double
    opts.tls (1, 1) logical = true
end
k = size(E1, 2);
if ~opts.tls
    Psi = pinv(E1) * E2;
    return
end
C = [E1, E2];
V = fliplr(eig_ascending(C' * C));
V12 = V(1:k, k + 1:end);
V22 = V(k + 1:end, k + 1:end);
Psi = -V12 / V22;
end

function V = eig_ascending(R)
% Eigenvectors of a Hermitian matrix, eigenvalues in ascending order (eig does not
% guarantee an order).
[V, D] = eig((R + R') / 2);
[~, order] = sort(real(diag(D)), 'ascend');
V = V(:, order);
end
