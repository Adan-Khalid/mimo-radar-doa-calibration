function chain = make_chain(name, opts)
%MAKE_CHAIN  A calibration chain for the recordings, as a struct.
%   chain = mimo.real.make_chain(name) is the chain that changes nothing;
%   chain = mimo.real.make_chain(name, 'tdm', true, 'gainsRe', ..., 'gainsIm', ...,
%   'angleScale', s) sets its steps. Fields:
%     name               text
%     tdm, tdmSign       undo the TDM motion phase from the measured Doppler
%                        (mimo.real.tdm_phasor with sign tdmSign) before the estimator
%     gainsRe, gainsIm   real and imaginary parts of one gain per virtual channel
%                        (columns; empty for none); calibrated data X ./ (gainsRe + j gainsIm)
%     angleScale         angle scale applied after any estimator (mimo.real.scale_angles,
%                        1 for none)
%   The gains are stored as two real columns so the chain can be written to JSON.
%   mimo.real.apply_chain applies the steps before the estimator, mimo.real.map_angles
%   the angle scale after it.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    name {mustBeTextScalar}
    opts.tdm (1, 1) logical = false
    opts.tdmSign (1, 1) double = 1
    opts.gainsRe double = []
    opts.gainsIm double = []
    opts.angleScale (1, 1) double = 1
end
chain = struct('name', char(name), 'tdm', opts.tdm, 'tdmSign', opts.tdmSign, ...
    'gainsRe', opts.gainsRe(:), 'gainsIm', opts.gainsIm(:), 'angleScale', opts.angleScale);
end
