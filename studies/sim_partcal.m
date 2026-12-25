function files = sim_partcal(mode, outRoot, part, action)
%SIM_PARTCAL  Partly calibrated virtual array: an unknown phase on every transmitter block.
%   files = sim_partcal(mode, outRoot, part) runs one part of the study
%   (configs/studies/partcal.json) for every layout of cfg.layouts, writes its table
%   outRoot/partcal/<part>.csv and returns its path (a 1 x 1 cell).
%   files = sim_partcal(mode, outRoot, part, 'list') only returns the path.
%   mode 'full' runs the trials of the config with 1000 bootstrap resamples; 'quick' runs
%   a tenth of the trials (at least 10, trials_for) with 200 resamples, at every point.
%
%   Scene: one snapshot from the range-Doppler cell, targets at zero elevation (so only
%   the horizontal virtual positions matter), each with its SNR per antenna and a uniform
%   random phase, in unit-power complex noise. One target lies uniformly in
%   +-cfg.angle_range_deg; two targets lie cfg.two_targets.separation_deg apart around a
%   centre uniform in +-cfg.two_targets.centre_range_deg. Blocks are the transmitters
%   (arr.txOf), block 1 the reference.
%
%   Parts:
%     'bounds'  deterministic bound on the azimuths at 20 dB per antenna with the block
%               offsets known (mimo.bounds.crb_deterministic) and unknown
%               (mimo.bounds.crb_block_offsets), for one target at 0 deg, one at 30 deg
%               and two at +-separation / 2 (phases 0 and 120 deg). Columns layout, case,
%               std_ratio (square root of the ratio of the mean bound variances, the same
%               at every SNR), crb_cal_deg_at_20db, crb_offset_deg_at_20db
%     'offset'  one target and two targets against the size of the offset of every later
%               block (cfg.offset.offsets_deg), its sign drawn per block and trial
%     'snr'     one target against the SNR, the offsets uniform in [-180, 180) deg per
%               later block and trial
%     'speed'   one moving target against its radial speed, no hardware offset: every
%               block carries the motion phase of its firing time
%               (mimo.tdm.motion_phasor), and the data are corrected with the measured
%               Doppler, the true one (mimo.tdm.doppler_cycles) quantised to
%               cfg.speed.doppler_bins bins (halves to even) and wrapped
%               (mimo.tdm.wrap_cycles)
%     'wraps'   as 'speed' with two targets, the first at cfg.wraps.base_speed_mps and the
%               second at the same speed ('equal speeds') or one Doppler span (2 v_max)
%               faster ('one span apart'): one measured Doppler, different motion phases
%               left on the two targets
%     'wraps_vs_separation'  the two conditions of 'wraps' against the separation of the
%               targets, at each SNR of the config
%   The last five write one row per point and method: layout, the point (offset_deg,
%   snr_db, speed_mps, condition, or condition, snr_db and separation_deg), targets,
%   method, trials, rmse_deg with its 95 %
%   percentile bootstrap interval (rmse_lo, rmse_hi; trials resampled), median_abs_deg,
%   failed_trials (trials in which some target got no estimate), p_resolved with its
%   Wilson interval (p_lo, p_hi; NaN for one target), crb_cal_deg and crb_offset_deg (one
%   target in 'offset' and 'snr': the square root of the mean over trials of the bound
%   with the offsets known and unknown, in degrees; NaN otherwise), and in 'speed'
%   vmax_mps (mimo.tdm.max_speed). Errors pair sorted estimates with sorted true angles
%   (mimo.eval.matched_errors).
%
%   Methods, in row order (a variant is a way of treating the data, then two estimators):
%     known_*         offsets known and removed ('speed': the true Doppler)
%     ignore_*        offsets left in ('speed', 'wraps': the measured Doppler only)
%     hyp_*           'speed', 'wraps': the wrap hypothesis with the highest beam on a
%                     0.5 deg grid (mimo.tdm.correct_with_hypotheses)
%     est_*           offsets from the snapshot (mimo.partcal.offsets_from_peak)
%     overlap_esprit  offsets from antennas of different blocks at the same position
%                     (mimo.partcal.offsets_from_overlap); only layouts that have them
%     rare, block_esprit  no offsets needed (mimo.partcal.rare,
%                     mimo.partcal.esprit_in_blocks) on the data with the offsets left in,
%                     cfg.block_m antennas per sub-array, forward-backward averaging for
%                     two transmitters and, in 'speed' and 'wraps', for every layout (the
%                     motion phase grows linearly with the block)
%     joint_ml        two targets in 'wraps' and 'wraps_vs_separation': maximum likelihood
%                     over both angles and the wrap count of each target
%                     (mimo.tdm.joint_wraps), on all virtual antennas
%   *_fft is the angle FFT on all virtual antennas (mimo.doa.bartlett) and *_esprit
%   ESPRIT with subarray cfg.esprit_L and forward-backward averaging on the antennas at
%   elevation 0 sorted by position (mimo.array.azimuth_line).
%
%   Every point (layout, value and number of targets) is one job, a struct with all the
%   point needs; the jobs of a part run through mimo.util.run_points (on background
%   threads when run_all allows it) and the table is written once, here, when all are
%   done. Point seeds: cfg.seed + 100000 p + 1000 (l - 1) + 10 (i - 1) + k, with p the
%   part (offset 1, snr 2, speed 3, wraps 4, wraps_vs_separation 5), l the layout, i the
%   value (from 1; in part 5 it counts the separations within the SNRs within the
%   conditions) and k the number of targets. Trial t of a point draws from
%   trial_stream(pointSeed, t) only:
%   the angles, the target phases, the offsets ('offset', 'snr'), the noise. The
%   bootstrap of a point draws from trial_stream(pointSeed + 777, 1), shared by its
%   methods in turn. 'bounds' has no randomness and takes well under a second.
%   Theory: docs/01_theory.md, sections 1.3, 1.4, 1.5, 1.7, 1.10 and 1.15.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
parts = {'bounds', 'offset', 'snr', 'speed', 'wraps', 'wraps_vs_separation'};
part = char(part);
if ~any(strcmp(part, parts))
    error('sim_partcal:unknownPart', 'unknown part ''%s'', choose from: %s', part, ...
        strjoin(parts, ', '));
