function Psi = esprit_rotation(Es, opts)
%ESPRIT_ROTATION  Rotation between the first and the last L - 1 rows of a signal subspace.
%   Psi = mimo.doa.esprit_rotation(Es) solves Es(1:end - 1, :) Psi = Es(2:end, :) by total
%   least squares (mimo.doa.esprit_rotation_pair). On a half-wavelength line the
%   eigenvalues of Psi are exp(j pi sin(theta_k)).
%   Psi = mimo.doa.esprit_rotation(Es, 'tls', false) uses ordinary least squares.
%   Theory: docs/01_theory.md, section 1.7.
arguments
    Es double
    opts.tls (1, 1) logical = true
end
Psi = mimo.doa.esprit_rotation_pair(Es(1:end - 1, :), Es(2:end, :), 'tls', opts.tls);
end
