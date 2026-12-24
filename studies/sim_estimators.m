function files = sim_estimators(mode, outRoot, part, action)
%SIM_ESTIMATORS  Five estimators against the Cramer-Rao bound on a uniform line.
%   files = sim_estimators(mode, outRoot, part) runs one part of the estimator study on a
%   half-wavelength line of cfg.n_antennas antennas (configs/studies/estimators.json),
%   writes its table under outRoot/sim and returns the table's path (a 1 x 1 cell).
%   files = sim_estimators(mode, outRoot, part, 'list') only returns the path.
%   mode 'full' runs the trials of the config with 1000 bootstrap resamples; 'quick' runs
%   a tenth of the trials (at least 10, trials_for) with 200 resamples, at every point.
%
%   Parts:
%     'settings_choice'    MUSIC and ESPRIT with every subarray length of the config, and
%                          SBL with the noise power known (1) or learned: two sources at
%                          each configured separation around a centre drawn uniformly in
%                          +-20 deg, one snapshot (sim/settings_choice.csv)
%     'rmse_vs_snr'        every method, two sources at the configured angles shifted by
%                          one common offset per trial, uniform in +-jitter_deg (so the
%                          truth never sits on a grid point), against SNR, for each
%                          configured number of snapshots (sim/rmse_vs_snr.csv)
%     'rmse_vs_snapshots'  the same against the number of snapshots at one SNR
%                          (sim/rmse_vs_snapshots.csv)
%     'resolution'         two sources against separation, centre uniform in
%                          +-centre_range_deg: one snapshot at each SNR ('single'), and a
%                          fully coherent pair with several snapshots ('coherent')
%                          (sim/resolution.csv)
%     'resolution_vs_phase'  two constant-modulus sources a fixed separation apart, centre
%                          uniform in +-centre_range_deg, one snapshot, against the phase
%                          difference of their echoes at the centre of the array (a common
%                          phase drawn per trial) (sim/resolution_vs_phase.csv)
%
%   One uncorrelated snapshot carries constant-modulus waveforms with random phases, more
%   snapshots or a coherent pair circular Gaussian waveforms (mimo.signal.snapshots), in
%   unit-power noise. MUSIC and ESPRIT use the configured subarray length and SBL handles
%   the noise power as configured (sim_estimators_opts); every method gets the antenna
%   positions and the true number of sources.
%
%   Each row is one point and one method, after the columns that name the point:
%   method, trials, rmse_deg with its 95 % percentile bootstrap interval (rmse_lo,
%   rmse_hi; trials resampled), median_abs_deg, failed_trials (trials in which some
%   source got no estimate), p_resolved with its Wilson interval (p_lo, p_hi), and
%   crb_deg: the deterministic bound for one snapshot and the stochastic one for more,
%   as the square root of the mean over trials of the mean bound variance of the two
%   sources, in degrees; NaN for the settings choice and the coherent pair, which have
%   none. Errors pair sorted estimates with sorted true angles (mimo.eval.matched_errors).
%
%   Every sweep point is one job, a struct with all the point needs; the jobs of a part
%   run through mimo.util.run_points (on background threads when run_all allows it) and
%   the table is written once, here, when all are done. Trial t of a point draws from
%   trial_stream(pointSeed, t) only, so a point gives the same numbers wherever and in
%   whatever order it runs. Point seeds: cfg.seed plus 100 + separation (settings choice,
%   shared by all settings at one separation), 1000 * snapshots + i with i the index of
%   the SNR from 0 (SNR sweep), 5000 + snapshots (snapshot sweep), 7000 + 100 * SNR +
%   separation (single snapshot), 90000 + separation (coherent pair) and 95000 + phase
%   in degrees (phase part); within every
%   part but the settings choice no two points share a seed, which the study checks.
%   The bootstrap of a point draws from one stream of its own, shared by its methods in
%   turn.
%   Theory: docs/01_theory.md, sections 1.4 to 1.10.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
parts = {'settings_choice', 'rmse_vs_snr', 'rmse_vs_snapshots', 'resolution', ...
    'resolution_vs_phase'};
part = char(part);
if ~any(strcmp(part, parts))
    error('sim_estimators:unknownPart', 'unknown part ''%s'', choose from: %s', part, ...
        strjoin(parts, ', '));
