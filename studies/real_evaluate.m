function files = real_evaluate(mode, outRoot, part, action)
%REAL_EVALUATE  Every estimator on the recordings, raw and with the frozen chain, scored once.
%   files = real_evaluate('full', outRoot, 'all') scores the test days once, with the chain
%   frozen on the tuning days. It refuses to run when real/test_scored.json exists (under
%   outRoot or in the checkpoint folder of the run). It reads outRoot/real/frozen_chain.json
%   and checks its hash, that it matches configs/frozen_choices.json, and that the snapshot
%   file was made with the front-end settings the chain was frozen with. The scored rows
%   are the test-day rows whose frame number is divisible by test_score_frame_divisor of
%   configs/real.json (every third frame), a rule fixed before the test days were scored.
%   It writes under outRoot/real:
%     test_scores.csv           one row per estimator (mimo.doa.method_names) and data
%                               (raw, calibrated): rows, recordings, median absolute error
%                               against the label with its interval, 90th percentile with
%                               its interval, median signed error (bias_deg)
%     test_by_class.csv         median and 90th percentile of the absolute error for
%                               pedestrians, cyclists and cars
%     two_objects.csv           pairs of detections (SNR at least 20 dB, different frames or
%                               recordings) whose label separation lies within 1 degree of
%                               each separation, each scaled to unit norm and added; per
%                               separation, data and estimator: pairs, the share resolved
%                               (mimo.eval.resolved against the labels) and its Wilson
%                               interval; raw and calibrated use the same pairs
%     test_error_quantiles.csv  the absolute error at the 401 probabilities 0, 0.0025, ...,
%                               1 (mimo.eval.quantile), per estimator and data
%     demo_pairs.csv, demo_snapshots.csv   the example pairs of the tuning days (below)
%     test_scored.json          written last and copied to the checkpoint folder at once:
%                               the split scored, when, the hash of the frozen chain and of
%                               the front-end settings, the frame rule, the rows, the
%                               recordings scored and those left out because none of their
%                               scored frames has a label-matched detection, the time taken
%   Every estimator gets the antenna positions of the layout and one source per snapshot;
%   MUSIC and ESPRIT use the subarray length of the frozen settings and SBL learns its noise
%   power. Calibrated data are the snapshots corrected by the chain (mimo.real.apply_chain),
%   and the chain's angle scale acts on the calibrated estimates (mimo.real.map_angles).
%
%   files = real_evaluate('quick', outRoot, 'all') runs the same code on the tuning days
%   only, as a dry run of it: it never uses a test-day row and has no guard against
%   reruns. It scores every 10th of the rows (the pairs are drawn from all of them), draws
%   10 pairs per separation and resamples 200 times, and writes the same files under
%   outRoot/real (outRoot = reports/quick); its test_scored.json names the tuning split.
%   The frame rule keeps few tuning-day recordings (on most of them the every-third-frame
%   extraction does not start on a frame number divisible by 3), which is enough for a dry
%   run and is also where the demo pairs come from.
%
%   Demo pairs (both modes, tuning days, frozen chain): for each separation, widest first,
%   60 candidate pairs are drawn by the rule of the two-object pairs. The first candidate
%   is the example of that separation (role 'sweep'); at 10 degrees, the first candidate
%   that SBL and ESPRIT resolve and the angle FFT does not is the hero example (role
%   'hero', pairs_passed_over the candidates before it). demo_pairs.csv holds their
%   recordings, frames and labels and the two angles that the angle FFT, ESPRIT and SBL
%   report (NaN when a method reports fewer); demo_snapshots.csv the added snapshot
%   (antenna 1 to 8 and its x position), from which the figures compute the spectra.
%   pair_id counts from 1.
%
%   Intervals resample whole recordings (mimo.eval.cluster_bootstrap), 2000 times in 'full'
%   mode, from trial_stream(seed + 200, 1) for every estimator and data alike (median and
%   90th percentile too). The pairs of separation s come from trial_stream(seed + 300 + s,
%   1), the demo candidates from trial_stream(seed + 400 + s, 1); seed from real_settings.
%   The snapshots run in chunks of rows (real_settings rowsPerJob) and the pairs one job
%   per separation, through mimo.util.run_points; the files are written here, at the end.
%   The demo pairs are made first, so a failure there leaves the test days untouched.
%   files = real_evaluate(mode, outRoot, 'all', 'list') only returns the paths.
%   Theory: docs/01_theory.md, sections 1.5 to 1.10 and 1.16.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
if ~strcmp(char(part), 'all')
    error('real_evaluate:unknownPart', 'unknown part ''%s'', choose from: all', char(part));
