function files = sim_tdm(mode, outRoot, part, action)
%SIM_TDM  Angle error from the motion phase of time-division MIMO, with and without correction.
%   files = sim_tdm(mode, outRoot, 'all') runs the motion-phase study of
%   configs/studies/tdm.json for every layout of the config and every radial speed of its
%   sweep, writes outRoot/tdm/tdm_vs_speed.csv and returns its path (a 1 x 1 cell).
%   files = sim_tdm(mode, outRoot, 'all', 'list') only returns the path.
%   mode 'full' runs cfg.trials trials at every point; 'quick' a tenth of them (at least
%   10, trials_for), at every point.
%
%   Each trial has one target, its azimuth uniform in +-cfg.angle_range_deg, seen in one
%   snapshot of the whole virtual array of the layout (mimo.array.load_layout) with a
%   random phase, at cfg.snr_db per antenna in unit-power noise. Its radial speed adds the
%   motion phase of its true Doppler (mimo.tdm.doppler_cycles, mimo.tdm.motion_phasor;
%   loop of nTx chirps of cfg.chirp_s at cfg.freq_hz). The angle FFT (mimo.doa.bartlett,
%   one source, all virtual antennas) then estimates the azimuth after
%     'none'        no correction
%     'measured'    correction with the measured Doppler: the true one rounded to the grid
%                   of cfg.doppler_bins bins per cycle (exact halves to the even bin) and
%                   folded into one cycle (mimo.tdm.wrap_cycles, mimo.tdm.correct)
%     'hypotheses'  the measured Doppler plus the wrap count whose beam peak, on a 0.5
%                   degree grid, is highest (mimo.tdm.correct_with_hypotheses)
%   The three cases meet the same trials.
%
%   One row per layout, speed and case: layout, speed_mps, speed_over_vmax, case, trials,
%   median_abs_deg, p90_abs_deg (mimo.eval.quantile) with its 95 % percentile bootstrap
%   interval (p90_lo, p90_hi; trials resampled, 2000 times, 200 in 'quick' mode, from
%   trial_stream(pointSeed + 777, 1), used by the cases in turn) and rmse_deg of the
%   absolute angle errors, wrap_correct (the share of trials whose chosen wrap count
%   equals the true one modulo the number of transmitters; NaN for the other two cases)
%   and vmax_mps, the largest unambiguous speed of the layout (mimo.tdm.max_speed).
%
%   Every layout and speed is one job, a struct with all the point needs; the jobs run
%   through mimo.util.run_points (on background threads when run_all allows it) and the
%   table is written once, here, when all are done. Trial t of a point draws from
%   trial_stream(pointSeed, t) only: first the azimuth, then the target's phase, then the
%   noise. Point seeds: cfg.seed + 1000 * q + i, with q the index of the layout and i the
%   index of the speed, both counted from 0.
%   Theory: docs/01_theory.md, sections 1.3 and 1.5.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
part = char(part);
if ~strcmp(part, 'all')
    error('sim_tdm:unknownPart', 'unknown part ''%s'', choose from: all', part);