end
[listOnly, files] = list_or_run(char(outRoot), 'sim', [part, '.csv'], char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/estimators');
ctx = struct('cfg', cfg, 'mode', char(mode), 'pos', mimo.array.ula(cfg.n_antennas), ...
    'nBoot', 1000);
if strcmp(ctx.mode, 'quick')
    ctx.nBoot = 200;
end
t0 = tic;
switch part
    case 'settings_choice'
        jobs = settings_jobs(ctx);
    case 'rmse_vs_snr'
        jobs = snr_jobs(ctx);
    case 'rmse_vs_snapshots'
        jobs = snapshot_jobs(ctx);
    case 'resolution_vs_phase'
        jobs = phase_jobs(ctx);
    otherwise
        jobs = resolution_jobs(ctx);
end
if ~strcmp(part, 'settings_choice')
    check_seeds(jobs, part);
end
out = mimo.util.run_points(@point_rows, jobs, 'label', ['sim_estimators:', part]);
T = vertcat(out{:});
mimo.report.write_table(T, files{1});
fprintf('sim_estimators:%s: %d rows written to sim/%s.csv in %.1f s\n', part, height(T), ...
    part, toc(t0));
end

function jobs = settings_jobs(ctx)
% Subarray length of MUSIC and ESPRIT, and the noise handling of SBL, chosen on
% simulation before any comparison. All settings at one separation share the seed, so
% they meet the same trials.
cfg = ctx.cfg;
sc = cfg.settings_choice;
trials = trials_for(ctx.mode, sc.trials);
centreRangeDeg = 20;
jobs = {};
for sep = sc.separations_deg(:).'
    seed = cfg.seed + 100 + sep;
    for L = sc.subarray_lengths(:).'
        for name = {'music', 'esprit'}
            opts = sim_estimators_opts(cfg, name{1}, cfg.n_antennas, 'L', L);
            job = pair_job(new_job(ctx, seed, name, {opts}, 1, sc.snr_db, trials), sep, ...
                centreRangeDeg);
            job.keys = {'setting', 'subarray_length', 'value', sprintf('%d', L), ...
                'separation_deg', sep, 'snr_db', sc.snr_db};
            jobs{end + 1} = job; %#ok<AGROW>
        end
    end
    for noise = {'known', 'learned'}
        opts = sim_estimators_opts(cfg, 'sbl', cfg.n_antennas, 'sblNoise', noise{1});
        job = pair_job(new_job(ctx, seed, {'sbl'}, {opts}, 1, sc.snr_db, trials), sep, ...
            centreRangeDeg);
        job.keys = {'setting', 'sbl_noise', 'value', noise{1}, 'separation_deg', sep, ...
            'snr_db', sc.snr_db};
        jobs{end + 1} = job; %#ok<AGROW>
    end
end
end

function jobs = snr_jobs(ctx)
% RMSE against SNR, for each number of snapshots of the config.
cfg = ctx.cfg;
pc = cfg.rmse_vs_snr;
[names, opts] = study_methods(cfg);
trials = trials_for(ctx.mode, pc.trials);
snrs = pc.snr_db(:).';
jobs = {};
for n = pc.snapshots(:).'
    for i = 1:numel(snrs)
        job = new_job(ctx, cfg.seed + 1000 * n + (i - 1), names, opts, n, snrs(i), trials);
        job = offset_job(job, pc);
        job.bound = bound_kind(n);
        job.keys = {'snapshots', n, 'snr_db', snrs(i)};
        jobs{end + 1} = job; %#ok<AGROW>
    end
end
end

function jobs = snapshot_jobs(ctx)
% RMSE against the number of snapshots at one SNR.
cfg = ctx.cfg;
pc = cfg.rmse_vs_snapshots;
[names, opts] = study_methods(cfg);
trials = trials_for(ctx.mode, pc.trials);
jobs = {};
for n = pc.snapshots(:).'
    job = new_job(ctx, cfg.seed + 5000 + n, names, opts, n, pc.snr_db, trials);
    job = offset_job(job, pc);
    % One snapshot carries constant-modulus waveforms, so the deterministic bound applies.
    job.bound = bound_kind(n);
    job.keys = {'snapshots', n, 'snr_db', pc.snr_db};
    jobs{end + 1} = job; %#ok<AGROW>
end
end

function jobs = resolution_jobs(ctx)
% Probability of resolution against separation: one snapshot at each SNR, then a fully
% coherent pair with several snapshots.
cfg = ctx.cfg;
pc = cfg.resolution;
co = pc.coherent;
[names, opts] = study_methods(cfg);
trials = trials_for(ctx.mode, pc.trials);
jobs = {};
for snr = pc.snr_db(:).'
    for sep = pc.separations_deg(:).'
        job = new_job(ctx, cfg.seed + 7000 + 100 * snr + sep, names, opts, 1, snr, trials);
        job = pair_job(job, sep, pc.centre_range_deg);
        job.bound = 'deterministic';
        job.keys = {'case', 'single', 'snapshots', 1, 'snr_db', snr, 'separation_deg', sep};
        jobs{end + 1} = job; %#ok<AGROW>
    end
end
coTrials = trials_for(ctx.mode, co.trials);
for sep = pc.separations_deg(:).'
    job = new_job(ctx, cfg.seed + 90000 + sep, names, opts, co.snapshots, co.snr_db, coTrials);
    job = pair_job(job, sep, pc.centre_range_deg);
    job.correlation = 1;
    job.keys = {'case', 'coherent', 'snapshots', co.snapshots, 'snr_db', co.snr_db, ...
        'separation_deg', sep};
    jobs{end + 1} = job; %#ok<AGROW>
end
end

function jobs = phase_jobs(ctx)
% Two sources a fixed separation apart, one snapshot, against the phase difference of
% their echoes at the centre of the array.
cfg = ctx.cfg;
pc = cfg.resolution_vs_phase;
[names, opts] = study_methods(cfg);
trials = trials_for(ctx.mode, pc.trials);
jobs = {};
for ph = pc.phases_deg(:).'
    job = new_job(ctx, cfg.seed + 95000 + ph, names, opts, 1, pc.snr_db, trials);
    job = pair_job(job, pc.separation_deg, pc.centre_range_deg);
    job.phaseDeg = ph;
    job.bound = 'deterministic';
    job.keys = {'snapshots', 1, 'snr_db', pc.snr_db, 'separation_deg', pc.separation_deg, ...
        'phase_deg', ph};
    jobs{end + 1} = job; %#ok<AGROW>
end
end

function check_seeds(jobs, part)
% Every point of a part has its own seed (the settings choice shares them on purpose).
seeds = cellfun(@(j) j.seed, jobs);
if numel(unique(seeds)) < numel(seeds)
    error('sim_estimators:seeds', 'two points of part ''%s'' share a seed', part);
end
end

function [names, opts] = study_methods(cfg)
% The methods of the config (a row of names) and their options (one cell per method).
names = cellstr(cfg.methods(:)).';
opts = cellfun(@(m) sim_estimators_opts(cfg, m, cfg.n_antennas), names, ...
    'UniformOutput', false);
end

function job = new_job(ctx, seed, names, opts, nSnapshots, snrDb, trials)
% One sweep point with everything it needs: its seed, trial count, methods and their
% options, antenna positions and bootstrap size. The true angles come from pair_job or
% offset_job; the part sets the bound kind ('deterministic', 'stochastic' or '' for
% none), the correlation, the phase difference at the array centre (NaN: drawn) and the
% keys (the columns that name the point, name-value).
job = struct('seed', seed, 'methods', {names}, 'opts', {opts}, 'snapshots', nSnapshots, ...
    'snrDb', snrDb, 'trials', trials, 'sepDeg', NaN, 'centreRangeDeg', [], ...
    'anglesDeg', [], 'jitterDeg', 0, 'correlation', 0, 'phaseDeg', NaN, 'bound', '', ...
    'pos', ctx.pos, ...
    'nBoot', ctx.nBoot, 'keys', {{}});
end

function job = pair_job(job, sepDeg, centreRangeDeg)
% Two sources sepDeg apart around a centre drawn uniformly in +-centreRangeDeg.
job.sepDeg = sepDeg;
job.centreRangeDeg = centreRangeDeg;
end

function job = offset_job(job, pc)
% The configured angles, shifted by one common offset per trial in +-jitter_deg.
job.anglesDeg = pc.angles_deg(:).';
if isfield(pc, 'jitter_deg')
    job.jitterDeg = pc.jitter_deg;
end
end

function kind = bound_kind(nSnapshots)
% The deterministic bound for one snapshot, the stochastic bound for more.
if nSnapshots == 1
    kind = 'deterministic';
else
    kind = 'stochastic';
end
end

function rows = point_rows(job)
% The table rows of one sweep point (one per method). It may run on a background
% thread: it draws only from the point's own streams, prints nothing and writes nothing.
rows = summarise(run_point(job), job);
end

function out = run_point(job)
% The trials of one point: errors (deg, one row per trial and one column per source) and
% the number of resolved trials of every method, and the bound in degrees (NaN if none).
nMethods = numel(job.methods);
if isempty(job.centreRangeDeg)
    k = numel(job.anglesDeg);
else
    k = 2;
end
pos = job.pos;
errs = repmat({nan(job.trials, k)}, nMethods, 1);
res = zeros(nMethods, 1);
crb = nan(job.trials, 1);
deterministic = job.snapshots == 1 && job.correlation == 0;
for t = 1:job.trials
    rs = trial_stream(job.seed, t);
    th = trial_angles(rs, job);
    if isnan(job.phaseDeg)
        [X, S] = mimo.signal.snapshots(rs, mimo.array.steering(pos, th), job.snapshots, ...
            job.snrDb, 'correlation', job.correlation, 'deterministic', deterministic);
    else
        [X, S] = phase_pair(rs, pos, th, job);
    end
    crb(t) = bound_variance(job, pos, th, S);
    for j = 1:nMethods
        r = mimo.doa.estimate(job.methods{j}, X, k, 'positions', pos, job.opts{j}{:});
        errs{j}(t, :) = rad2deg(mimo.eval.matched_errors(r.angles, th));
        res(j) = res(j) + mimo.eval.resolved(r.angles, th);
    end
end
crbDeg = NaN;
if ~isempty(job.bound)
    crbDeg = rad2deg(sqrt(mean(crb)));
end
out = struct('errs', {errs}, 'res', res, 'trials', job.trials, 'crbDeg', crbDeg);
end

function th = trial_angles(rs, job)
% True azimuths of one trial (radians, a row), drawn first from the trial's stream.
if isempty(job.centreRangeDeg)
    off = 0;
    if job.jitterDeg ~= 0
        off = uniform(rs, job.jitterDeg);
    end
    th = deg2rad(job.anglesDeg + off);
else
    c = uniform(rs, job.centreRangeDeg);
    th = deg2rad([-0.5, 0.5] * job.sepDeg + c);
end
end

function [X, S] = phase_pair(rs, pos, th, job)
% One snapshot of two constant-modulus sources whose echoes differ in phase by
% job.phaseDeg at the centre of the array, after one common phase drawn uniformly, in
% unit-power noise.
A = mimo.array.steering(pos, th);
atCentre = mimo.array.steering(mean(pos, 1), th);  % phase of each source at the centre
common = 2 * pi * rand(rs);
amp = sqrt(10^(job.snrDb / 10)) * exp(1j * (common + [0; deg2rad(job.phaseDeg)]));
S = amp ./ atCentre(:);
X = A * S + mimo.signal.complex_noise(rs, size(A, 1));
end

function x = uniform(rs, halfWidth)
% One value drawn uniformly in [-halfWidth, halfWidth).
x = -halfWidth + (2 * halfWidth) * rand(rs);
end

function v = bound_variance(job, pos, th, S)
% Mean over the sources of the bound on the azimuth variance (rad^2) in this trial, for
% the drawn waveforms S (deterministic) or the source powers (stochastic); NaN if none.
switch job.bound
    case 'deterministic'
        v = mean(diag(mimo.bounds.crb_deterministic(pos, th, S)));
    case 'stochastic'
        p = 10^(job.snrDb / 10);
        v = mean(diag(mimo.bounds.crb_stochastic(pos, th, p * eye(numel(th)), ...
            job.snapshots)));
    otherwise
        v = NaN;
end
end

function T = summarise(out, job)
% One row per method: the columns that name the point (job.keys), then the Monte Carlo
% summary. The bootstrap streams sit 777 above the trial seeds.
rs = trial_stream(job.seed + 777, 1);
nMethods = numel(job.methods);
[rmseDeg, lo, hi, medAbs, failed] = deal(nan(nMethods, 1));
for j = 1:nMethods
    e = out.errs{j};
    rmseDeg(j) = mimo.eval.rmse(e);
    [lo(j), hi(j)] = mimo.eval.bootstrap_rmse(rs, e, 'nBoot', job.nBoot);
    if any(isfinite(e(:)))
        medAbs(j) = median(abs(e(:)), 'omitnan');
    end
    failed(j) = sum(~all(isfinite(e), 2));
end
[pLo, pHi] = mimo.eval.wilson(out.res, out.trials);
T = table();
keys = job.keys;
for q = 1:2:numel(keys)
    v = keys{q + 1};
    if ischar(v)
        T.(keys{q}) = repmat({v}, nMethods, 1);
    else
        T.(keys{q}) = repmat(v, nMethods, 1);
    end
end
T.method = job.methods(:);
T.trials = repmat(out.trials, nMethods, 1);
T.rmse_deg = rmseDeg;
T.rmse_lo = lo;
T.rmse_hi = hi;
T.median_abs_deg = medAbs;
T.failed_trials = failed;
T.p_resolved = out.res / out.trials;
T.p_lo = pLo;
T.p_hi = pHi;
T.crb_deg = repmat(out.crbDeg, nMethods, 1);
end
