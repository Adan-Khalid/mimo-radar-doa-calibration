function args = sim_estimators_opts(cfg, method, nAntennas, opts)
%SIM_ESTIMATORS_OPTS  Options of one estimator in the estimator study, as name-value pairs.
%   args = sim_estimators_opts(cfg, method, nAntennas) returns the options that
%   mimo.doa.estimate passes on to the named method, from the estimator study config cfg
%   (mimo.util.config('studies/estimators')):
%     'music', 'esprit'  {'L', L}: the subarray length cfg.music_L or cfg.esprit_L, scaled
%                        to an array of nAntennas antennas, floor(L * nAntennas /
%                        cfg.n_antennas), so the configured 6 of 8 gives 3M/4 for every M
%     'sbl'              {'noiseVar', 1} (the true noise power) when cfg.sbl_noise is
%                        'known'; {} when it is 'learned', so SBL learns the noise power
%     others             {}
%   args = sim_estimators_opts(..., 'L', L) sets the subarray length of MUSIC and ESPRIT,
%   and args = sim_estimators_opts(..., 'sblNoise', 'known') or 'learned' replaces
%   cfg.sbl_noise, for the settings choice.
%   The positions are not among args: the studies pass them to every method.
arguments
    cfg (1, 1) struct
    method {mustBeTextScalar}
    nAntennas (1, 1) double {mustBeInteger, mustBePositive}
    opts.L double = []
    opts.sblNoise char = ''
end
method = char(method);
args = {};
switch method
    case {'music', 'esprit'}
        L = opts.L;
        if isempty(L)
            L = floor(cfg.([method, '_L']) * nAntennas / cfg.n_antennas);
        end
        args = {'L', L};
    case 'sbl'
        noise = opts.sblNoise;
        if isempty(noise)
            noise = char(cfg.sbl_noise);
        end
        if strcmp(noise, 'known')
            args = {'noiseVar', 1};
        end
end
end
