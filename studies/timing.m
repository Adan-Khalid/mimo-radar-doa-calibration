function files = timing(mode, outRoot, part, action)
%TIMING  Run time of one call of each estimator, for several array sizes.
%   files = timing(mode, outRoot, 'all') times every estimator of the estimator study
%   (configs/studies/estimators.json) on half-wavelength lines of 8, 16 and 32 antennas,
%   with 1 and 16 snapshots of two sources at the angles of the SNR sweep
%   (rmse_vs_snr.angles_deg) and 20 dB per antenna, and writes
%   outRoot/runtime/runtime.csv; files is its path (a 1 x 1 cell).
%   files = timing(mode, outRoot, 'all', 'list') only returns the path.
%
%   Each method runs with the settings of the accuracy study scaled to the array: MUSIC
%   and ESPRIT with the configured share of the antennas as subarray length (6 of 8, so
%   3M/4), SBL handling the noise power as configured (sim_estimators_opts). One call on
%   other data warms the code up; then every repeat (25 in 'full' mode, 5 in 'quick'
%   mode) draws new snapshots, repeat r from trial_stream(cfg.seed, r) so every method
%   meets the same data, and times one call with tic and toc, the drawing left out.
%   The calls run one after another in this session, never on background threads, so no
%   other job disturbs them. Run times depend on the machine and on its load; the machine
%   column records the computation threads in use.
%
%   Columns: method, n_antennas, snapshots, repeats, median_ms and p90_ms (the median
%   and the 90th percentile of the call times in milliseconds, mimo.eval.quantile) and
%   machine (the processor name and the number of computation threads, nothing else).
%   Theory: docs/01_theory.md, sections 1.5 to 1.9.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
part = char(part);
if ~strcmp(part, 'all')
    error('timing:unknownPart', 'unknown part ''%s'', choose from: all', part);
end
[listOnly, files] = list_or_run(char(outRoot), 'runtime', 'runtime.csv', char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/estimators');
sizes = [8, 16, 32];
nSnapshots = [1, 16];
snrDb = 20;
repeats = 25;
if strcmp(char(mode), 'quick')
    repeats = 5;
end
names = cellstr(cfg.methods(:)).';
th = deg2rad(cfg.rmse_vs_snr.angles_deg(:).');
machine = machine_text();
nRows = numel(sizes) * numel(nSnapshots) * numel(names);
[methodCol, nAnt, nSnap] = deal(cell(nRows, 1), zeros(nRows, 1), zeros(nRows, 1));
[medianMs, p90Ms] = deal(zeros(nRows, 1));
row = 0;
t0 = tic;
for m = sizes
    pos = mimo.array.ula(m);
    A = mimo.array.steering(pos, th);
    for n = nSnapshots
        for j = 1:numel(names)
            opts = sim_estimators_opts(cfg, names{j}, m);
            times = call_times(names{j}, A, pos, numel(th), n, snrDb, opts, cfg.seed, ...
                repeats);
            row = row + 1;
            methodCol{row} = names{j};
            nAnt(row) = m;
            nSnap(row) = n;
            medianMs(row) = 1e3 * median(times);
            p90Ms(row) = 1e3 * mimo.eval.quantile(times, 0.9);
            fprintf('timing all: %s, %d antennas, %d snapshot(s): median %.2f ms, %.1f s\n', ...
                names{j}, m, n, medianMs(row), toc(t0));
        end
    end
end
T = table(methodCol, nAnt, nSnap, repmat(repeats, nRows, 1), medianMs, p90Ms, ...
    repmat({machine}, nRows, 1), 'VariableNames', {'method', 'n_antennas', 'snapshots', ...
    'repeats', 'median_ms', 'p90_ms', 'machine'});
mimo.report.write_table(T, files{1});
fprintf('timing all: %d rows written to runtime/runtime.csv in %.1f s\n', height(T), toc(t0));
end

function times = call_times(name, A, pos, k, n, snrDb, opts, seed, repeats)
% Seconds taken by each of the repeated calls of one estimator, each on new snapshots
% (one snapshot: constant-modulus waveforms; more: circular Gaussian waveforms).
deterministic = n == 1;
warm = trial_stream(seed, repeats + 1);
X = mimo.signal.snapshots(warm, A, n, snrDb, 'deterministic', deterministic);
[~] = mimo.doa.estimate(name, X, k, 'positions', pos, opts{:});
times = zeros(repeats, 1);
for r = 1:repeats
    X = mimo.signal.snapshots(trial_stream(seed, r), A, n, snrDb, ...
        'deterministic', deterministic);
    t0 = tic;
    [~] = mimo.doa.estimate(name, X, k, 'positions', pos, opts{:});
    times(r) = toc(t0);
end
end

function txt = machine_text()
% The processor name and the number of computation threads, for example
% 'Intel64 Family 6 Model 158 Stepping 10, GenuineIntel, 2 threads'. The name comes from
% PROCESSOR_IDENTIFIER (Windows) or the model name line of /proc/cpuinfo (Linux).
name = strtrim(getenv('PROCESSOR_IDENTIFIER'));
if isempty(name)
    name = cpuinfo_model();
end
name = strtrim(regexprep(name, '["\s]+', ' '));
if isempty(name)
    name = 'unknown processor';
end
txt = sprintf('%s, %d threads', name, maxNumCompThreads);
end

function name = cpuinfo_model()
% The value of the first 'model name' line of /proc/cpuinfo, or '' if there is none.
name = '';
fid = fopen('/proc/cpuinfo', 'r');
if fid < 0
    return
end
closer = onCleanup(@() fclose(fid));
txtLine = fgetl(fid);
while ischar(txtLine)
    tok = regexp(txtLine, '^model name\s*:\s*(.*)$', 'tokens', 'once');
    if ~isempty(tok)
        name = tok{1};
        break
    end
    txtLine = fgetl(fid);
end
delete(closer);
end
