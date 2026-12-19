function files = real_calibration(mode, outRoot, part, action)
%REAL_CALIBRATION  Calibration of the recordings' array on the tuning days, and the frozen chain.
%   files = real_calibration(mode, outRoot, 'all') works on the tuning-day rows of
%   data/export/mimo_snapshots.mat only (it never uses a test-day row). Pilots are the
%   rows that meet the pilot rule of configs/frozen_choices.json (SNR at least 15 dB). It
%   writes under outRoot/real:
%     tuning_checks.json        rows, recordings, pilots and moving pilots of known
%                               labelled speed; geometry: the mean resultant length of the
%                               residual block phase of the pilots (mimo.real.shift_scores)
%                               for every assumed distance between the transmitters;
%                               motion_phase: circular regression of the block phase of
%                               the moving pilots on their labelled radial speed
%                               (mimo.real.circular_line_fit, at the distance of the
%                               layout) and the theoretical slope 4 pi T_chirp / lambda,
%                               lambda at the start frequency; gains: both gain models
%                               (per_channel, structured) fitted to all pilots, gain in dB,
%                               phase in degrees and the interval of the phase relative to
%                               the fit (lo negative); chosen_chain (the frozen chain),
%                               rule_pick (the chain the selection rule picks on the
%                               numbers of tuning_selection.csv) and rule_agrees
%     tuning_selection.csv      every chain of mimo.real.chain_candidates, left one tuning
%                               recording out at a time: fitted on the pilots of the other
%                               recordings, then the angle FFT (mimo.real.fft_angles) on
%                               every row of the left-out recording; rows, median absolute
%                               error with its interval, 90th percentile, median signed
%                               error (bias), the range of the angle scales fitted in the
%                               folds, complexity, and chosen (1 for the frozen chain)
%     frozen_chain.json         settings: the frozen chain of configs/frozen_choices.json
%                               with its gains fitted to all tuning pilots (chain: name,
%                               tdm, tdm_sign, gains_re, gains_im, angle_scale), the array,
%                               pilot rule, selection rule, front-end settings hash of the
%                               snapshot file, tuning recordings and estimator settings;
%                               sha256: mimo.real.settings_hash of the settings
%     tuning_motion_phase.csv   labelled radial speed and block phase of every moving pilot
%     tuning_example_snapshots.csv  the strongest pedestrian, cyclist and car (highest
%                               SNR): the eight antenna values (antenna 1 to 8, its x
%                               position) raw and with the frozen chain
%     tuning_error_vs_angle.csv the angle FFT's median signed and absolute error in 10
%                               degree bins of label azimuth: raw, with the frozen chain
%                               and with gains plus angle scale, both refitted with the
%                               detection's own recording left out
%   files = real_calibration(mode, outRoot, 'all', 'list') only returns the paths.
%
%   The chain is not chosen here. It was fixed on the tuning days before the test days
%   were scored (configs/frozen_choices.json); only its gain values are fitted. The
%   selection table is kept for the record: when the selection rule (the lowest median
%   error, unless a simpler chain comes within the margin of it, then the simplest such
%   chain) picks another chain, the study prints so and the frozen chain stays. In 'full'
%   mode, once the test days are scored (real/test_scored.json), the frozen chain does
%   not change: a refit that differs from the scored chain stops the study before it
%   writes anything, and a refit that agrees leaves frozen_chain.json as it is.
%
%   Intervals resample whole recordings (mimo.eval.cluster_bootstrap) 2000 times in 'full'
%   mode and 200 times in 'quick' mode, the only difference between the modes. Each draws
%   from trial_stream(seed + offset, 1), seed from real_settings: offset 1 for the
%   geometry (shared by every distance), 2 for the motion slope, 3 for the selection
%   (shared by every chain, so all chains meet the same resamples) and 4 for the gain
%   phases (shared by every channel and both models). The bootstraps and the leave-one-out
%   folds run as jobs of mimo.util.run_points; the files are written here, at the end.
%   Theory: docs/01_theory.md, sections 1.3, 1.12 and 1.16.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
if ~strcmp(char(part), 'all')
    error('real_calibration:unknownPart', 'unknown part ''%s'', choose from: all', char(part));
end
names = {'tuning_checks.json', 'tuning_selection.csv', 'frozen_chain.json', ...
    'tuning_motion_phase.csv', 'tuning_example_snapshots.csv', 'tuning_error_vs_angle.csv'};
