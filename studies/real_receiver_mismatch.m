function files = real_receiver_mismatch(mode, outRoot, part, action)
%REAL_RECEIVER_MISMATCH  Is the transmitter offset the front end measured mostly receiver mismatch?
%   The front end corrects a phase jump between virtual antennas 4 and 5 (first
%   transmitter with receiver 4, second transmitter with receiver 1) as an offset between
%   the transmitters. Antennas 4 and 5 also belong to different receivers, so a phase
%   difference between receivers 1 and 4 enters the same jump. Hypothesis: most of the
%   jump is that receiver difference, and the offset between the transmitters is small.
%
%   Criteria, fixed before the check was run:
%     C1  the transmit kron receive picture holds: the four second-minus-first transmitter
%         channel phase differences d (one per receiver) span less than 0.15 rad, on the
%         tuning days and on the test days;
%     C2  on the test days, removing the receiver phases fitted on the tuning days at
%         least halves the mean jump, and the 95 % interval of the reduction excludes 0.
%   The hypothesis is supported only if both hold. This is a hardware check of the
%   recordings, not a score, and it chooses nothing.
%
%   files = real_receiver_mismatch(mode, outRoot, 'all') uses the detections with an SNR of
%   at least 20 dB, moving, with |label azimuth| at most 40 degrees (real_settings), fits
%   one gain per virtual channel to their label angles (mimo.real.fit_gains), splits it
%   into the transmitter offset and the receiver phases (mimo.real.split_phases) and
%   measures the mean jump (circular mean of mimo.real.jump_statistic) as it is, with the
%   receiver phases removed and with the transmitter offset removed. It writes under
%   outRoot/real:
%     receiver_mismatch.csv   one row per data set: data, detections, recordings, then
%                             each statistic (tx_offset, rx1_minus_rx4, d_span, jump,
%                             jump_rx_removed, jump_tx_removed, reduction = |jump| -
%                             |jump_rx_removed|, d_rx1 to d_rx4) as <name>_rad with its
%                             interval <name>_lo, <name>_hi, then rx2_phase_rad to
%                             rx4_phase_rad (relative to receiver 1)
%     receiver_mismatch.json  the criteria, C1_holds, C2_holds, supported, the selection
%                             and the scope
%   Rows: 'tuning' in both modes; in 'full' mode also 'test, receivers from tuning days'
%   (the tuning-day phases applied unchanged to the test days; the phase columns, not
%   estimated from these data, are NaN) and 'test, refitted' (refitted on the test days,
%   only to see that the phases are stable). The quick run has the tuning row only, so it
%   cannot judge the criteria; its JSON leaves them null.
%   files = real_receiver_mismatch(mode, outRoot, 'all', 'list') only returns the paths.
%
%   Intervals resample whole recordings (mimo.eval.cluster_bootstrap), 2000 times in 'full'
%   mode, 200 in 'quick' mode, from trial_stream(seed + 11, 1) for the tuning row, seed +
%   12 and seed + 13 for the two test rows (seed from real_settings); all statistics of a
%   row share its stream, so they come from the same resamples. Each statistic of each
%   row is one job of mimo.util.run_points; the files are written here, at the end.
%   Theory: docs/01_theory.md, sections 1.3, 1.11, 1.12 and 1.16.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
if ~strcmp(char(part), 'all')
    error('real_receiver_mismatch:unknownPart', 'unknown part ''%s'', choose from: all', ...
        char(part));
