function chain = fit_chain(name, X, theta, dopplerCycles, positions)
%FIT_CHAIN  Fit one candidate calibration chain on pilots at labelled angles.
%   chain = mimo.real.fit_chain(name, X, theta, dopplerCycles, positions) for a chain name
%   of mimo.real.chain_candidates, pilot snapshots X (virtual antennas x n), labelled
%   azimuths theta (radians), measured Doppler (cycles per loop) and the virtual antenna
%   positions:
%     1. the TDM correction is switched on when the candidate has it
%     2. gains (structured or per channel) are fitted to the corrected pilots
%        (mimo.real.fit_gains)
%     3. an angle scale is fitted to the angle-FFT estimates of the corrected pilots
%        (mimo.real.fft_angles, mimo.real.fit_angle_scale)
%   chain is a struct as from mimo.real.make_chain.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    name {mustBeTextScalar}
    X double
    theta double
    dopplerCycles double
    positions double
end
C = mimo.real.chain_candidates();
i = find(strcmp(C.name, char(name)), 1);
if isempty(i)
    error('mimo:real:unknownChain', 'unknown chain ''%s'', choose from: %s', char(name), ...
        strjoin(C.name.', ', '));
end
chain = mimo.real.make_chain(name, 'tdm', C.tdm(i));
if ~isempty(C.gains{i})
    Y = mimo.real.apply_chain(chain, X, dopplerCycles);
    g = mimo.real.fit_gains(Y, theta, positions, strcmp(C.gains{i}, 'structured'));
    chain.gainsRe = real(g);
    chain.gainsIm = imag(g);
end
if C.scale(i)
    est = mimo.real.fft_angles(mimo.real.apply_chain(chain, X, dopplerCycles), positions);
    chain.angleScale = mimo.real.fit_angle_scale(est, theta);
end
end
