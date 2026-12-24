function files = sim_bumper(mode, outRoot, part, action)
%SIM_BUMPER  A painted bumper in front of the array: transmission, angle error, calibration.
%   files = sim_bumper(mode, outRoot, part) runs one part of the bumper study
%   (configs/studies/bumper.json; bumper models in configs/bumper.json) on the virtual
%   array of the layout cfg.layout, writes its tables under outRoot/bumper and returns
%   their paths (a cell row).
%   files = sim_bumper(mode, outRoot, part, 'list') only returns the paths.
%
%   Parts:
%     'transmission'  one pass through the painted bumper ('default') and the plastic
%                     alone ('unpainted') relative to free space
%                     (mimo.bumper.insertion_transmission), and the reflection of the
%                     stack (mimo.bumper.slab_rt, floored at -240 dB), against the
%                     incidence angle from 0 to 70 deg in 1 deg steps, TE and TM:
%                     bumper/transmission.csv (bumper, pol, incidence_deg, t_mag_db,
%                     t_phase_deg, r_mag_db)
%     'error'         angle FFT error against the true angle, on a grid of
%                     cfg.error_step_deg over +-cfg.sector_deg, for the noise-free two-way
%                     response of the virtual array (mimo.bumper.virtual_response). The
%                     default bumper with each value of the sweeps in configs/bumper.json
%                     in turn: tilt; curvature radius (a null entry, the flat wall, is
%                     left out: the tilt sweep has it); array face reflection at 5 deg
%                     tilt; permittivity of the plastic layer at 5 deg tilt, loss tangent
%                     kept.
%                     bumper/error_vs_angle.csv: sweep, value, angle_deg, error_deg (one
%                     row per value and angle); bumper/error_summary.csv: sweep, value,
%                     tilt_deg, face_reflection, max_abs_deg, rms_deg (one row per value)
%     'calibration'   angle-dependent calibration (mimo.calib.fit_method, every method of
%                     cfg.calibration.methods) from responses measured at P angles spread
%                     evenly over +-cfg.sector_deg, scored on held-out test angles by the
%                     angle FFT with the calibration's correction and manifold.
%                     bumper/calibration.csv: every case against P (sweep 'angles') and
%                     the first case against the calibration SNR (sweep 'snr'); columns
%                     case, sweep, method, calibration_angles (P), spacing_deg
%                     (2 sector / (P - 1)), calibration_snr_db, test_angles (per draw),
%                     draws, rms_deg with its 95 % interval (rms_lo, rms_hi),
%                     median_abs_deg, p90_abs_deg, max_abs_deg (all over every held-out
%                     angle of every draw), fourier_order (the Fourier fits; NaN for the
%                     others), gp_length_scale_deg (the Gaussian-process residual; NaN for
%                     the others), both the median over the draws.
%                     bumper/calibration_estimators.csv: every estimator of
%                     mimo.doa.method_names with every calibration, first case, P and test
%                     step from cfg.calibration.estimators; MUSIC and ESPRIT (subarray 6)
%                     work on the data of a uniform line and get the correction only
%                     (use 'data correction only'), the others the correction and the
%                     manifold ('correction and manifold'); columns case, method,
%                     estimator, use, calibration_angles, test_angles, draws, rms_deg,
%                     rms_lo, rms_hi, median_abs_deg, p90_abs_deg
%
%   Measurements: the two-way response at each angle times a complex amplitude with the
%   given SNR per antenna and a uniform random phase, plus unit-power complex noise, one
%   snapshot per angle. Test angles run from -test_range_deg + step / 2 in steps of the
%   test step (test SNR cfg.calibration.test_snr_db); any within 0.01 deg of a
%   calibration angle is left out. The boresight calibration uses one more measurement, at
%   0 deg, at the calibration SNR; 'none' is the ideal array.
%
%   Randomness: every calibration point is repeated over cfg.calibration.draws noise
%   draws (2 in 'quick' mode); draw r comes from trial_stream(seed, r), seed =
%   cfg.seed + 1000 (i - 1) + P for case i against P and cfg.seed + 5000 + SNR for the
%   SNR sweep; the test responses are drawn first, then those at the calibration angles,
%   then the one at 0 deg. The estimator comparison draws its test responses from
%   trial_stream(cfg.seed + 7000, r) and its calibration from trial_stream(cfg.seed +
%   7001, r), the same for every method. The interval of the RMS error resamples whole
%   draws (mimo.eval.cluster_bootstrap, 2000 resamples, 200 in 'quick' mode) from one
%   stream per point, trial_stream(seed + 777, 1), used by its methods in turn.
%
%   Every swept bumper of the error part, every calibration point and every calibration
%   method of the estimator comparison is one job, a struct with all it needs; the jobs
%   of a part run through mimo.util.run_points (on background threads when run_all
%   allows it) and the tables are written once, here, when all are done. The
%   transmission part takes well under a second and runs here.
%   Theory: docs/01_theory.md, sections 1.5 to 1.9, 1.13 and 1.14.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
parts = {'transmission', 'error', 'calibration'};
tableNames = {{'transmission.csv'}, {'error_vs_angle.csv', 'error_summary.csv'}, ...
    {'calibration.csv', 'calibration_estimators.csv'}};
