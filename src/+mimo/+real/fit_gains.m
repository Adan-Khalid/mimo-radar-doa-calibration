function g = fit_gains(Y, theta, positions, structured, opts)
%FIT_GAINS  Gain and phase of every virtual channel from pilots at labelled angles.
%   g = mimo.real.fit_gains(Y, theta, positions, structured) for pilot snapshots Y
%   (virtual antennas x n) at labelled azimuths theta (radians): every pilot is first
%   scaled to unit norm, so strong reflectors do not dominate, then
%     structured = false   one gain per virtual channel (mimo.calib.gain_phase)
%     structured = true    transmit gains kron receive gains
%                          (mimo.calib.gain_phase_structured)
%   against the ideal steering vectors mimo.array.steering(positions, theta). g is a column,
%   normalised as the mimo.calib functions do (first channel 1). Calibrated data: X ./ g.
%   Options: 'nTx' (2), 'nRx' (4), used by the structured fit.
%   Theory: docs/01_theory.md, sections 1.12 and 1.16.
arguments
    Y double
    theta double
    positions double
    structured (1, 1) logical
    opts.nTx (1, 1) double {mustBeInteger, mustBePositive} = 2
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
Yn = Y ./ vecnorm(Y, 2, 1);
A = mimo.array.steering(positions, theta);
if structured
    g = mimo.calib.gain_phase_structured(Yn, A, opts.nTx, opts.nRx);
else
    g = mimo.calib.gain_phase(Yn, A);
end
g = g(:);
end
