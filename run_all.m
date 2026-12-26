function run_all(mode, opts)
%RUN_ALL  Run the project end to end: design table, tests, studies, figures, checks.
%   run_all('quick') runs in base MATLAB without the recordings, in minutes: the design
%   table, the fast tests, every simulation study with few trials, the real-data studies
%   on the tuning days if data/export/mimo_snapshots.mat is present, and the figures.
%   Results go to reports/quick/ (a smoke run, not the published numbers) and are packed
%   into quick_results.zip.
%
%   run_all('full') runs everything with the trial counts of configs/studies/*.json:
%   the front end over the recordings (when they are unpacked, see data/README.md),
%   every study, the run times, the test-day scoring (once) and the figures, into
%   reports/ and assets/, packed into full_results.zip.
%
%   Each step is resumable. A step writes its outputs and then a marker
%   (reports/state/<mode>/<step>.json) with a hash of its inputs: the code and configs it
%   depends on and the mode. A later run skips a step whose marker matches, so an
%   interrupted run continues where it stopped. reports/logs/progress.csv gets one row
%   per step with its status and duration; reports/logs/run_<mode>.txt keeps the log.
%
%   Options (name-value):
%     'force'        cell of step names to run again
%     'stopOnError'  stop at the first failed step (default false: run the others)
%     'fetch'        true lets the full run download the recordings, one at a time
%                    (studies/real_fetch.m, about 10 GB in all); default false
%     'dataRoot'     folder for the recordings (default: configs/recordings.json, which
%                    means fullfile(tempdir, 'radar_data'))
%     'checkpoint'   folder that keeps a copy of every finished step's small outputs,
%                    so a new session with a fresh copy of the code continues from there.
%                    'auto' (default) uses /MATLAB Drive/mimo_ckpt in MATLAB Online and
%                    none elsewhere; '' turns it off. The zipped results go there too.
%     'threads'      computation threads (default: all in MATLAB Online, 2 elsewhere)
%     'workers'      background threads for independent sweep points and recordings
%                    (default: the number of threads in MATLAB Online, 1 elsewhere)
%   Base MATLAB only.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})} = 'quick'
    opts.force cell = {}
    opts.stopOnError (1, 1) logical = false
    opts.fetch (1, 1) logical = false
    opts.dataRoot (1, :) char = ''
    opts.checkpoint (1, :) char = 'auto'
    opts.threads (1, 1) double = NaN
    opts.workers (1, 1) double = NaN
end
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root, 'src'), fullfile(root, 'studies'), fullfile(root, 'design'));
isOnline = mimo.util.online();
threads = opts.threads;
if isnan(threads)
    threads = maxNumCompThreads;
    if ~isOnline
        threads = min(threads, 2);
    end
end
workers = opts.workers;
if isnan(workers)
    workers = 1;
    if isOnline
        workers = threads;
    end
end
ckpt = opts.checkpoint;
if strcmp(ckpt, 'auto')
    ckpt = '';
    if isOnline
        ckpt = fullfile('/MATLAB Drive', 'mimo_ckpt');
    end
end
if ~isempty(opts.dataRoot)
    setenv('MIMO_DATA_ROOT', opts.dataRoot);
end
previousThreads = maxNumCompThreads(threads);
setappdata(0, 'mimo_workers', workers);
setappdata(0, 'mimo_checkpoint', ckpt);
restorer = onCleanup(@() reset_session(previousThreads));

if strcmp(mode, 'quick')
    outRoot = fullfile(root, 'reports', 'quick');
else
    outRoot = fullfile(root, 'reports');
end
logDir = fullfile(root, 'reports', 'logs');
stateDir = fullfile(root, 'reports', 'state', mode);
make_folder(logDir);
make_folder(stateDir);
restored = mimo.util.checkpoint_restore(ckpt);
logFile = fullfile(logDir, sprintf('run_%s.txt', mode));
diary('off');
diary(logFile);
cleaner = onCleanup(@() finish_log(logFile, root, ckpt));

ctx = struct('root', root, 'mode', mode, 'outRoot', outRoot, 'fetch', opts.fetch, ...
    'checkpoint', ckpt);
steps = step_list(ctx);
fprintf(['\nrun_all(''%s''), %s, %d steps, %d threads, %d workers, checkpoint %s, ', ...
    '%d files restored\n'], mode, char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
    numel(steps), threads, workers, on_off(ckpt), restored);
failed = {};
for i = 1:numel(steps)
    st = steps(i);
    if ~any(strcmp(st.modes, mode))
        continue
    end
    inputHash = hash_inputs(root, st.inputs, mode);
    markerRel = ['reports/state/', mode, '/', regexprep(st.name, '[^\w]', '_'), '.json'];
    marker = fullfile(root, markerRel);
    outputs = st.outputs(ctx);
    % A step with no outputs in the repository (the download) checks its own state.
    if ~isempty(outputs) && ~any(strcmp(opts.force, st.name)) && ...
            is_done(marker, inputHash) && outputs_exist(root, outputs)
        fprintf('[%2d] %-34s up to date\n', i, st.name);
        log_progress(logDir, mode, st.name, 'up to date', 0, '');
        continue
    end
    [ready, why] = st.ready(ctx);
    if ~ready
        fprintf('[%2d] %-34s skipped: %s\n', i, st.name, why);
        log_progress(logDir, mode, st.name, 'not run', 0, why);
        continue
    end
    fprintf('[%2d] %-34s running ...\n', i, st.name);
    t0 = tic;
    try
        st.run(ctx);
        outputs = st.outputs(ctx);
        missing = missing_outputs(root, outputs);
        if ~isempty(missing)
            error('run_all:missingOutput', 'step wrote no %s', strjoin(missing, ', '));
        end
        seconds = toc(t0);
        if ~isempty(outputs)
            mimo.report.write_json(struct('step', st.name, 'mode', mode, ...
                'input_hash', inputHash, 'seconds', round(seconds, 1), 'finished', ...
                char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss'))), marker);
        end
        fprintf('[%2d] %-34s done in %s\n', i, st.name, duration_text(seconds));
        log_progress(logDir, mode, st.name, 'done', seconds, '');
        mimo.util.checkpoint([outputs(:).', {markerRel, 'reports/logs/progress.csv', ...
            ['reports/logs/run_', mode, '.txt']}]);
    catch err
        seconds = toc(t0);
        note = error_text(err, root);
        fprintf(2, '[%2d] %-34s FAILED after %s: %s\n', i, st.name, duration_text(seconds), note);
        log_progress(logDir, mode, st.name, 'failed', seconds, note);
        mimo.util.checkpoint({'reports/logs/progress.csv'});
        failed{end + 1} = st.name; %#ok<AGROW>
        if opts.stopOnError
            break
        end
    end
end
if isempty(failed)
    fprintf('run_all(''%s'') finished: every step done or up to date\n', mode);
else
    fprintf(2, 'run_all(''%s'') finished with %d failed step(s): %s\n', mode, numel(failed), ...
        strjoin(failed, ', '));
end
diary('off');
finish_log(logFile, root, ckpt);
problems = mimo.report.check_outputs({'reports/logs'}, root);
if ~isempty(problems)
    disp(problems);
    fprintf(2, 'the logs need a look before they are published (see above)\n');
end
mimo.util.checkpoint({'reports/logs/progress.csv', ['reports/logs/run_', mode, '.txt']});
pack_results(root, mode, ckpt);
end

function steps = step_list(ctx)
% One row per step: name, modes, inputs (paths hashed for resuming), outputs, readiness.
always = @(~) deal(true, '');
% Only the private helpers a group of studies calls are hashed, so editing a real-data
% helper does not rerun the simulations.
shared = strcat('studies/private/', {'list_or_run.m', 'out_file.m', 'trial_stream.m', ...
    'trials_for.m'});
realHelpers = strcat('studies/private/', {'real_data.m', 'real_frozen_chain.m', ...
    'real_relative.m', 'real_scored_marker.m', 'real_settings.m', 'real_snapshot_file.m'});
src = @(varargin) [{'src/+mimo/+util', 'src/+mimo/+array', 'configs/arrays.json'}, shared, ...
    varargin];
steps = struct('name', {}, 'modes', {}, 'inputs', {}, 'outputs', {}, 'ready', {}, 'run', {});
steps(end + 1) = make_step('design', {'quick', 'full'}, ...
    {'design', 'configs/radar.json', 'configs/arrays.json', 'configs/bumper.json'}, ...
    @(c) {fullfile(rel_out(c), 'design', 'design_table.csv')}, always, ...
    @(c) design_calculations(fullfile(c.outRoot, 'design', 'design_table.csv')));
steps(end + 1) = make_step('tests', {'quick', 'full'}, {'src', 'tests', 'configs'}, ...
    @(c) {fullfile(rel_out(c), 'tests', 'test_results.csv')}, always, @run_tests);
simParts = {
    'sim_estimators', {'settings_choice', 'rmse_vs_snr', 'rmse_vs_snapshots', 'resolution', ...
    'resolution_vs_phase'}, ...
    src('src/+mimo/+signal', 'src/+mimo/+doa', 'src/+mimo/+bounds', 'src/+mimo/+eval', ...
    'configs/studies/estimators.json', 'studies/private/sim_estimators_opts.m')
    'sim_tdm', {'all'}, src('src/+mimo/+tdm', 'src/+mimo/+doa', 'src/+mimo/+signal', ...
    'src/+mimo/+eval', 'configs/studies/tdm.json')
    'sim_imperfections', {'all'}, src('src/+mimo/+impair', 'src/+mimo/+doa', ...
    'src/+mimo/+signal', 'src/+mimo/+eval', 'configs/studies/calibration.json')
    'sim_calibration', {'vs_pilots', 'vs_snr', 'unstructured_truth'}, src('src/+mimo/+impair', ...
    'src/+mimo/+calib', 'src/+mimo/+doa', 'src/+mimo/+signal', 'src/+mimo/+eval', ...
    'configs/studies/calibration.json')
    'sim_bumper', {'transmission', 'error', 'calibration'}, src('src/+mimo/+bumper', ...
    'src/+mimo/+calib', 'src/+mimo/+doa', 'src/+mimo/+signal', 'src/+mimo/+eval', ...
    'configs/bumper.json', 'configs/studies/bumper.json')
    'sim_partcal', {'bounds', 'offset', 'snr', 'speed', 'wraps', 'wraps_vs_separation'}, ...
    src('src/+mimo/+partcal', ...
    'src/+mimo/+tdm', 'src/+mimo/+doa', 'src/+mimo/+bounds', 'src/+mimo/+signal', ...
    'src/+mimo/+eval', 'configs/studies/partcal.json')
    'timing', {'all'}, src('src/+mimo/+doa', 'src/+mimo/+signal', 'src/+mimo/+eval', ...
    'configs/studies/estimators.json', 'studies/private/sim_estimators_opts.m')
    };
for i = 1:size(simParts, 1)
    study = simParts{i, 1};
    parts = simParts{i, 2};
    for j = 1:numel(parts)
        name = study;
        if ~strcmp(parts{j}, 'all')
            name = [study, ':', parts{j}];
        end
        steps(end + 1) = make_step(name, {'quick', 'full'}, ...
            [simParts{i, 3}, {['studies/', study, '.m']}], ...
            @(c) study_outputs(c, study, parts{j}), always, ...
            @(c) feval(study, c.mode, c.outRoot, parts{j})); %#ok<AGROW>
    end
end
% The real-data studies also depend on the snapshot file, so a new extraction reruns them.
realSrc = [src('src/+mimo/+real', 'src/+mimo/+calib', 'src/+mimo/+doa', 'src/+mimo/+eval', ...
    'src/+mimo/+frontend', 'configs/radar.json', 'configs/real.json', ...
    'configs/frozen_choices.json', 'data/export/mimo_snapshots.mat'), realHelpers];
steps(end + 1) = make_step('real_fetch', {'full'}, {'configs/recordings.json', ...
    'studies/real_fetch.m'}, @(~) {}, @fetch_ready, @(c) real_fetch(c.mode, c.outRoot, 'all'));
steps(end + 1) = make_step('real_extract', {'full'}, [src('src/+mimo/+frontend', ...
    'configs/radar.json', 'configs/frontend.json', 'configs/real.json', ...
    'studies/real_extract.m'), realHelpers], ...
    @(c) study_outputs(c, 'real_extract', 'all'), @data_ready, ...
    @(c) real_extract(c.mode, c.outRoot, 'all'));
realParts = {'real_calibration', 'real_receiver_mismatch'};
for i = 1:numel(realParts)
    study = realParts{i};
    steps(end + 1) = make_step(study, {'quick', 'full'}, [realSrc, {['studies/', study, '.m']}], ...
        @(c) study_outputs(c, study, 'all'), @snapshots_ready, ...
        @(c) feval(study, c.mode, c.outRoot, 'all')); %#ok<AGROW>
end
% Full mode scores the test days once; quick mode is a dry run of the same code on the
% tuning days.
steps(end + 1) = make_step('real_evaluate', {'quick', 'full'}, ...
    [realSrc, {'studies/real_evaluate.m'}], @(c) study_outputs(c, 'real_evaluate', 'all'), ...
    @test_ready, @(c) real_evaluate(c.mode, c.outRoot, 'all'));
% One recorded moment for the README picture; only its three files are read or downloaded.
steps(end + 1) = make_step('real_scene', {'full'}, src('src/+mimo/+scene', ...
    'src/+mimo/+frontend', 'src/+mimo/+real', 'src/+mimo/+doa', 'configs/radar.json', ...
    'configs/frontend.json', 'configs/real.json', 'configs/scene.json', ...
    'configs/recordings.json', 'configs/frozen_choices.json', 'reports/real/frozen_chain.json', ...
    'studies/real_scene.m', 'studies/private/scene_files.m', ...
    'studies/private/real_frozen_chain.m'), @(c) study_outputs(c, 'real_scene', 'all'), ...
    @data_ready, @(c) real_scene(c.mode, c.outRoot, 'all'));
steps(end + 1) = make_step('figures', {'quick', 'full'}, {'src/+mimo/+report', ...
    'src/+mimo/+array', 'src/+mimo/+scene', 'configs/arrays.json', ...
    'configs/studies/estimators.json', 'studies/figures.m', 'reports/real/scene.json', ...
    'reports/real/scene_maps.csv', 'reports/real/scene_camera.png', rel_out(ctx)}, ...
    @(c) {fullfile(rel_out(c), 'figures', 'figures.csv')}, always, ...
    @(c) figures(c.mode, c.outRoot));
steps(end + 1) = make_step('check_outputs', {'quick', 'full'}, {'reports', 'assets'}, ...
    @(c) {fullfile('reports', 'logs', ['check_outputs_', c.mode, '.csv'])}, always, @run_checks);
end

function st = make_step(name, modes, inputs, outputs, ready, run)
st = struct('name', name, 'modes', {modes}, 'inputs', {inputs}, 'outputs', outputs, ...
    'ready', ready, 'run', run);
end

function r = rel_out(c)
r = strrep(strrep(c.outRoot, [c.root, filesep], ''), '\', '/');
end

function files = study_outputs(c, study, part)
% The tables a study part writes, as the study itself lists them.
files = feval(study, c.mode, c.outRoot, part, 'list');
files = cellfun(@(f) strrep(strrep(f, [c.root, filesep], ''), '\', '/'), files, ...
    'UniformOutput', false);
end

function [ok, why] = fetch_ready(c)
ok = c.fetch;
why = '';
if ~ok
    why = 'downloading the recordings was not asked for (run_all(''full'', ''fetch'', true))';
end
end

function [ok, why] = data_ready(~)
% The recordings are an archive on disk, an archive online whose directory is here (both
% are unpacked one recording at a time), or folders unpacked by hand (read in place).
ok = false;
why = '';
try
    mimo.frontend.recording_source();
    ok = true;
catch err
    why = err.message;
end
end

function [ok, why] = snapshots_ready(c)
ok = isfile(fullfile(c.root, 'data', 'export', 'mimo_snapshots.mat'));
why = '';
if ~ok
    why = 'data/export/mimo_snapshots.mat is not there (the real_extract step writes it)';
end
end

function [ok, why] = test_ready(c)
% The test days are scored once: after reports/real/test_scored.json exists, never again.
[ok, why] = snapshots_ready(c);
if ok && ~isfile(fullfile(c.outRoot, 'real', 'frozen_chain.json'))
    ok = false;
    why = 'the frozen chain is not there (real_calibration first)';
end
scored = fullfile('reports', 'real', 'test_scored.json');
if ok && strcmp(c.mode, 'full') && (isfile(fullfile(c.root, scored)) || ...
        (~isempty(c.checkpoint) && isfile(fullfile(c.checkpoint, scored))))
    ok = false;
    why = 'the test days are already scored (reports/real/test_scored.json); they are scored once';
end
end

function run_tests(c)
import matlab.unittest.TestSuite
import matlab.unittest.selectors.HasTag
suite = TestSuite.fromFolder(fullfile(c.root, 'tests'));
if strcmp(c.mode, 'quick')
    suite = suite.selectIf(~HasTag('Slow'));
end
results = run(suite);
T = table({results.Name}.', [results.Passed].', [results.Failed].', [results.Incomplete].', ...
    round([results.Duration].', 3), 'VariableNames', ...
    {'test', 'passed', 'failed', 'incomplete', 'seconds'});
mimo.report.write_table(T, fullfile(c.outRoot, 'tests', 'test_results.csv'));
fprintf('tests: %d passed, %d failed, %d incomplete (skipped)\n', sum(T.passed), ...
    sum(T.failed), sum(T.incomplete));
if any(T.failed)
    error('run_all:tests', '%d test(s) failed: %s', sum(T.failed), ...
        strjoin(T.test(T.failed ~= 0).', ', '));
end
end

function run_checks(c)
% The logs are checked at the end of run_all, once the log file is closed and cleaned.
if strcmp(c.mode, 'quick')
    folders = {'reports/quick'};
else
    folders = {'reports', 'assets'};
end
exclude = {'reports/logs/', 'reports/state/'};
if strcmp(c.mode, 'full')
    exclude{end + 1} = 'reports/quick/';
end
problems = mimo.report.check_outputs(folders, c.root, 'exclude', exclude);
file = fullfile(c.root, 'reports', 'logs', ['check_outputs_', c.mode, '.csv']);
if isempty(problems)
    problems = cell2table({'all files', 'none'}, 'VariableNames', {'file', 'problem'});
    mimo.report.write_table(problems, file);
    fprintf('output check: every file passed\n');
else
    mimo.report.write_table(problems, file);
    disp(problems);
    error('run_all:checks', '%d problem(s) in the outputs', height(problems));
end
end

function h = hash_inputs(root, inputs, mode)
% SHA-256 over the relative path and content hash of every file under the inputs.
parts = {['mode=', mode]};
for i = 1:numel(inputs)
    p = fullfile(root, inputs{i});
    if isfolder(p)
        files = dir(fullfile(p, '**', '*'));
        files = files(~[files.isdir]);
        names = sort(cellfun(@(f, n) fullfile(f, n), {files.folder}, {files.name}, ...
            'UniformOutput', false));
    elseif isfile(p)
        names = {p};
    else
        names = {};
        parts{end + 1} = [inputs{i}, '=missing']; %#ok<AGROW>
    end
    for j = 1:numel(names)
        rel = strrep(strrep(names{j}, [root, filesep], ''), '\', '/');
        if startsWith(rel, {'reports/state/', 'reports/logs/', 'assets/'}) || ...
                contains(rel, '/figures/') || ...
                (strcmp(mode, 'full') && startsWith(rel, 'reports/quick/'))
            continue
        end
        parts{end + 1} = [rel, '=', mimo.util.sha256_file(names{j})]; %#ok<AGROW>
    end
end
h = mimo.util.sha256_text(strjoin(parts, newline));
end

function ok = is_done(marker, inputHash)
ok = false;
if isfile(marker)
    try
        m = mimo.util.read_json(marker);
        ok = isfield(m, 'input_hash') && strcmp(m.input_hash, inputHash);
    catch
        ok = false;
    end
end
end

function ok = outputs_exist(root, outputs)
ok = isempty(missing_outputs(root, outputs));
end

function missing = missing_outputs(root, outputs)
missing = {};
for i = 1:numel(outputs)
    info = dir(fullfile(root, outputs{i}));
    if isempty(info) || info(1).bytes == 0
        missing{end + 1} = outputs{i}; %#ok<AGROW>
    end
end
end

function log_progress(logDir, mode, step, status, seconds, note)
file = fullfile(logDir, 'progress.csv');
isNew = ~isfile(file);
fid = fopen(file, 'a', 'n', 'UTF-8');
if fid < 0
    return
end
closer = onCleanup(@() fclose(fid));
if isNew
    fprintf(fid, 'time,mode,step,status,seconds,note\n');
end
fprintf(fid, '%s,%s,%s,%s,%.1f,"%s"\n', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm:ss')), ...
    mode, step, status, seconds, strrep(note, '"', ''''));
delete(closer);
end

function txt = error_text(err, root)
% The message and where it happened, with the repository folder replaced by <repo>.
txt = err.message;
if ~isempty(err.stack)
    txt = sprintf('%s (in %s, line %d)', txt, err.stack(1).name, err.stack(1).line);
end
txt = strrep(regexprep(txt, '\s+', ' '), root, '<repo>');
end

function s = duration_text(seconds)
if seconds < 120
    s = sprintf('%.1f s', seconds);
else
    s = sprintf('%.1f min', seconds / 60);
end
end

function make_folder(p)
if ~isfolder(p)
    mkdir(p);
end
end

function finish_log(logFile, root, ckpt)
% Stop the log and replace session folders in it: the repository with <repo>, the
% checkpoint folder with <checkpoint>, the recordings folder with <data>, tempdir with
% <tempdir>.
diary('off');
if ~isfile(logFile)
    return
end
txt = fileread(logFile);
pairs = {root, '<repo>'};
if ~isempty(ckpt)
    pairs(end + 1, :) = {ckpt, '<checkpoint>'};
end
try
    pairs(end + 1, :) = {mimo.frontend.data_root('base', true), '<data>'};
catch
    % no data root configured: nothing to replace
end
pairs(end + 1, :) = {regexprep(tempdir, '[\\/]+$', ''), '<tempdir>'};
for i = 1:size(pairs, 1)
    txt = strrep(txt, pairs{i, 1}, pairs{i, 2});
    txt = strrep(txt, strrep(pairs{i, 1}, '\', '/'), pairs{i, 2});
end
fid = fopen(logFile, 'w', 'n', 'UTF-8');
if fid >= 0
    fprintf(fid, '%s', txt);
    fclose(fid);
end
end

function pack_results(root, mode, ckpt)
% Zip the results for download from MATLAB Online, and copy the zip to the checkpoint.
name = [mode, '_results.zip'];
out = fullfile(root, name);
if isfile(out)
    delete(out);
end
if strcmp(mode, 'quick')
    parts = {'reports/quick', 'reports/logs'};
else
    d = dir(fullfile(root, 'reports'));
    d = d([d.isdir] & ~ismember({d.name}, {'.', '..', 'quick', 'state'}));
    parts = [strcat('reports/', {d.name}), {'assets', 'data/export'}];
    parts = parts(cellfun(@(p) isfolder(fullfile(root, p)), parts));
end
try
    zip(out, parts, root);
catch err
    % Without MATLAB's zip (for example no Java), fall back to the system's tar.
    if ~isunix
        rethrow(err);
    end
    name = [mode, '_results.tar.gz'];
    out = fullfile(root, name);
    [status, msg] = system(sprintf('cd ''%s'' && env -u LD_LIBRARY_PATH tar -czf ''%s'' %s', ...
        root, name, strjoin(parts, ' ')));
    if status ~= 0
        error('run_all:pack', 'could not pack the results (zip: %s; tar: %s)', ...
            err.message, strtrim(msg));
    end
end
fprintf('packed %s\n', name);
if ~isempty(ckpt)
    if ~isfolder(ckpt)
        mkdir(ckpt);
    end
    copyfile(out, fullfile(ckpt, [name, '.part']), 'f');
    movefile(fullfile(ckpt, [name, '.part']), fullfile(ckpt, name), 'f');
    fprintf('copied %s to the checkpoint folder\n', name);
end
end

function s = on_off(folder)
s = 'off';
if ~isempty(folder)
    s = 'on';
end
end

function reset_session(previousThreads)
maxNumCompThreads(previousThreads);
for key = {'mimo_workers', 'mimo_checkpoint'}
    if isappdata(0, key{1})
        rmappdata(0, key{1});
    end
end
end