end
[listOnly, files] = list_or_run(char(outRoot), 'partcal', [part, '.csv'], char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/partcal');
t0 = tic;
if strcmp(part, 'bounds')
    T = bounds_table(cfg);
else
    nBoot = 1000;
    if strcmp(char(mode), 'quick')
        nBoot = 200;
    end
    jobs = point_jobs(cfg, char(mode), part, nBoot);
    out = mimo.util.run_points(@point_rows, jobs, 'label', ['sim_partcal:', part]);
    T = vertcat(out{:});
end
mimo.report.write_table(T, files{1});
fprintf('sim_partcal:%s: %d rows written to partcal/%s.csv in %.1f s\n', part, height(T), ...
    part, toc(t0));
end

function T = bounds_table(cfg)
% The bound with the block offsets known and unknown, at 20 dB per antenna.
sep = cfg.two_targets.separation_deg;
cases = {'one target at 0 deg', 0
    'one target at 30 deg', 30
    sprintf('two targets at +-%g deg', sep / 2), [-sep / 2, sep / 2]};
snr = 100;
layouts = cellstr(cfg.layouts).';
[layout, label] = deal(cell(0, 1));
[ratio, calDeg, offDeg] = deal(zeros(0, 1));
for li = 1:numel(layouts)
    arr = mimo.array.load_layout(layouts{li});
    x = arr.virtual(:, 1);
    for i = 1:size(cases, 1)
        th = deg2rad(cases{i, 2});
        amp = sqrt(snr) * exp(2j * pi * (0:numel(th) - 1).' / 3);
        cal = diag(mimo.bounds.crb_deterministic(x, th, amp));
        off = diag(mimo.bounds.crb_block_offsets(x, th, amp, arr.txOf));
        layout{end + 1, 1} = layouts{li}; %#ok<AGROW>
        label{end + 1, 1} = cases{i, 1}; %#ok<AGROW>
        ratio(end + 1, 1) = sqrt(mean(off) / mean(cal)); %#ok<AGROW>
        calDeg(end + 1, 1) = rad2deg(sqrt(mean(cal))); %#ok<AGROW>
        offDeg(end + 1, 1) = rad2deg(sqrt(mean(off))); %#ok<AGROW>
    end
end
T = table(layout, label, ratio, calDeg, offDeg, 'VariableNames', {'layout', 'case', ...
    'std_ratio', 'crb_cal_deg_at_20db', 'crb_offset_deg_at_20db'});
end

function jobs = point_jobs(cfg, mode, part, nBoot)
% One job per layout, value and number of targets, in table order.
partId = find(strcmp(part, {'offset', 'snr', 'speed', 'wraps', 'wraps_vs_separation'}));
pc = cfg.(part);
mc = cfg.speed;
c0 = 299792458;
layouts = cellstr(cfg.layouts).';
jobs = {};
for li = 1:numel(layouts)
    s = layout_setup(layouts{li}, cfg, part);
    base = struct('part', part, 'setup', s, 'trials', trials_for(mode, pc.trials), ...
        'nBoot', nBoot, 'angleRangeDeg', cfg.angle_range_deg, ...
        'sepDeg', cfg.two_targets.separation_deg, ...
        'centreRangeDeg', cfg.two_targets.centre_range_deg, 'motion', mc, 'speeds', [], ...
        'vmax', mimo.tdm.max_speed(s.arr.nTx, mc.chirp_s, c0 / mc.freq_hz));
    seed0 = cfg.seed + 100000 * partId + 1000 * (li - 1);
    switch part
        case 'offset'
            vals = config_range(pc.offsets_deg);
            for i = 1:numel(vals)
                for k = [1, 2]
                    jobs{end + 1} = make_job(base, 'offset_deg', vals(i), k, pc.snr_db, ...
                        seed0 + 10 * (i - 1) + k); %#ok<AGROW>
                end
            end
        case 'snr'
            vals = config_range(pc.snr_db);
            for i = 1:numel(vals)
                jobs{end + 1} = make_job(base, 'snr_db', vals(i), 1, vals(i), ...
                    seed0 + 10 * (i - 1) + 1); %#ok<AGROW>
            end
        case 'speed'
            vals = config_range(pc.speeds_mps);
            for i = 1:numel(vals)
                job = make_job(base, 'speed_mps', vals(i), 1, pc.snr_db, ...
                    seed0 + 10 * (i - 1) + 1);
                job.speeds = vals(i);
                jobs{end + 1} = job; %#ok<AGROW>
            end
        case 'wraps_vs_separation'
            jobs = [jobs, separation_jobs(base, pc, seed0)]; %#ok<AGROW>
        otherwise
            v0 = pc.base_speed_mps;
            conditions = wrap_conditions(v0, base.vmax);
            for i = 1:size(conditions, 1)
                job = make_job(base, 'condition', conditions{i, 1}, 2, pc.snr_db, ...
                    seed0 + 10 * (i - 1) + 2);
                job.speeds = [v0, conditions{i, 2}];
                jobs{end + 1} = job; %#ok<AGROW>
            end
    end
end
end

function jobs = separation_jobs(base, pc, seed0)
% Two targets in one cell against their separation, for both conditions and every SNR.
v0 = pc.base_speed_mps;
conditions = wrap_conditions(v0, base.vmax);
jobs = {};
for c = 1:size(conditions, 1)
    for snr = pc.snr_db(:).'
        for sep = pc.separations_deg(:).'
            job = make_job(base, 'condition', conditions{c, 1}, 2, snr, ...
                seed0 + 10 * numel(jobs) + 2);
            job.speeds = [v0, conditions{c, 2}];
            job.sepDeg = sep;
            jobs{end + 1} = job; %#ok<AGROW>
        end
    end
end
end

function c = wrap_conditions(v0, vmax)
% The name of each condition and the speed of the second target: the speed v0 of the
% first, or one Doppler span (2 v_max) more, which measures as the same Doppler.
c = {'equal speeds', v0; 'one span apart', v0 + 2 * vmax};
end

function s = layout_setup(name, cfg, part)
% Array data and settings shared by every trial of one layout.
arr = mimo.array.load_layout(name);
s = struct();
s.layout = name;
s.arr = arr;
s.x = arr.virtual(:, 1);
s.blocks = arr.txOf;
s.line = mimo.array.azimuth_line(arr);
s.m = cfg.block_m;
s.L = cfg.esprit_L;
% Antennas of different blocks at the same horizontal position tie the blocks together.
same = abs(s.x - s.x.') < 1e-9 & s.blocks ~= s.blocks.';
s.shared = any(same(:));
% Forward-backward averaging keeps the block phases for two blocks, or when they grow
% linearly with the block index (the motion phase); not for hardware offsets on three.
s.joint = any(strcmp(part, {'wraps', 'wraps_vs_separation'}));
s.fb = arr.nTx == 2 || s.joint || strcmp(part, 'speed');
s.hypGrid = mimo.doa.grid_rad('stepDeg', 0.5);
end

function job = make_job(base, xName, x, k, snrDb, seed)
% One point: the column that names it and its value, the number of targets, the SNR per
% antenna (dB) and the point seed.
job = base;
job.xName = xName;
job.x = x;
job.k = k;
job.snrDb = snrDb;
job.seed = seed;
end

function rows = point_rows(job)
% The table rows of one point (one per method). It may run on a background thread: it
% draws only from the point's own streams, prints nothing and writes nothing.
rows = summarise(run_point(job), job);
end

function out = run_point(job)
% The trials of one point: errors (deg, one row per trial and one column per target) and
% resolved counts of every method, and the bounds (deg; NaN if none).
s = job.setup;
k = job.k;
withBound = k == 1 && any(strcmp(job.part, {'offset', 'snr'}));
[crbCal, crbOff] = deal(nan(job.trials, 1));
names = {};
errs = {};
res = [];
for t = 1:job.trials
    rs = trial_stream(job.seed, t);
    th = draw_angles(rs, job);
    amp = 10^(job.snrDb / 20) * exp(2j * pi * rand(rs, k, 1));
    A = mimo.array.steering(s.x, th);
    if any(strcmp(job.part, {'offset', 'snr'}))
        [variants, raw] = offset_data(rs, job, A * amp);
    else
        [variants, raw] = motion_data(rs, job, A, amp);
    end
    if withBound
        crbCal(t) = mimo.bounds.crb_deterministic(s.x, th, amp);
        crbOff(t) = mimo.bounds.crb_block_offsets(s.x, th, amp, s.blocks);
    end
    [est, angles] = estimate_all(s, variants, raw, k);
    if t == 1
        names = est;
        errs = repmat({nan(job.trials, k)}, 1, numel(names));
        res = zeros(1, numel(names));
    end
    for j = 1:numel(names)
        errs{j}(t, :) = rad2deg(mimo.eval.matched_errors(angles{j}, th));
        res(j) = res(j) + (k == 2 && mimo.eval.resolved(angles{j}, th));
    end
end
[crbCalDeg, crbOffDeg] = deal(NaN);
if withBound
    crbCalDeg = rad2deg(sqrt(mean(crbCal)));
    crbOffDeg = rad2deg(sqrt(mean(crbOff)));
end
out = struct('names', {names}, 'errs', {errs}, 'res', res, 'crbCalDeg', crbCalDeg, ...
    'crbOffDeg', crbOffDeg);
end

function th = draw_angles(rs, job)
% True azimuths of one trial (radians, a row), drawn first from the trial's stream.
if job.k == 1
    th = deg2rad(uniform(rs, job.angleRangeDeg));
else
    c = uniform(rs, job.centreRangeDeg);
    th = deg2rad([c - job.sepDeg / 2, c + job.sepDeg / 2]);
end
end

function x = uniform(rs, halfWidth)
% One value drawn uniformly in [-halfWidth, halfWidth).
x = -halfWidth + (2 * halfWidth) * rand(rs);
end

function [variants, X] = offset_data(rs, job, clean)
% The snapshot with a phase offset on every block after the first, and the data of the
% offset variants (a cell, one row per variant: name, data).
s = job.setup;
nLater = s.arr.nTx - 1;
if strcmp(job.part, 'offset')
    % Fixed size, sign drawn per block: randi gives 1 or 2, so 2 r - 3 is -1 or 1.
    offsets = [0; deg2rad(job.x) * (2 * randi(rs, 2, nLater, 1) - 3)];
else
    offsets = [0; -pi + (2 * pi) * rand(rs, nLater, 1)];
end
X = mimo.partcal.apply_offsets(clean, s.blocks, offsets);
X = X + mimo.signal.complex_noise(rs, size(X));
est = mimo.partcal.offsets_from_peak(X, s.x, s.blocks);
variants = {'known', mimo.partcal.remove_offsets(X, s.blocks, offsets)
    'ignore', X
    'est', mimo.partcal.remove_offsets(X, s.blocks, est)};
variants = add_overlap(variants, s, X);
end

function [variants, raw] = motion_data(rs, job, A, amp)
% The snapshot of moving targets (TDM motion phases, no hardware offset), corrected with
% the measured Doppler (raw), and the data of the motion variants.
s = job.setup;
mc = job.motion;
c0 = 299792458;
f = mimo.tdm.doppler_cycles(job.speeds, s.arr.nTx, mc.chirp_s, c0 / mc.freq_hz);
fMeasured = mimo.tdm.wrap_cycles(round_half_even(f(1) * mc.doppler_bins) / mc.doppler_bins);
phasors = zeros(numel(s.x), numel(f));
for i = 1:numel(f)
    phasors(:, i) = mimo.tdm.motion_phasor(s.arr, f(i));
end
X = (A .* phasors) * amp + mimo.signal.complex_noise(rs, [numel(s.x), 1]);
raw = mimo.tdm.correct(X, s.arr, fMeasured);
variants = {'ignore', raw};
if job.k == 1
    variants(end + 1, :) = {'known', mimo.tdm.correct(X, s.arr, f(1))};
end
variants(end + 1, :) = {'hyp', mimo.tdm.correct_with_hypotheses(X, s.arr, fMeasured, ...
    s.hypGrid)};
est = mimo.partcal.offsets_from_peak(raw, s.x, s.blocks);
variants(end + 1, :) = {'est', mimo.partcal.remove_offsets(raw, s.blocks, est)};
variants = add_overlap(variants, s, raw);
end

function variants = add_overlap(variants, s, X)
% The variant with the offsets from shared antennas, on layouts that have them.
if s.shared
    offsets = mimo.partcal.offsets_from_overlap(X, s.x, s.blocks);
    variants(end + 1, :) = {'overlap', mimo.partcal.remove_offsets(X, s.blocks, offsets)};
end
end

function [names, angles] = estimate_all(s, variants, raw, k)
% Angles (radians) of every method: the angle FFT (all variants but 'overlap') and
% ESPRIT on every variant, then RARE, ESPRIT in blocks and (s.joint) joint maximum
% likelihood on raw.
names = {};
angles = {};
for i = 1:size(variants, 1)
    v = variants{i, 1};
    Y = variants{i, 2};
    if ~strcmp(v, 'overlap')
        r = mimo.doa.bartlett(Y, k, 'positions', s.x);
        names{end + 1} = [v, '_fft']; %#ok<AGROW>
        angles{end + 1} = r.angles; %#ok<AGROW>
    end
    r = mimo.doa.esprit(Y(s.line, :), k, 'L', s.L);
    names{end + 1} = [v, '_esprit']; %#ok<AGROW>
    angles{end + 1} = r.angles; %#ok<AGROW>
end
blockOpts = {'positions', s.x, 'blocks', s.blocks, 'm', s.m, 'fb', s.fb};
r = mimo.partcal.rare(raw, k, blockOpts{:});
names{end + 1} = 'rare';
angles{end + 1} = r.angles;
r = mimo.partcal.esprit_in_blocks(raw, k, blockOpts{:});
names{end + 1} = 'block_esprit';
angles{end + 1} = r.angles;
if s.joint
    % raw is already corrected with the measured Doppler, so nothing is left to remove.
    names{end + 1} = 'joint_ml';
    angles{end + 1} = mimo.tdm.joint_wraps(raw, s.arr, 0, k);
end
end

function T = summarise(out, job)
% One row per method: the columns that name the point, then the Monte Carlo summary. The
% bootstrap stream sits 777 above the point seed.
s = job.setup;
rs = trial_stream(job.seed + 777, 1);
n = numel(out.names);
[rmseDeg, lo, hi, medAbs, failed] = deal(nan(n, 1));
for j = 1:n
    e = out.errs{j};
    rmseDeg(j) = mimo.eval.rmse(e);
    [lo(j), hi(j)] = mimo.eval.bootstrap_rmse(rs, e, 'nBoot', job.nBoot);
    medAbs(j) = median(abs(e(:)), 'omitnan');
    failed(j) = sum(~all(isfinite(e), 2));
end
[p, pLo, pHi] = deal(nan(n, 1));
if job.k == 2
    p = out.res(:) / job.trials;
    [pLo, pHi] = mimo.eval.wilson(out.res(:), job.trials);
end
T = table();
T.layout = repmat({s.layout}, n, 1);
if ischar(job.x)
    T.(job.xName) = repmat({job.x}, n, 1);
else
    T.(job.xName) = repmat(job.x, n, 1);
end
if strcmp(job.part, 'wraps_vs_separation')
    T.snr_db = repmat(job.snrDb, n, 1);
    T.separation_deg = repmat(job.sepDeg, n, 1);
end
T.targets = repmat(job.k, n, 1);
T.method = out.names(:);
T.trials = repmat(job.trials, n, 1);
T.rmse_deg = rmseDeg;
T.rmse_lo = lo;
T.rmse_hi = hi;
T.median_abs_deg = medAbs;
T.failed_trials = failed;
T.p_resolved = p;
T.p_lo = pLo;
T.p_hi = pHi;
T.crb_cal_deg = repmat(out.crbCalDeg, n, 1);
T.crb_offset_deg = repmat(out.crbOffDeg, n, 1);
if strcmp(job.part, 'speed')
    T.vmax_mps = repmat(job.vmax, n, 1);
end
end

function v = config_range(r)
% The values r.start, r.start + r.step, ... up to r.stop (inclusive, a row).
v = arange(r.start, r.stop + 1e-9, r.step);
end

function v = arange(start, stop, step)
% The points start + i step, i = 0, 1, ..., below stop (a row).
n = max(ceil((stop - start) / step), 0);
v = start + (0:n - 1) * step;
end

function r = round_half_even(v)
% Nearest integer, halves to the even neighbour (the Doppler bin of the measured peak).
r = round(v);
tie = abs(v - fix(v)) == 0.5;
r(tie) = 2 * round(v(tie) / 2);
end