end
names = {'test_scores.csv', 'test_by_class.csv', 'two_objects.csv', ...
    'test_error_quantiles.csv', 'demo_pairs.csv', 'demo_snapshots.csv', 'test_scored.json'};
[listOnly, files] = list_or_run(char(outRoot), 'real', names, char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
mode = char(mode);
outRoot = char(outRoot);
full = strcmp(mode, 'full');
if full && ~isempty(real_scored_marker(outRoot))
    error('real_evaluate:scored', ['the test days are already scored ', ...
        '(real/test_scored.json); they are scored once']);
end
t0 = tic;
cfg = real_settings(mode);
choices = mimo.util.config('frozen_choices');
realCfg = mimo.util.config('real');
[chain, frozen] = real_frozen_chain(fullfile(outRoot, 'real', 'frozen_chain.json'), choices);
split = 'tuning';
if full
    split = 'test';
end
D = real_data(unique({'tuning', split}));
if ~strcmp(D.info.settingsHash, frozen.settings.frontend_settings_sha256)
    error('real_evaluate:frontend', ['the snapshot file was made with other front-end ', ...
        'settings than the frozen chain']);
end
arr = mimo.array.load_layout(frozen.settings.array);
methods = mimo.doa.method_names();
ctx = struct('chain', chain, 'pos', arr.virtual, 'methods', {methods}, ...
    'opts', {estimator_opts(frozen.settings.estimators, methods)});
divisor = realCfg.test_score_frame_divisor;

% The demo pairs of the tuning days come first: they never depend on the scored rows.
[P, Z] = demo_pairs(every_kth_frame(D.tuning, divisor), ctx, cfg);

% The scored rows: every divisor-th frame; the quick run keeps every quickRowStep-th row.
E = every_kth_frame(D.(split), divisor);
if height(E.rows) == 0
    error('real_evaluate:noRows', 'no %s-day row to score', split);
end
left = setdiff(D.info.recordings(strcmp(D.info.splits, split)), E.rows.recording);
EY = mimo.real.apply_chain(chain, E.X, E.rows.doppler_cycles);
thE = deg2rad(E.rows.label_azimuth_deg);
rowStep = 1;
if ~full
    rowStep = cfg.quickRowStep;
end
T = E.rows(1:rowStep:end, :);
X = E.X(:, 1:rowStep:end);
Y = EY(:, 1:rowStep:end);
th = thE(1:rowStep:end);
n = height(T);
seps = cfg.pairSeparationsDeg;
jobs = {};
for s = 1:cfg.rowsPerJob:n
    idx = s:min(s + cfg.rowsPerJob - 1, n);
    jobs{end + 1} = struct('kind', 'rows', 'index', idx, 'X', X(:, idx), 'Y', Y(:, idx), ...
        'th', th(idx), 'pairs', zeros(0, 2), 'ctx', ctx); %#ok<AGROW>
end
% The pairs come from all scored frames (the quick run thins only the single-object rows).
[~, ~, recId] = unique(E.rows.recording);
eligible = E.rows.snr_db >= cfg.pairMinSnrDb;
for k = 1:numel(seps)
    rs = trial_stream(cfg.seed + 300 + seps(k), 1);
    ij = draw_pairs(rs, E.rows.label_azimuth_deg, recId, E.rows.frame, eligible, seps(k), ...
        cfg.pairTolDeg, cfg.pairsPerSeparation, cfg.pairTries);
    [cols, ~, local] = unique(ij(:));
    jobs{end + 1} = struct('kind', 'pairs', 'index', k, 'X', E.X(:, cols), ...
        'Y', EY(:, cols), 'th', thE(cols), 'pairs', reshape(local, [], 2), 'ctx', ctx); %#ok<AGROW>
end
out = mimo.util.run_points(@run_job, jobs, 'label', ['real_evaluate:', split]);
ang = nan(n, numel(methods), 2);
hits = zeros(numel(methods), 2, numel(seps));
nPairs = zeros(1, numel(seps));
for i = 1:numel(jobs)
    if strcmp(jobs{i}.kind, 'rows')
        ang(jobs{i}.index, :, :) = out{i};
    else
        hits(:, :, jobs{i}.index) = out{i};
        nPairs(jobs{i}.index) = size(jobs{i}.pairs, 1);
    end
end

tags = {'raw', 'calibrated'};
[S, B, Q] = score_tables(ang, th, T.recording, T.cls, methods, tags, cfg);
W = pair_table(hits, nPairs, seps, methods, tags);
tables = {S, B, W, Q, P, Z};
for i = 1:numel(tables)
    mimo.report.write_table(tables{i}, files{i});
    fprintf('real_evaluate: real/%s, %d rows\n', names{i}, height(tables{i}));
end
if full
    checkpoint_files(files(1:numel(tables)));
end

% The marker, last: from now on the test days are not scored again.
M = struct();
M.split = split;
M.dry_run = ~full;
M.scored_at = char(datetime('now', 'Format', 'yyyy-MM-dd''T''HH:mm:ss'));
M.frozen_sha256 = frozen.sha256;
M.frontend_settings_sha256 = frozen.settings.frontend_settings_sha256;
M.frame_rule = sprintf('frame number divisible by %d', divisor);
M.row_step = rowStep;
M.rows = n;
M.recordings = unique(T.recording);
M.recordings_left_out = left;
M.left_out_reason = 'no label-matched detection in the scored frames';
M.pair_rows = height(E.rows);
M.pairs_per_separation = cfg.pairsPerSeparation;
M.pairs_drawn = nPairs;
M.bootstrap_resamples = cfg.nBoot;
M.tables = names(1:numel(tables));
M.seconds = round(toc(t0));
mimo.report.write_json(M, files{end});
if full
    checkpoint_files(files(end));
end
fprintf(['real_evaluate: real/test_scored.json; %s days scored with the frozen chain ', ...
    '(%d rows, %d recordings) in %.1f min\n'], split, n, numel(M.recordings), toc(t0) / 60);
end

function opts = estimator_opts(est, methods)
% Name-value options of each estimator from the frozen settings.
opts = cell(size(methods));
for m = 1:numel(methods)
    switch methods{m}
        case 'music'
            opts{m} = {'L', est.music_L};
        case 'esprit'
            opts{m} = {'L', est.esprit_L};
        case 'sbl'
            if ~strcmp(est.sbl_noise, 'learned')
                error('real_evaluate:sblNoise', 'SBL learns the noise power on the recordings');
            end
            opts{m} = {};
        otherwise
            opts{m} = {};
    end
end
end

function E = every_kth_frame(S, divisor)
% The rows (and their snapshots) whose frame number is divisible by divisor.
keep = mod(S.rows.frame, divisor) == 0;
E = struct('rows', S.rows(keep, :), 'X', S.X(:, keep));
end

function P = draw_pairs(rs, thDeg, recId, frame, eligible, sep, tolDeg, nWanted, tries)
% Up to nWanted pairs (rows [i, j] of row indices) of eligible detections whose label
% separation is within tolDeg of sep and that do not share recording and frame: two
% different eligible rows are drawn at a time (randperm), at most tries * nWanted times.
idx = find(eligible);
P = zeros(0, 2);
if numel(idx) < 2
    return
end
drawn = 0;
while size(P, 1) < nWanted && drawn < tries * nWanted
    drawn = drawn + 1;
    k = randperm(rs, numel(idx), 2);
    i = idx(k(1));
    j = idx(k(2));
    if recId(i) == recId(j) && frame(i) == frame(j)
        continue
    end
    if abs(abs(thDeg(i) - thDeg(j)) - sep) <= tolDeg
        P(end + 1, :) = [i, j]; %#ok<AGROW>
    end
end
end

function z = added(Z, ij)
% Two snapshots (columns ij of Z), each scaled to unit norm, added.
z = Z(:, ij(1)) / norm(Z(:, ij(1))) + Z(:, ij(2)) / norm(Z(:, ij(2)));
end

function a = map_tag(ctx, t, a)
% The chain's angle scale, applied to the calibrated estimates (t = 2) only.
if t == 2
    a = mimo.real.map_angles(ctx.chain, a);
end
end

function out = run_job(job)
% One job: the single-object estimates of a chunk of rows, or the resolved counts of the
% pairs of one separation. It may run on a background thread: it draws no random numbers,
% prints nothing and writes nothing.
if strcmp(job.kind, 'rows')
    out = row_angles(job, job.ctx);
else
    out = pair_hits(job, job.ctx);
end
end

function ang = row_angles(job, ctx)
% Estimates (radians) for one source in every column, every method, raw (:, :, 1) and
% calibrated (:, :, 2); NaN where a method reports no angle.
Z = {job.X, job.Y};
nM = numel(ctx.methods);
ang = nan(size(job.X, 2), nM, 2);
for t = 1:2
    for m = 1:nM
        for c = 1:size(job.X, 2)
            r = mimo.doa.estimate(ctx.methods{m}, Z{t}(:, c), 1, 'positions', ctx.pos, ...
                ctx.opts{m}{:});
            if ~isempty(r.angles)
                ang(c, m, t) = map_tag(ctx, t, r.angles(1));
            end
        end
    end
end
end

function hits = pair_hits(job, ctx)
% Pairs resolved by each method (rows), raw and calibrated (columns).
Z = {job.X, job.Y};
nM = numel(ctx.methods);
hits = zeros(nM, 2);
for p = 1:size(job.pairs, 1)
    ij = job.pairs(p, :);
    truth = job.th(ij);
    for t = 1:2
        z = added(Z{t}, ij);
        for m = 1:nM
            r = mimo.doa.estimate(ctx.methods{m}, z, 2, 'positions', ctx.pos, ctx.opts{m}{:});
            hits(m, t) = hits(m, t) + mimo.eval.resolved(map_tag(ctx, t, r.angles), truth);
        end
    end
end
end

function [S, B, Q] = score_tables(ang, th, rec, cls, methods, tags, cfg)
% The scores, the scores by class and the error quantiles, one block per estimator and
% data (raw, calibrated), in that order.
nRec = numel(unique(rec));
q = cfg.quantiles(:);
[sRows, bRows, qParts] = deal({});
for m = 1:numel(methods)
    for t = 1:numel(tags)
        err = rad2deg(ang(:, m, t) - th);
        ab = abs(err);
        [lo, hi] = mimo.eval.cluster_bootstrap(trial_stream(cfg.seed + 200, 1), ab, rec, ...
            @median, 'nBoot', cfg.nBoot);
        [pLo, pHi] = mimo.eval.cluster_bootstrap(trial_stream(cfg.seed + 200, 1), ab, rec, ...
            @p90, 'nBoot', cfg.nBoot);
        sRows(end + 1, :) = {methods{m}, tags{t}, numel(ab), nRec, median(ab), lo, hi, ...
            p90(ab), pLo, pHi, median(err)}; %#ok<AGROW>
        for c = 1:size(cfg.classes, 1)
            in = cls == cfg.classes{c, 1};
            if any(in)
                bRows(end + 1, :) = {methods{m}, tags{t}, cfg.classes{c, 2}, sum(in), ...
                    median(ab(in)), p90(ab(in))}; %#ok<AGROW>
            end
        end
        qParts(end + 1, :) = {repmat(methods(m), numel(q), 1), ...
            repmat(tags(t), numel(q), 1), q, reshape(mimo.eval.quantile(ab, q), [], 1)}; %#ok<AGROW>
    end
end
S = rows_table(sRows, {'estimator', 'data', 'rows', 'recordings', 'median_abs_deg', ...
    'median_lo', 'median_hi', 'p90_abs_deg', 'p90_lo', 'p90_hi', 'bias_deg'});
B = rows_table(bRows, {'estimator', 'data', 'class', 'rows', 'median_abs_deg', ...
    'p90_abs_deg'});
Q = table(vertcat(qParts{:, 1}), vertcat(qParts{:, 2}), vertcat(qParts{:, 3}), ...
    vertcat(qParts{:, 4}), 'VariableNames', {'estimator', 'data', 'quantile', ...
    'abs_error_deg'});
end

function v = p90(x)
% 90th percentile (mimo.eval.quantile).
v = mimo.eval.quantile(x, 0.9);
end

function W = pair_table(hits, nPairs, seps, methods, tags)
% One row per separation, data and estimator: pairs, share resolved, Wilson interval.
rows = {};
for k = 1:numel(seps)
    n = nPairs(k);
    for t = 1:numel(tags)
        for m = 1:numel(methods)
            h = hits(m, t, k);
            [lo, hi] = mimo.eval.wilson(h, n);
            rows(end + 1, :) = {seps(k), tags{t}, methods{m}, n, h / n, lo, hi}; %#ok<AGROW>
        end
    end
end
W = rows_table(rows, {'separation_deg', 'data', 'estimator', 'pairs', 'p_resolved', ...
    'p_lo', 'p_hi'});
end

function T = rows_table(rows, names)
% A table from a cell array with one line per row (text or numeric scalars); no rows give
% an empty table with these columns.
if isempty(rows)
    rows = cell(0, numel(names));
end
T = cell2table(rows, 'VariableNames', names);
end

function [P, Z] = demo_pairs(E, ctx, cfg)
% The example pairs of the tuning days (see the help): demo_pairs.csv and
% demo_snapshots.csv as tables.
T = E.rows;
Y = mimo.real.apply_chain(ctx.chain, E.X, T.doppler_cycles);
th = deg2rad(T.label_azimuth_deg);
[~, ~, recId] = unique(T.recording);
eligible = T.snr_db >= cfg.pairMinSnrDb;
shown = {'fft', 'esprit', 'sbl'};
[rows, snaps] = deal({});
heroFound = false;
for sep = sort(cfg.pairSeparationsDeg, 'descend')
    rs = trial_stream(cfg.seed + 400 + sep, 1);
    cands = draw_pairs(rs, T.label_azimuth_deg, recId, T.frame, eligible, sep, ...
        cfg.pairTolDeg, cfg.demoCandidates, cfg.pairTries);
    if isempty(cands)
        continue
    end
    ij = cands(1, :);
    z = added(Y, ij);
    res = demo_estimates(z, th(ij), ctx, shown);
    [rows{end + 1}, snaps{end + 1}] = demo_row(numel(rows) + 1, 'sweep', sep, 0, ij, z, ...
        res, T, ctx); %#ok<AGROW>
    if sep ~= cfg.heroSepDeg
        continue
    end
    for rank = 0:size(cands, 1) - 1
        ij = cands(rank + 1, :);
        z = added(Y, ij);
        res = demo_estimates(z, th(ij), ctx, shown);
        if res.ok(strcmp(shown, 'sbl')) && res.ok(strcmp(shown, 'esprit')) && ...
                ~res.ok(strcmp(shown, 'fft'))
            [rows{end + 1}, snaps{end + 1}] = demo_row(numel(rows) + 1, 'hero', sep, rank, ...
                ij, z, res, T, ctx); %#ok<AGROW>
            heroFound = true;
            break
        end
    end
end
if ~heroFound
    error('real_evaluate:hero', ['no hero pair at %g deg among the %d candidates (SBL and ', ...
        'ESPRIT resolve, the angle FFT does not)'], cfg.heroSepDeg, cfg.demoCandidates);
end
names = {'pair_id', 'role', 'separation_deg', 'pairs_passed_over', 'recording_1', ...
    'frame_1', 'label_1_deg', 'recording_2', 'frame_2', 'label_2_deg'};
for k = 1:numel(shown)
    names = [names, strcat(shown{k}, {'_1_deg', '_2_deg', '_resolved'})]; %#ok<AGROW>
end
P = rows_table(vertcat(rows{:}), names);
Z = vertcat(snaps{:});
end

function res = demo_estimates(z, truth, ctx, shown)
% Two-source estimates of the shown methods for one added pair (sorted, radians, angle
% scale applied) and whether each resolves the pair.
res = struct('est', {cell(1, numel(shown))}, 'ok', false(1, numel(shown)));
for k = 1:numel(shown)
    m = find(strcmp(ctx.methods, shown{k}), 1);
    r = mimo.doa.estimate(shown{k}, z, 2, 'positions', ctx.pos, ctx.opts{m}{:});
    res.est{k} = sort(map_tag(ctx, 2, r.angles));
    res.ok(k) = mimo.eval.resolved(res.est{k}, truth);
end
end

function [row, snap] = demo_row(id, role, sep, rank, ij, z, res, T, ctx)
% One line of demo_pairs.csv (a cell row) and the added snapshot of the pair (a table).
row = {id, role, sep, rank, T.recording{ij(1)}, T.frame(ij(1)), ...
    T.label_azimuth_deg(ij(1)), T.recording{ij(2)}, T.frame(ij(2)), ...
    T.label_azimuth_deg(ij(2))};
for k = 1:numel(res.est)
    est = rad2deg(res.est{k});
    est(end + 1:2) = NaN;
    row = [row, {est(1), est(2), double(res.ok(k))}]; %#ok<AGROW>
end
nAnt = numel(z);
snap = table(repmat(id, nAnt, 1), (1:nAnt).', ctx.pos(:, 1), real(z), imag(z), ...
    'VariableNames', {'pair_id', 'antenna', 'x_half_wavelengths', 're', 'im'});
end

function checkpoint_files(files)
% Copy finished files that lie in the repository to the checkpoint folder.
rel = cellfun(@real_relative, files, 'UniformOutput', false);
rel = rel(~cellfun(@isempty, rel));
if ~isempty(rel)
    mimo.util.checkpoint(rel);
end
end