end
[listOnly, files] = list_or_run(char(outRoot), 'real', ...
    {'receiver_mismatch.csv', 'receiver_mismatch.json'}, char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
t0 = tic;
mode = char(mode);
full = strcmp(mode, 'full');
cfg = real_settings(mode);
mm = cfg.mismatch;
choices = mimo.util.config('frozen_choices');
arr = mimo.array.load_layout(choices.array);
if arr.nTx ~= 2
    error('real_receiver_mismatch:layout', 'the check is written for two transmitters');
end
splits = {'tuning'};
if full
    splits{end + 1} = 'test';
end
D = real_data(splits);
data = struct('tuning', select(D.tuning, mm));
sets = {'tuning', 'tuning', [], cfg.seed + 11};
if full
    data.test = select(D.test, mm);
    fixed = phases(data.tuning, arr);  % tuning-day phases, applied unchanged to the test days
    sets(end + 1, :) = {'test, receivers from tuning days', 'test', fixed, cfg.seed + 12};
    sets(end + 1, :) = {'test, refitted', 'test', [], cfg.seed + 13};
end

keys = {'tx_offset', 'rx1_minus_rx4', 'd_span', 'jump', 'jump_rx_removed', ...
    'jump_tx_removed', 'reduction', 'd_rx1', 'd_rx2', 'd_rx3', 'd_rx4'};
est = cell(size(sets, 1), 1);
jobs = {};
for r = 1:size(sets, 1)
    x = data.(sets{r, 2});
    est{r} = summary(x.X, x.th, arr, sets{r, 3});
    for k = 1:numel(keys)
        if isfinite(est{r}.(keys{k}))
            jobs{end + 1} = struct('row', r, 'key', keys{k}, 'seed', sets{r, 4}, ...
                'nBoot', cfg.nBoot, 'X', x.X, 'th', x.th, 'rec', {x.rec}, 'arr', arr, ...
                'fixed', sets{r, 3}); %#ok<AGROW>
        end
    end
end
out = mimo.util.run_points(@run_job, jobs, 'label', 'real_receiver_mismatch');
lo = nan(size(sets, 1), numel(keys));
hi = lo;
for i = 1:numel(jobs)
    k = strcmp(keys, jobs{i}.key);
    lo(jobs{i}.row, k) = out{i}(1);
    hi(jobs{i}.row, k) = out{i}(2);
end

T = table(sets(:, 1), 'VariableNames', {'data'});
T.detections = cellfun(@(s) numel(data.(s).th), sets(:, 2));
T.recordings = cellfun(@(s) numel(unique(data.(s).rec)), sets(:, 2));
for k = 1:numel(keys)
    T.([keys{k}, '_rad']) = cellfun(@(e) e.(keys{k}), est);
    T.([keys{k}, '_lo']) = lo(:, k);
    T.([keys{k}, '_hi']) = hi(:, k);
end
for r = 2:arr.nRx
    name = sprintf('rx%d_phase', r);
    T.([name, '_rad']) = cellfun(@(e) e.(name), est);
end
mimo.report.write_table(T, files{1});
fprintf('real_receiver_mismatch: real/receiver_mismatch.csv, %d rows\n', height(T));

V = struct();
V.criteria = struct('C1', sprintf('d span < %g rad on tuning and test days', mm.c1SpanRad), ...
    'C2', ['test days: tuning-day receiver phases at least halve the jump; interval of ', ...
    'the reduction excludes zero']);
if full
    tuning = strcmp(T.data, 'tuning');
    refit = strcmp(T.data, 'test, refitted');
    pred = strcmp(T.data, 'test, receivers from tuning days');
    c1 = T.d_span_rad(tuning) < mm.c1SpanRad && T.d_span_rad(refit) < mm.c1SpanRad;
    c2 = abs(T.jump_rx_removed_rad(pred)) <= 0.5 * abs(T.jump_rad(pred)) && ...
        T.reduction_lo(pred) > 0;
    [V.C1_holds, V.C2_holds, V.supported] = deal(c1, c2, c1 && c2);
    scope = 'tuning and test days';
else
    [V.C1_holds, V.C2_holds, V.supported] = deal(NaN);
    scope = 'tuning days only (quick run): the criteria need the test days and are not judged';
end
V.selection = sprintf('SNR >= %g dB, moving, |label azimuth| <= %g deg', mm.minSnrDb, ...
    mm.maxAbsAzDeg);
V.scope = scope;
mimo.report.write_json(V, files{2});
if full
    fprintf(['real_receiver_mismatch: real/receiver_mismatch.json, C1 %d, C2 %d, ', ...
        'supported %d; %.1f s\n'], V.C1_holds, V.C2_holds, V.supported, toc(t0));
else
    fprintf(['real_receiver_mismatch: real/receiver_mismatch.json (tuning days only, ', ...
        'criteria not judged); %.1f s\n'], toc(t0));
end
end

function x = select(S, mm)
% The detections of the check: SNR at least mm.minSnrDb, moving, |label azimuth| at most
% mm.maxAbsAzDeg.
T = S.rows;
keep = T.snr_db >= mm.minSnrDb & logical(T.moving) & ...
    abs(T.label_azimuth_deg) <= mm.maxAbsAzDeg;
if ~any(keep)
    error('real_receiver_mismatch:noRows', 'no detection meets the selection of the check');
end
x = struct('X', S.X(:, keep), 'th', deg2rad(T.label_azimuth_deg(keep)), ...
    'rec', {T.recording(keep)});
end

function f = phases(x, arr)
% Transmitter offset and receiver phases from one gain per virtual channel.
g = mimo.real.fit_gains(x.X, x.th, arr.virtual, false, 'nTx', arr.nTx, 'nRx', arr.nRx);
f = mimo.real.split_phases(g, 'nTx', arr.nTx, 'nRx', arr.nRx);
end

function s = summary(X, th, arr, fixed)
% The statistics of one data set. With fixed phases (from another data set) the jumps use
% those, and the statistics of the phases themselves are NaN: they are not estimated
% from X.
own = isempty(fixed);
if own
    f = phases(struct('X', X, 'th', th), arr);
else
    f = fixed;
end
n = arr.nRx;
rx = exp(1j * [f.rxPhase, f.rxPhase]).';
Xt = X;
Xt(n + 1:end, :) = Xt(n + 1:end, :) * exp(-1j * f.txOffset);
s = struct();
s.jump = circ_mean(mimo.real.jump_statistic(X, 'nRx', n));
s.jump_rx_removed = circ_mean(mimo.real.jump_statistic(X ./ rx, 'nRx', n));
s.jump_tx_removed = circ_mean(mimo.real.jump_statistic(Xt, 'nRx', n));
s.reduction = abs(s.jump) - abs(s.jump_rx_removed);
if own
    u = unwrap(f.d);
    s.tx_offset = f.txOffset;
    s.rx1_minus_rx4 = f.rxPhase(1) - f.rxPhase(end);
    s.d_span = max(u) - min(u);
    d = f.d;
    rxPhase = f.rxPhase;
else
    [s.tx_offset, s.rx1_minus_rx4, s.d_span] = deal(NaN);
    d = nan(1, n);
    rxPhase = nan(1, n);
end
for r = 1:n
    s.(sprintf('d_rx%d', r)) = d(r);
    s.(sprintf('rx%d_phase', r)) = rxPhase(r);
end
end

function a = circ_mean(x)
% Circular mean of angles (radians).
a = angle(mean(exp(1j * x(:))));
end

function out = run_job(job)
% The interval of one statistic of one data set. It may run on a background thread: it
% draws only from its own stream, prints nothing and writes nothing.
rs = trial_stream(job.seed, 1);
stat = @(idx) statistic(job, idx);
[lo, hi] = mimo.eval.cluster_bootstrap(rs, (1:numel(job.th)).', job.rec, stat, ...
    'nBoot', job.nBoot);
out = [lo, hi];
end

function v = statistic(job, idx)
% One statistic of the detections idx.
s = summary(job.X(:, idx), job.th(idx), job.arr, job.fixed);
v = s.(job.key);
end