part = char(part);
idx = find(strcmp(part, parts));
if isempty(idx)
    error('sim_bumper:unknownPart', 'unknown part ''%s'', choose from: %s', part, ...
        strjoin(parts, ', '));
end
names = tableNames{idx};
[listOnly, files] = list_or_run(char(outRoot), 'bumper', names, char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/bumper');
t0 = tic;
switch part
    case 'transmission'
        tables = {transmission_table()};
    case 'error'
        tables = error_tables(cfg);
    otherwise
        tables = calibration_tables(cfg, char(mode));
end
for i = 1:numel(files)
    mimo.report.write_table(tables{i}, files{i});
    fprintf('sim_bumper:%s: %d rows written to bumper/%s in %.1f s\n', part, ...
        height(tables{i}), names{i}, toc(t0));
end
end

function T = transmission_table()
% One pass through each bumper relative to free space, and the reflection of the stack.
deg = (0:70).';
th = deg2rad(deg);
n = numel(deg);
pieces = {};
for name = {'default', 'unpainted'}
    b = mimo.bumper.load_bumper(name{1});
    for pol = {'TE', 'TM'}
        t = mimo.bumper.insertion_transmission(b.layers, th, b.freqHz, 'pol', pol{1});
        r = mimo.bumper.slab_rt(b.layers, th, b.freqHz, 'pol', pol{1});
        pieces{end + 1} = table(repmat(name, n, 1), repmat(pol, n, 1), deg, ...
            20 * log10(abs(t)), rad2deg(angle(t)), 20 * log10(max(abs(r), 1e-12)), ...
            'VariableNames', {'bumper', 'pol', 'incidence_deg', 't_mag_db', ...
            't_phase_deg', 'r_mag_db'}); %#ok<AGROW>
    end
end
T = vertcat(pieces{:});
end

function tables = error_tables(cfg)
% Angle FFT error against angle for every swept bumper, noise free: one job per bumper.
bumperCfg = mimo.util.config('bumper');
sweeps = bumperCfg.sweeps;
arr = mimo.array.load_layout(cfg.layout);
deg = arange(-cfg.sector_deg, cfg.sector_deg + 1e-9, cfg.error_step_deg);
% The face reflection and the plastic permittivity are swept on a bumper tilted by this.
sweepTiltDeg = 5;
jobs = {};
for v = sweep_values(sweeps.tilt_deg)
    jobs{end + 1} = error_job(arr, deg, 'tilt_deg', v, ...
        mimo.bumper.load_bumper([], [], 'tiltDeg', v)); %#ok<AGROW>
end
for v = sweep_values(sweeps.curvature_radius_m)
    jobs{end + 1} = error_job(arr, deg, 'curvature_radius_m', v, ...
        mimo.bumper.load_bumper([], [], 'curvatureRadiusM', v)); %#ok<AGROW>
end
for v = sweep_values(sweeps.face_reflection)
    jobs{end + 1} = error_job(arr, deg, 'face_reflection', v, ...
        mimo.bumper.load_bumper([], [], 'tiltDeg', sweepTiltDeg, 'faceReflection', v)); %#ok<AGROW>
end
for v = sweep_values(sweeps.plastic_eps_real)
    b = mimo.bumper.load_bumper([], [], 'tiltDeg', sweepTiltDeg);
    plastic = b.layers(end);
    tanDelta = -imag(plastic.epsR) / real(plastic.epsR);
    b.layers(end) = mimo.bumper.layer(complex(v, -v * tanDelta), plastic.thicknessM);
    jobs{end + 1} = error_job(arr, deg, 'plastic_eps_real', v, b); %#ok<AGROW>
end
out = mimo.util.run_points(@error_point, jobs, 'label', 'sim_bumper:error');
out = [out{:}];
tables = {vertcat(out.rows), vertcat(out.summary)};
end

function job = error_job(arr, deg, sweep, value, b)
% One swept bumper: the layout, the angle grid (deg), the sweep name and value.
job = struct('arr', arr, 'deg', deg, 'sweep', sweep, 'value', value, 'bumper', b);
end

function out = error_point(job)
% Error rows and the summary row of one swept bumper. It may run on a background thread:
% it prints nothing and writes nothing.
th = deg2rad(job.deg);
V = mimo.bumper.virtual_response(job.arr, th, job.bumper);
e = fft_errors(V, th, job.arr.virtual, []);
n = numel(e);
rows = table(repmat({job.sweep}, n, 1), repmat(job.value, n, 1), job.deg(:), e(:), ...
    'VariableNames', {'sweep', 'value', 'angle_deg', 'error_deg'});
summary = table({job.sweep}, job.value, job.bumper.tiltDeg, ...
    real(job.bumper.faceReflection), max(abs(e)), sqrt(mean(e.^2)), 'VariableNames', ...
    {'sweep', 'value', 'tilt_deg', 'face_reflection', 'max_abs_deg', 'rms_deg'});
out = struct('rows', rows, 'summary', summary);
end

function tables = calibration_tables(cfg, mode)
% Calibration against P and the calibration SNR, and the estimators at one P: one job
% per calibration point and one per method of the estimator comparison.
cc = cfg.calibration;
cases = cc.cases;
if ~iscell(cases)
    cases = num2cell(cases);
end
calMethods = cellstr(cc.methods).';
[nDraws, nBoot] = deal(cc.draws, 2000);
if strcmp(mode, 'quick')
    [nDraws, nBoot] = deal(min(nDraws, 2), 200);
end
base = struct('arr', mimo.array.load_layout(cfg.layout), 'sectorDeg', cfg.sector_deg, ...
    'testDeg', test_grid(cc.test_range_deg, cc.test_step_deg), ...
    'testSnrDb', cc.test_snr_db, 'methods', {calMethods}, 'L', 6, 'draws', nDraws, ...
    'nBoot', nBoot);
jobs = {};
for i = 1:numel(cases)
    b = case_bumper(cases{i});
    for nCal = cc.calibration_angles(:).'
        jobs{end + 1} = cal_job(base, 'angles', cases{i}.name, b, nCal, ...
            cc.calibration_snr_db, cfg.seed + 1000 * (i - 1) + nCal); %#ok<AGROW>
    end
end
first = cases{1};
b = case_bumper(first);
ss = cc.snr_sweep;
for snrDb = ss.calibration_snr_db(:).'
    jobs{end + 1} = cal_job(base, 'snr', first.name, b, ss.calibration_angles, snrDb, ...
        cfg.seed + 5000 + snrDb); %#ok<AGROW>
end
ec = cc.estimators;
for j = 1:numel(calMethods)
    job = cal_job(base, 'estimators', first.name, b, ec.calibration_angles, ...
        cc.calibration_snr_db, cfg.seed + 7000);
    job.calSeed = cfg.seed + 7001;
    job.methods = calMethods(j);
    job.testDeg = test_grid(cc.test_range_deg, ec.test_step_deg);
    jobs{end + 1} = job; %#ok<AGROW>
end
out = mimo.util.run_points(@calibration_point, jobs, 'label', 'sim_bumper:calibration');
isEstimators = cellfun(@(j) strcmp(j.sweep, 'estimators'), jobs);
tables = {vertcat(out{~isEstimators}), vertcat(out{isEstimators})};
end

function job = cal_job(base, sweep, caseName, b, nCal, calSnrDb, seed)
% One calibration point. calSeed NaN: the calibration draws follow the test draws on the
% point's own stream.
job = base;
job.sweep = sweep;
job.caseName = caseName;
job.bumper = b;
job.nCal = nCal;
job.calSnrDb = calSnrDb;
job.seed = seed;
job.calSeed = NaN;
end

function b = case_bumper(c)
% The default bumper with every field of a calibration case but its name as an override.
f = setdiff(fieldnames(c), {'name'}, 'stable');
args = cell(1, 2 * numel(f));
args(1:2:end) = f;
args(2:2:end) = cellfun(@(n) c.(n), f, 'UniformOutput', false);
b = mimo.bumper.load_bumper([], [], args{:});
end

function T = calibration_point(job)
% The table rows of one calibration point, over job.draws noise draws. It may run on a
% background thread: it draws only from the point's own streams, prints nothing and
% writes nothing.
thAll = deg2rad(job.testDeg);
isEstimators = strcmp(job.sweep, 'estimators');
E = cell(1, job.draws);      % per draw: errors (deg), one row per method or estimator
draw = cell(1, job.draws);   % per draw: the draw index of each held-out angle
[order, ellDeg] = deal(nan(job.draws, numel(job.methods)));
for r = 1:job.draws
    rs = trial_stream(job.seed, r);
    X = measure(rs, job.arr, job.bumper, thAll, job.testSnrDb);
    if ~isnan(job.calSeed)
        rs = trial_stream(job.calSeed, r);
    end
    [cals, thCal] = fit_all(rs, job);
    keep = held_out(thAll, thCal);
    th = thAll(keep);
    if isEstimators
        E{r} = estimator_errors(job, cals{1}, X(:, keep), th);
    else
        [E{r}, order(r, :), ellDeg(r, :)] = calibration_errors(job, cals, X(:, keep), th);
    end
    draw{r} = repmat(r, 1, numel(th));
end
E = [E{:}];
draw = [draw{:}];
rsBoot = trial_stream(job.seed + 777, 1);
if isEstimators
    T = estimator_rows(job, E, draw, rsBoot);
else
    T = calibration_rows(job, E, draw, rsBoot, median(order, 1, 'omitnan'), ...
        median(ellDeg, 1, 'omitnan'));
end
end

function [cals, thCal] = fit_all(rs, job)
% Responses at nCal angles evenly over +-sectorDeg, then one at 0 deg, both at the
% calibration SNR, and every calibration of job.methods fitted to them (a cell row).
pos = job.arr.virtual;
thCal = deg2rad(linspace(-job.sectorDeg, job.sectorDeg, job.nCal));
Vc = measure(rs, job.arr, job.bumper, thCal, job.calSnrDb);
V0 = measure(rs, job.arr, job.bumper, 0, job.calSnrDb);
cals = cell(1, numel(job.methods));
for i = 1:numel(job.methods)
    if strcmp(job.methods{i}, 'boresight')
        cals{i} = mimo.calib.fit_method('boresight', pos, 0, V0);
    else
        cals{i} = mimo.calib.fit_method(job.methods{i}, pos, thCal, Vc);
    end
end
end

function [E, order, ellDeg] = calibration_errors(job, cals, X, th)
% Angle FFT errors (deg) with each calibration's correction and manifold, one row per
% calibration, and the Fourier order and GP length scale of each (NaN where it has none).
n = numel(cals);
E = zeros(n, numel(th));
[order, ellDeg] = deal(nan(1, n));
for i = 1:n
    c = cals{i};
    E(i, :) = fft_errors(c.correct(X), th, job.arr.virtual, c.manifold);
    if isfield(c, 'order')
        order(i) = c.order;
    end
    if isfield(c, 'ell')
        ellDeg(i) = rad2deg(c.ell);
    end
end
end

function E = estimator_errors(job, c, X, th)
% Errors (deg) of every estimator with one calibration, one row per estimator. MUSIC and
% ESPRIT need a uniform line, so they get the corrected data only; the others also the
% calibrated manifold.
Xc = c.correct(X);
names = mimo.doa.method_names();
E = zeros(numel(names), numel(th));
for i = 1:numel(names)
    if any(strcmp(names{i}, {'music', 'esprit'}))
        args = {'L', job.L};
    else
        args = {'positions', job.arr.virtual, 'manifold', c.manifold};
    end
    for j = 1:numel(th)
        r = mimo.doa.estimate(names{i}, Xc(:, j), 1, args{:});
        E(i, j) = rad2deg(r.angles(1) - th(j));
    end
end
end

function T = calibration_rows(job, E, draw, rs, order, ellDeg)
% One row per calibration: its errors over every held-out angle of every draw.
n = numel(job.methods);
[rmsDeg, rmsLo, rmsHi, medAbs, p90, maxAbs] = deal(nan(n, 1));
for i = 1:n
    [rmsDeg(i), rmsLo(i), rmsHi(i), medAbs(i), p90(i), maxAbs(i)] = ...
        error_stats(E(i, :), draw, rs, job.nBoot);
end
col = @(v) repmat(v, n, 1);
T = table(col({job.caseName}), col({job.sweep}), job.methods(:), col(job.nCal), ...
    col(2 * job.sectorDeg / (job.nCal - 1)), col(job.calSnrDb), ...
    col(numel(draw) / job.draws), col(job.draws), rmsDeg, rmsLo, rmsHi, medAbs, p90, ...
    maxAbs, order(:), ellDeg(:), 'VariableNames', {'case', 'sweep', 'method', ...
    'calibration_angles', 'spacing_deg', 'calibration_snr_db', 'test_angles', 'draws', ...
    'rms_deg', 'rms_lo', 'rms_hi', 'median_abs_deg', 'p90_abs_deg', 'max_abs_deg', ...
    'fourier_order', 'gp_length_scale_deg'});
end

function T = estimator_rows(job, E, draw, rs)
% One row per estimator with one calibration: its errors over every test angle of every
% draw.
names = mimo.doa.method_names();
n = numel(names);
use = repmat({'correction and manifold'}, n, 1);
use(ismember(names(:), {'music', 'esprit'})) = {'data correction only'};
[rmsDeg, rmsLo, rmsHi, medAbs, p90] = deal(nan(n, 1));
for i = 1:n
    [rmsDeg(i), rmsLo(i), rmsHi(i), medAbs(i), p90(i)] = ...
        error_stats(E(i, :), draw, rs, job.nBoot);
end
col = @(v) repmat(v, n, 1);
T = table(col({job.caseName}), col(job.methods), names(:), use, col(job.nCal), ...
    col(numel(draw) / job.draws), col(job.draws), rmsDeg, rmsLo, rmsHi, medAbs, p90, ...
    'VariableNames', {'case', 'method', 'estimator', 'use', 'calibration_angles', ...
    'test_angles', 'draws', 'rms_deg', 'rms_lo', 'rms_hi', 'median_abs_deg', ...
    'p90_abs_deg'});
end

function V = measure(rs, arr, b, th, snrDb)
% Responses at the angles th (one column each), each with a random phase at snrDb per
% antenna, plus unit-power complex noise.
V = mimo.bumper.virtual_response(arr, th, b);
amp = 10^(snrDb / 20) * exp(2j * pi * rand(rs, 1, numel(th)));
V = V .* amp + mimo.signal.complex_noise(rs, size(V));
end

function keep = held_out(th, thCal)
% Test angles (row of logicals) farther than 0.01 deg from every calibration angle.
keep = min(abs(th(:) - thCal(:).'), [], 2).' > deg2rad(0.01);
end

function e = fft_errors(V, th, pos, manifold)
% Angle FFT error (deg) of each column of V, one snapshot each, against its true angle;
% manifold [] means the ideal array at pos.
e = zeros(1, numel(th));
for j = 1:numel(th)
    r = mimo.doa.bartlett(V(:, j), 1, 'positions', pos, 'manifold', manifold);
    e(j) = rad2deg(r.angles(1) - th(j));
end
end

function [rmsDeg, rmsLo, rmsHi, medAbs, p90, maxAbs] = error_stats(e, draw, rs, nBoot)
% RMS with its 95 % interval (resampling whole draws; draw labels the draw of each
% error), median, 90th percentile and largest absolute value of the errors e.
a = abs(e(:));
rmsOf = @(v) sqrt(mean(v.^2));
rmsDeg = rmsOf(a);
[rmsLo, rmsHi] = mimo.eval.cluster_bootstrap(rs, a, draw(:), rmsOf, 'nBoot', nBoot);
medAbs = median(a);
p90 = mimo.eval.quantile(a, 0.9);
maxAbs = max(a);
end

function deg = test_grid(rangeDeg, stepDeg)
% Test angles (deg) from -rangeDeg + stepDeg / 2 in steps of stepDeg, below rangeDeg.
deg = arange(-rangeDeg + stepDeg / 2, rangeDeg, stepDeg);
end

function v = arange(start, stop, step)
% The points start + i step, i = 0, 1, ..., below stop (a row).
n = max(ceil((stop - start) / step), 0);
v = start + (0:n - 1) * step;
end

function v = sweep_values(raw)
% A sweep list of the JSON config as a row, without its nulls (jsondecode gives NaN for
% a null in a list of numbers).
if iscell(raw)
    raw = raw(~cellfun(@isempty, raw));
    v = cellfun(@double, raw(:).');
else
    v = double(raw(:).');
    v = v(~isnan(v));
end
end