[listOnly, files] = list_or_run(char(outRoot), 'real', names, char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
mode = char(mode);
outRoot = char(outRoot);
t0 = tic;
cfg = real_settings(mode);
choices = mimo.util.config('frozen_choices');
D = real_data({'tuning'});
d = tuning_data(D, choices);

% Point estimates on all pilots (cheap), then the bootstraps and folds as jobs.
radar = mimo.frontend.radar_config();
psi = mimo.real.block_phase(d.X(:, d.moving), d.th(d.moving), d.shift, 'nRx', d.nRx);
v = d.speed(d.moving);
motion = mimo.real.circular_line_fit(psi, v);
scores = mimo.real.shift_scores(d.X(:, d.pilots), d.th(d.pilots), cfg.shifts, 'nRx', d.nRx);
kinds = {'per_channel', false; 'structured', true};
gains = cell(size(kinds, 1), 1);
for k = 1:size(kinds, 1)
    gains{k} = mimo.real.fit_gains(d.X(:, d.pilots), d.th(d.pilots), d.pos, kinds{k, 2});
end
C = mimo.real.chain_candidates();
jobs = make_jobs(d, cfg, psi, v, C, kinds, gains);
out = mimo.util.run_points(@run_job, jobs, 'label', 'real_calibration');
res = collect_results(out, jobs);

% Selection table (for the record) and the chain the selection rule picks.
[S, errs] = selection_table(res, C, choices, numel(d.th));
pick = rule_pick(S.median_abs_deg, S.complexity, choices.selection_margin_deg);

% The frozen chain: its gains fitted to all tuning pilots.
[frozen, chain, keepFile] = freeze(d, D.info, choices, mode, outRoot, files{3});

checks = struct();
checks.rows = numel(d.th);
checks.recordings = unique(d.rec);
checks.pilot_rule = char(choices.pilot_rule.text);
checks.pilots = sum(d.pilots);
checks.moving_pilots_with_known_speed = sum(d.moving);
[~, best] = max(scores);
checks.geometry = struct('shift_half_wavelengths', cfg.shifts, 'resultant', scores, ...
    'resultant_lo', res.geometry(:, 1).', 'resultant_hi', res.geometry(:, 2).', ...
    'best_shift', cfg.shifts(best));
checks.motion_phase = struct('slope', motion.slope, 'intercept', motion.intercept, ...
    'resultant', motion.resultant, 'resultant_at_zero_slope', motion.resultantAtZeroSlope, ...
    'slope_lo', res.motion(1), 'slope_hi', res.motion(2), ...
    'theory_slope', 4 * pi * radar.chirpDurationS / (radar.c / radar.startFrequencyHz), ...
    'units', 'rad per m/s; intercept in rad');
checks.gains = struct();
for k = 1:size(kinds, 1)
    g = gains{k};
    checks.gains.(kinds{k, 1}) = struct('gain_db', 20 * log10(abs(g)), ...
        'phase_deg', rad2deg(angle(g)), 'phase_deg_lo', res.gains{k}(:, 1), ...
        'phase_deg_hi', res.gains{k}(:, 2));
end
checks.chosen_chain = char(choices.chain.name);
checks.rule_pick = C.name{pick};
checks.rule_agrees = strcmp(checks.rule_pick, checks.chosen_chain);

M = table(v(:), psi(:), 'VariableNames', {'label_speed_mps', 'block_phase_rad'});
E = example_snapshots(d, chain, cfg);
V = error_vs_angle(d, errs, C, choices, cfg);

if keepFile
    fprintf(['real_calibration: the test days are scored; the refitted gains agree with ', ...
        'the scored chain, real/frozen_chain.json is kept as it is\n']);
else
    mimo.report.write_json(frozen, files{3});
    fprintf('real_calibration: real/frozen_chain.json, %s, sha256 %s\n', chain.name, ...
        frozen.sha256);
end
tables = {S, 2; M, 4; E, 5; V, 6};
for i = 1:size(tables, 1)
    mimo.report.write_table(tables{i, 1}, files{tables{i, 2}});
    fprintf('real_calibration: real/%s, %d rows\n', names{tables{i, 2}}, ...
        height(tables{i, 1}));
end
mimo.report.write_json(checks, files{1});
if checks.rule_agrees
    note = 'they agree';
else
    note = 'they differ; the frozen chain stays';
end
fprintf(['real_calibration: real/tuning_checks.json; the selection rule picks %s, the ', ...
    'frozen chain is %s (%s); %d files in %.1f s\n'], checks.rule_pick, ...
    checks.chosen_chain, note, numel(files), toc(t0));
end

function d = tuning_data(D, choices)
% The tuning-day columns the study uses, the pilot and moving-pilot masks, the layout.
T = D.tuning.rows;
if height(T) == 0
    error('real_calibration:noRows', 'the snapshot file has no tuning-day rows');
end
arr = mimo.array.load_layout(choices.array);
if arr.nTx ~= 2
    error('real_calibration:layout', 'the block phase is written for two transmitters');
end
d = struct();
d.X = D.tuning.X;
d.th = deg2rad(T.label_azimuth_deg);
d.dop = T.doppler_cycles;
d.speed = T.label_radial_speed_mps;
d.rec = T.recording;
d.cls = T.cls;
d.snr = T.snr_db;
d.range = T.range_m;
d.labelDeg = T.label_azimuth_deg;
d.pilots = T.snr_db >= choices.pilot_rule.min_snr_db;
d.moving = d.pilots & logical(T.moving) & logical(T.speed_known);
d.pos = arr.virtual;
d.nRx = arr.nRx;
d.shift = arr.tx(2, 1) - arr.tx(1, 1);
end

function jobs = make_jobs(d, cfg, psi, v, C, kinds, gains)
% One job per bootstrap or fold set: the motion slope first (the longest), the geometry
% per distance, the leave-one-out errors per chain, the gain phase per model and channel.
base = struct('nBoot', cfg.nBoot);
p = d.pilots;
jobs = {set_fields(base, 'kind', 'motion', 'seed', cfg.seed + 2, 'psi', psi(:), ...
    'v', v(:), 'rec', d.rec(d.moving))};
for s = cfg.shifts
    jobs{end + 1} = set_fields(base, 'kind', 'geometry', 'seed', cfg.seed + 1, ...
        'X', d.X(:, p), 'th', d.th(p), 'rec', d.rec(p), 'shift', s, 'nRx', d.nRx); %#ok<AGROW>
end
for c = 1:height(C)
    jobs{end + 1} = set_fields(base, 'kind', 'chain', 'seed', cfg.seed + 3, ...
        'name', C.name{c}, 'X', d.X, 'th', d.th, 'dop', d.dop, 'rec', d.rec, ...
        'pilots', p, 'pos', d.pos); %#ok<AGROW>
end
for k = 1:size(kinds, 1)
    for ch = 1:numel(gains{k})
        jobs{end + 1} = set_fields(base, 'kind', 'gains', 'seed', cfg.seed + 4, ...
            'X', d.X(:, p), 'th', d.th(p), 'rec', d.rec(p), 'pos', d.pos, ...
            'structured', kinds{k, 2}, 'model', k, 'channel', ch, 'ref', gains{k}); %#ok<AGROW>
    end
end
end

function s = set_fields(s, varargin)
% A copy of struct s with the given fields set (name-value pairs, any values).
for i = 1:2:numel(varargin)
    s.(varargin{i}) = varargin{i + 1};
end
end

function out = run_job(job)
% One job. It may run on a background thread: it draws only from its own stream, prints
% nothing and writes nothing.
rs = trial_stream(job.seed, 1);
switch job.kind
    case 'motion'
        [lo, hi] = mimo.eval.cluster_bootstrap(rs, [job.psi, job.v], job.rec, @motion_slope, ...
            'nBoot', job.nBoot);
        out = [lo, hi];
    case 'geometry'
        stat = @(idx) mimo.real.resultant(mimo.real.block_phase(job.X(:, idx), job.th(idx), ...
            job.shift, 'nRx', job.nRx));
        [lo, hi] = mimo.eval.cluster_bootstrap(rs, (1:numel(job.th)).', job.rec, stat, ...
            'nBoot', job.nBoot);
        out = [lo, hi];
    case 'gains'
        [lo, hi] = mimo.eval.cluster_bootstrap(rs, (1:numel(job.th)).', job.rec, ...
            @(idx) gain_phase_deg(job, idx), 'nBoot', job.nBoot);
        out = [lo, hi];
    otherwise
        out = loro_errors(job, rs);
end
end

function s = motion_slope(M)
% Slope of the circular regression of the phases M(:, 1) on the speeds M(:, 2).
fit = mimo.real.circular_line_fit(M(:, 1), M(:, 2));
s = fit.slope;
end

function d = gain_phase_deg(job, idx)
% Phase of one channel's gain, fitted to the pilots idx, relative to the fit to all
% pilots, in degrees.
g = mimo.real.fit_gains(job.X(:, idx), job.th(idx), job.pos, job.structured);
d = rad2deg(angle(g(job.channel) / job.ref(job.channel)));
end

function out = loro_errors(job, rs)
% Leave one recording out: the chain fitted to the pilots of the other recordings, then
% the angle FFT (and the chain's angle scale) on every row of the left-out recording.
% Signed errors in degrees, the angle scale of each fold, and the interval of the median
% absolute error.
names = unique(job.rec);
err = nan(numel(job.th), 1);
scales = nan(numel(names), 1);
for f = 1:numel(names)
    test = strcmp(job.rec, names{f});
    train = job.pilots & ~test;
    chain = mimo.real.fit_chain(job.name, job.X(:, train), job.th(train), job.dop(train), ...
        job.pos);
    Y = mimo.real.apply_chain(chain, job.X(:, test), job.dop(test));
    est = mimo.real.map_angles(chain, mimo.real.fft_angles(Y, job.pos));
    err(test) = rad2deg(est(:) - job.th(test));
    scales(f) = chain.angleScale;
end
[lo, hi] = mimo.eval.cluster_bootstrap(rs, abs(err), job.rec, @median, 'nBoot', job.nBoot);
out = struct('err', err, 'scales', scales, 'lo', lo, 'hi', hi);
end

function res = collect_results(out, jobs)
% The job results by kind: geometry (one row per distance), motion, chains (in candidate
% order), gains (one cell per model, one row per channel).
res = struct('geometry', zeros(0, 2), 'motion', [], 'chains', {{}}, 'gains', {{}});
for i = 1:numel(jobs)
    job = jobs{i};
    switch job.kind
        case 'geometry'
            res.geometry(end + 1, :) = out{i};
        case 'motion'
            res.motion = out{i};
        case 'chain'
            res.chains{end + 1} = out{i};
        otherwise
            if numel(res.gains) < job.model
                res.gains{job.model} = zeros(0, 2);
            end
            res.gains{job.model}(job.channel, :) = out{i};
    end
end
end

function [S, errs] = selection_table(res, C, choices, nRows)
% One row per candidate chain, in candidate order; chosen marks the frozen chain.
nC = height(C);
[med, lo, hi, p90, bias, scaleMin, scaleMax] = deal(nan(nC, 1));
errs = cell(nC, 1);
for c = 1:nC
    o = res.chains{c};
    a = abs(o.err);
    errs{c} = o.err;
    med(c) = median(a);
    lo(c) = o.lo;
    hi(c) = o.hi;
    p90(c) = mimo.eval.quantile(a, 0.9);
    bias(c) = median(o.err);
    scaleMin(c) = min(o.scales);
    scaleMax(c) = max(o.scales);
end
chosen = strcmp(C.name, choices.chain.name);
if ~any(chosen)
    error('real_calibration:unknownChain', 'the frozen chain %s is not a candidate', ...
        choices.chain.name);
end
S = table(C.name, repmat(nRows, nC, 1), med, lo, hi, p90, bias, scaleMin, scaleMax, ...
    C.complexity, chosen, 'VariableNames', {'chain', 'rows', 'median_abs_deg', ...
    'median_lo', 'median_hi', 'p90_abs_deg', 'bias_deg', 'angle_scale_fold_min', ...
    'angle_scale_fold_max', 'complexity', 'chosen'});
end

function pick = rule_pick(med, complexity, margin)
% The selection rule: the chain with the lowest median, unless simpler chains come within
% the margin of it; then the simplest of those (the first on ties).
[~, best] = min(med);
simpler = find(complexity < complexity(best) & med <= med(best) + margin);
pick = best;
if ~isempty(simpler)
    [~, k] = min(complexity(simpler));
    pick = simpler(k);
end
end

function [frozen, chain, keepFile] = freeze(d, info, choices, mode, outRoot, file)
% The frozen chain with its gains fitted to all tuning pilots, its settings and their
% hash. The settings go through JSON once before they are hashed, so the hash is that of
% the values a reader of the file gets back. keepFile: (full mode) the test days were
% scored with a chain whose gains agree with this refit, so the file stays as it is.
p = d.pilots;
chain = mimo.real.fit_chain(choices.chain.name, d.X(:, p), d.th(p), d.dop(p), d.pos);
if chain.tdm ~= logical(choices.chain.tdm) || chain.tdmSign ~= choices.chain.tdm_sign || ...
        chain.angleScale ~= choices.chain.angle_scale
    error('real_calibration:choices', ['the candidate chain %s no longer matches ', ...
        'configs/frozen_choices.json'], chain.name);
end
if chain.angleScale ~= 1
    error('real_calibration:scale', ['the example spectra are drawn without an angle ', ...
        'scale; the frozen chain has one']);
end
s = struct();
s.chain = struct('name', chain.name, 'tdm', chain.tdm, 'tdm_sign', chain.tdmSign, ...
    'gains_re', chain.gainsRe, 'gains_im', chain.gainsIm, 'angle_scale', chain.angleScale);
s.array = char(choices.array);
s.pilot_rule = char(choices.pilot_rule.text);
s.selection = char(choices.selection);
s.frontend_settings_sha256 = char(info.settingsHash);
s.tuning_recordings = unique(d.rec);
s.estimators = choices.estimators;
s = jsondecode(jsonencode(s));
frozen = struct('settings', s, 'sha256', mimo.real.settings_hash(s));
keepFile = false;
marker = '';
if strcmp(mode, 'full')
    marker = real_scored_marker(outRoot);
end
if isempty(marker)
    return
end
% The test days are scored: the refit must agree with the chain that scored them.
scored = mimo.util.read_json(marker);
[~, old] = real_frozen_chain(file, choices);
if ~strcmp(old.sha256, scored.frozen_sha256)
    error('real_calibration:scored', ['real/frozen_chain.json is not the chain that ', ...
        'scored the test days (real/test_scored.json)']);
end
trial = s;
trial.chain.gains_re = old.settings.chain.gains_re;
trial.chain.gains_im = old.settings.chain.gains_im;
newGains = complex(s.chain.gains_re, s.chain.gains_im);
oldGains = complex(old.settings.chain.gains_re, old.settings.chain.gains_im);
if ~strcmp(mimo.real.settings_hash(trial), old.sha256) || ...
        numel(newGains) ~= numel(oldGains) || any(abs(newGains - oldGains) > 1e-9)
    error('real_calibration:scored', ['the test days were scored with the frozen chain of ', ...
        'real/frozen_chain.json; this refit differs from it, so nothing is written']);
end
keepFile = true;
end

function E = example_snapshots(d, chain, cfg)
% The strongest detection (highest SNR, the first on ties) of each class: its eight
% antenna values raw and with the frozen chain.
parts = {};
nAnt = size(d.X, 1);
for c = 1:size(cfg.classes, 1)
    idx = find(d.cls == cfg.classes{c, 1});
    if isempty(idx)
        continue
    end
    [~, k] = max(d.snr(idx));
    j = idx(k);
    raw = d.X(:, j);
    cal = mimo.real.apply_chain(chain, raw, d.dop(j));
    one = @(x) repmat(x, nAnt, 1);
    parts{end + 1} = table(one({cfg.classes{c, 3}}), one(d.range(j)), one(d.snr(j)), ...
        one(d.labelDeg(j)), (1:nAnt).', d.pos(:, 1), real(raw), imag(raw), real(cal), ...
        imag(cal), 'VariableNames', {'object', 'range_m', 'snr_db', 'label_deg', ...
        'antenna', 'x_half_wavelengths', 'raw_re', 'raw_im', 'calibrated_re', ...
        'calibrated_im'}); %#ok<AGROW>
end
if isempty(parts)
    error('real_calibration:noExamples', 'no tuning-day detection of the example classes');
end
E = vertcat(parts{:});
end

function V = error_vs_angle(d, errs, C, choices, cfg)
% Median signed and absolute error of the angle FFT per 10 degree bin of label azimuth:
% raw (no chain), the frozen chain and gains plus angle scale, the last two from the
% leave-one-recording-out errors of the selection.
raw = rad2deg(mimo.real.fft_angles(d.X, d.pos).' - d.th);
cal = errs{strcmp(C.name, choices.chain.name)};
scaled = errs{strcmp(C.name, 'gains_structured+scale')};
labelDeg = rad2deg(d.th);
edges = cfg.errorEdgesDeg;
rows = zeros(0, 9);
for b = 1:numel(edges) - 1
    m = labelDeg >= edges(b) & labelDeg < edges(b + 1);
    if ~any(m)
        continue  % no labelled detection in this bin
    end
    rows(end + 1, :) = [edges(b), edges(b + 1), sum(m), median(raw(m)), median(cal(m)), ...
        median(abs(raw(m))), median(abs(cal(m))), median(scaled(m)), ...
        median(abs(scaled(m)))]; %#ok<AGROW>
end
V = array2table(rows, 'VariableNames', {'label_angle_lo_deg', 'label_angle_hi_deg', ...
    'rows', 'raw_median_signed_deg', 'calibrated_median_signed_deg', ...
    'raw_median_abs_deg', 'calibrated_median_abs_deg', 'scaled_median_signed_deg', ...
    'scaled_median_abs_deg'});
end
