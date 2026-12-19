function v = crb_single_source_ula(nAntennas, theta, snr, opts)
%CRB_SINGLE_SOURCE_ULA  Closed-form bound for one source on a half-wavelength line.
%   v = mimo.bounds.crb_single_source_ula(nAntennas, theta, snr) is the bound on the
%   variance of the azimuth (rad^2),
%       v = 6 / (N snr pi^2 cos^2(theta) M (M^2 - 1)),
%   for M = nAntennas antennas, azimuth theta (radians), snr = |s|^2 / sigma2 (linear, per
%   antenna and per snapshot) and N = 1 snapshot. Inputs may be arrays of compatible
%   sizes; the result is elementwise.
%   v = mimo.bounds.crb_single_source_ula(..., 'nSnapshots', N) sets the snapshots.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    nAntennas double
    theta double
    snr double
    opts.nSnapshots double = 1
end
m = nAntennas;
v = 6 ./ (opts.nSnapshots .* snr .* pi^2 .* cos(theta).^2 .* m .* (m.^2 - 1));
end
