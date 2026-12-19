function files = sim_imperfections(mode, outRoot, part, action)
%SIM_IMPERFECTIONS  Angle error of every estimator under one kind of array error at a time.
%   files = sim_imperfections(mode, outRoot, 'all') runs the imperfection part of
%   configs/studies/calibration.json (field imperfection) on the layout of the config,
%   without any calibration, writes outRoot/sim/imperfections.csv and returns its path
%   (a 1 x 1 cell).
%   files = sim_imperfections(mode, outRoot, 'all', 'list') only returns the path.
%   mode 'full' runs the trials of the config with 1000 bootstrap resamples; 'quick' runs
%   a tenth of the trials (at least 10, trials_for) with 200 resamples, at every point.
%
%   Kinds of error, each alone, at the levels of the config (mimo.impair.random_errors):
%     'gain_phase'  gain-phase errors of every receiver and transmitter: phase standard
%                   deviation level (deg), gain standard deviation level / 20 (dB)
%     'coupling'    receiver coupling with random phases: level (dB) at one spacing and
%                   level - 6 dB at two
%     'position'    horizontal position errors of every receiver and transmitter, standard
%                   deviation level (half wavelengths)
%   Every trial draws a new array. Two sources sources.separation_deg apart around a
%   centre uniform in +-sources.centre_range_deg send one snapshot of constant-modulus
%   waveforms with random phases (mimo.signal.snapshots), snr_db per antenna in
%   unit-power noise, through the imperfect array (mimo.impair.response), read on the
%   virtual antennas of the azimuth line (mimo.array.azimuth_line). Every method of
%   imperfection.methods then estimates the two azimuths with the ideal positions of that
%   line; MUSIC and ESPRIT smooth over subarrays of 6 of its 8 antennas, SBL learns the
%   noise power.
%
%   One row per kind, level and method: kind, level, method, trials, rmse_deg with its
%   95 % percentile bootstrap interval (rmse_lo, rmse_hi; trials resampled) and
%   median_abs_deg. Errors pair sorted estimates with sorted true angles
%   (mimo.eval.matched_errors).
%
%   Every kind and level is one job, a struct with all the point needs; the jobs run
%   through mimo.util.run_points (on background threads when run_all allows it) and the
%   table is written once, here, when all are done. Trial t of a point draws from
%   trial_stream(pointSeed, t) only: first the centre, then the array errors, then the
%   waveforms and the noise. Point seeds: cfg.seed + 100 * i + j, with i the index of the
%   kind (in the order above) and j the index of the level, both counted from 0. The
%   bootstrap of a point draws from one stream of its own, 777 above the point seed,
%   shared by its methods in turn.
%   Theory: docs/01_theory.md, sections 1.5 to 1.11.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
part = char(part);
if ~strcmp(part, 'all')
    error('sim_imperfections:unknownPart', 'unknown part ''%s'', choose from: all', part);
