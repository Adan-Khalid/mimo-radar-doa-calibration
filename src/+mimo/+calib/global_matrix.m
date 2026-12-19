function Phi = global_matrix(Y, A, opts)
%GLOBAL_MATRIX  Full M x M calibration matrix from pilots at known angles.
%   Phi = mimo.calib.global_matrix(Y, A) with Y (M x P) the pilot snapshots and A (M x P)
%   the ideal steering vectors at the pilot angles. With W = Phi^-1 the pilot model is
%   linear, W y_p = d_p a_p (d_p the unknown pilot amplitude), so W and d are found
%   together by linear least squares. A ridge term pulls W towards the per-antenna gain
%   solution W0 = diag(1 ./ mimo.calib.gain_phase(Y, A)): with fewer pilots than antennas it
%   keeps the smallest change from W0, with enough pilots its effect is negligible.
%   Phi = mimo.calib.global_matrix(Y, A, 'ridge', r) sets the ridge weight (default 1e-9,
%   relative to the mean pilot power). Phi is scaled so Phi(1, 1) = 1.
%   Theory: docs/01_theory.md, section 1.12.
arguments
    Y double
    A double
    opts.ridge (1, 1) double = 1e-9
end
[m, nP] = size(Y);
W0 = diag(1 ./ mimo.calib.gain_phase(Y, A));
scale = sqrt(mean(abs(Y).^2, 'all'));
lam = sqrt(opts.ridge) * scale;
% Unknowns z = [vec of W, row by row (W(i, j) at (i - 1) m + j); d]. Row (p - 1) m + i is
% sum_j W(i, j) Y(j, p) - d_p A(i, p) = 0; the last m^2 rows are the ridge lam (W - W0).
nRows = m * nP + m * m;
K = zeros(nRows, m * m + nP);
rhs = zeros(nRows, 1);
for p = 1:nP
    for i = 1:m
        r = (p - 1) * m + i;
        K(r, (i - 1) * m + (1:m)) = Y(:, p).';
        K(r, m * m + p) = -A(i, p);
    end
end
K(m * nP + 1:end, 1:m * m) = lam * eye(m * m);
W0rows = W0.';
rhs(m * nP + 1:end) = lam * W0rows(:);
z = K \ rhs;
W = reshape(z(1:m * m), m, m).';
Phi = W \ eye(m);
Phi = Phi / Phi(1, 1);
end