end
[listOnly, files] = list_or_run(char(outRoot), 'tdm', 'tdm_vs_speed.csv', char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/tdm');
t0 = tic;
jobs = speed_jobs(cfg, char(mode));
out = mimo.util.run_points(@point_rows, jobs, 'label', 'sim_tdm:all');
T = vertcat(out{:});
mimo.report.write_table(T, files{1});
fprintf('sim_tdm:all: %d rows written to tdm/tdm_vs_speed.csv in %.1f s\n', height(T), ...
    toc(t0));
end

function jobs = speed_jobs(cfg, mode)
% One job per layout and radial speed, carrying the true and the measured Doppler.
c0 = 299792458;                          % speed of light (m/s)
wavelength = c0 / cfg.freq_hz;
sp = cfg.speeds_mps;
% start, start + step, ... up to stop, which is kept when the span is a whole number of
% steps (a margin of 1e-9 m/s for rounding).
nSpeeds = ceil((sp.stop + 1e-9 - sp.start) / sp.step);
speeds = sp.start + (0:nSpeeds - 1) * sp.step;
trials = trials_for(mode, cfg.trials);
nBoot = 2000;
if strcmp(mode, 'quick')
    nBoot = 200;
end
hypGrid = mimo.doa.grid_rad('stepDeg', 0.5);
layouts = cellstr(cfg.layouts);
jobs = cell(1, numel(layouts) * nSpeeds);
for q = 1:numel(layouts)
    arr = mimo.array.load_layout(layouts{q});
    vmax = mimo.tdm.max_speed(arr.nTx, cfg.chirp_s, wavelength);
    for i = 1:nSpeeds
        fTrue = mimo.tdm.doppler_cycles(speeds(i), arr.nTx, cfg.chirp_s, wavelength);
        fMeas = mimo.tdm.wrap_cycles(quantise(fTrue, cfg.doppler_bins));
        jobs{(q - 1) * nSpeeds + i} = struct('seed', cfg.seed + 1000 * (q - 1) + (i - 1), ...
            'arr', arr, 'speed', speeds(i), 'vmax', vmax, 'fTrue', fTrue, 'fMeas', fMeas, ...
            'trials', trials, 'angleRangeDeg', cfg.angle_range_deg, 'snrDb', cfg.snr_db, ...
            'grid', hypGrid, 'nBoot', nBoot);
    end
end
end

function f = quantise(f, bins)
% The Doppler on the grid of the Doppler FFT, bins per cycle; exact halves go to the even
% bin.
x = f * bins;
r = round(x);
tie = abs(x - fix(x)) == 0.5;
r(tie) = 2 * round(x(tie) / 2);
f = r / bins;
end

function T = point_rows(job)
% The three rows (one per case) of one layout and speed. It may run on a background
% thread: it draws only from the point's own streams, prints nothing and writes nothing.
arr = job.arr;
pos = arr.virtual;
cases = {'none'; 'measured'; 'hypotheses'};
nCases = numel(cases);
absErr = zeros(job.trials, nCases);
rightWrap = 0;
% The measured Doppler misses the true one by a whole number of cycles (plus the
% rounding to the bin grid); only that number modulo nTx changes the phases.
trueWraps = mod(round(job.fTrue - job.fMeas), arr.nTx);
motion = mimo.tdm.motion_phasor(arr, job.fTrue);
for t = 1:job.trials
    rs = trial_stream(job.seed, t);
    th = deg2rad(uniform(rs, job.angleRangeDeg, 1));
    amp = 10^(job.snrDb / 20) * exp(2j * pi * rand(rs));
    x = amp * mimo.array.steering(pos, th) .* motion + ...
        mimo.signal.complex_noise(rs, arr.nVirtual);
    [yHyp, m] = mimo.tdm.correct_with_hypotheses(x, arr, job.fMeas, job.grid);
    rightWrap = rightWrap + (m == trueWraps);
    ys = {x, mimo.tdm.correct(x, arr, job.fMeas), yHyp};
    for c = 1:nCases
        r = mimo.doa.bartlett(ys{c}, 1, 'positions', pos);
        absErr(t, c) = abs(rad2deg(r.angles(1) - th));
    end
end
[medAbs, p90, p90Lo, p90Hi, rmseDeg] = deal(zeros(nCases, 1));
rsBoot = trial_stream(job.seed + 777, 1);
p90Of = @(v) mimo.eval.quantile(v, 0.9);
for c = 1:nCases
    e = absErr(:, c);
    medAbs(c) = median(e);
    p90(c) = p90Of(e);
    [p90Lo(c), p90Hi(c)] = mimo.eval.cluster_bootstrap(rsBoot, e, (1:job.trials).', p90Of, ...
        'nBoot', job.nBoot);
    rmseDeg(c) = sqrt(mean(e.^2));
end
wrapCorrect = nan(nCases, 1);
wrapCorrect(strcmp(cases, 'hypotheses')) = rightWrap / job.trials;
T = table(repmat({arr.name}, nCases, 1), repmat(job.speed, nCases, 1), ...
    repmat(job.speed / job.vmax, nCases, 1), cases, repmat(job.trials, nCases, 1), medAbs, ...
    p90, p90Lo, p90Hi, rmseDeg, wrapCorrect, repmat(job.vmax, nCases, 1), 'VariableNames', ...
    {'layout', 'speed_mps', 'speed_over_vmax', 'case', 'trials', 'median_abs_deg', ...
    'p90_abs_deg', 'p90_lo', 'p90_hi', 'rmse_deg', 'wrap_correct', 'vmax_mps'});
end

function x = uniform(rs, halfWidth, n)
% n values (a row) drawn uniformly between -halfWidth and halfWidth.
x = -halfWidth + (2 * halfWidth) * rand(rs, 1, n);
end