end
[listOnly, files] = list_or_run(char(outRoot), 'sim', 'imperfections.csv', char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/calibration');
t0 = tic;
jobs = level_jobs(cfg, char(mode));
out = mimo.util.run_points(@point_rows, jobs, 'label', 'sim_imperfections:all');
T = vertcat(out{:});
mimo.report.write_table(T, files{1});
fprintf('sim_imperfections:all: %d rows written to sim/imperfections.csv in %.1f s\n', ...
    height(T), toc(t0));
end

function jobs = level_jobs(cfg, mode)
% One job per kind of error and level, in the order of the kinds above.
ic = cfg.imperfection;
nBoot = 1000;
if strcmp(mode, 'quick')
    nBoot = 200;
end
arr = mimo.array.load_layout(cfg.layout);
order = mimo.array.azimuth_line(arr);
names = cellstr(ic.methods(:)).';
opts = cellfun(@method_opts, names, 'UniformOutput', false);
kinds = {'gain_phase', 'phase_deg_std'
    'coupling', 'level_db'
    'position', 'std'};
trials = trials_for(mode, ic.trials);
jobs = {};
for i = 1:size(kinds, 1)
    levels = ic.(kinds{i, 1}).(kinds{i, 2});
    for j = 1:numel(levels)
        job = struct('seed', cfg.seed + 100 * (i - 1) + (j - 1), 'kind', kinds{i, 1}, ...
            'level', levels(j), 'arr', arr, 'order', order, 'methods', {names}, ...
            'opts', {opts}, 'trials', trials, 'sepDeg', ic.sources.separation_deg, ...
            'centreRangeDeg', ic.sources.centre_range_deg, 'snrDb', ic.snr_db, ...
            'nBoot', nBoot);
        jobs{end + 1} = job; %#ok<AGROW>
    end
end
end

function args = method_opts(name)
% MUSIC and ESPRIT smooth over subarrays of 6 antennas (of the 8 on the line); the other
% methods take no option beyond the positions.
args = {};
if any(strcmp(name, {'music', 'esprit'}))
    args = {'L', 6};
end
end

function T = point_rows(job)
% The rows (one per method) of one kind and level. It may run on a background thread:
% it draws only from the point's own streams, prints nothing and writes nothing.
arr = job.arr;
pos = arr.virtual(job.order, 1);
nMethods = numel(job.methods);
errs = repmat({nan(job.trials, 2)}, nMethods, 1);
for t = 1:job.trials
    rs = trial_stream(job.seed, t);
    c = uniform(rs, job.centreRangeDeg, 1);
    th = deg2rad(c + [-0.5, 0.5] * job.sepDeg);
    err = draw_errors(rs, arr, job.kind, job.level);
    A = mimo.impair.response(arr, th, err);
    X = mimo.signal.snapshots(rs, A(job.order, :), 1, job.snrDb, 'deterministic', true);
    for j = 1:nMethods
        r = mimo.doa.estimate(job.methods{j}, X, 2, 'positions', pos, job.opts{j}{:});
        errs{j}(t, :) = rad2deg(mimo.eval.matched_errors(r.angles, th));
    end
end
T = summarise(errs, job);
end

function err = draw_errors(rs, arr, kind, level)
% Errors of one kind at one level for every physical antenna, from the trial's stream.
switch kind
    case 'gain_phase'
        err = mimo.impair.random_errors(rs, arr, 'gainDbStd', level / 20, ...
            'phaseDegStd', level);
    case 'coupling'
        err = mimo.impair.random_errors(rs, arr, 'couplingDb', [level, level - 6]);
    case 'position'
        err = mimo.impair.random_errors(rs, arr, 'positionStd', level);
    otherwise
        error('sim_imperfections:unknownKind', 'unknown kind of error ''%s''', kind);
end
end

function T = summarise(errs, job)
% One row per method: the RMSE with its bootstrap interval and the median absolute
% error. The bootstrap stream sits 777 above the point seed.
rs = trial_stream(job.seed + 777, 1);
nMethods = numel(job.methods);
[rmseDeg, lo, hi, medAbs] = deal(nan(nMethods, 1));
for j = 1:nMethods
    e = errs{j};
    rmseDeg(j) = mimo.eval.rmse(e);
    [lo(j), hi(j)] = mimo.eval.bootstrap_rmse(rs, e, 'nBoot', job.nBoot);
    medAbs(j) = median(abs(e(:)), 'omitnan');
end
T = table(repmat({job.kind}, nMethods, 1), repmat(job.level, nMethods, 1), ...
    job.methods(:), repmat(job.trials, nMethods, 1), rmseDeg, lo, hi, medAbs, ...
    'VariableNames', {'kind', 'level', 'method', 'trials', 'rmse_deg', 'rmse_lo', ...
    'rmse_hi', 'median_abs_deg'});
end

function x = uniform(rs, halfWidth, n)
% n values (a row) drawn uniformly between -halfWidth and halfWidth.
x = -halfWidth + (2 * halfWidth) * rand(rs, 1, n);
end
