function files = sim_calibration(mode, outRoot, part, action)
%SIM_CALIBRATION  Pilot calibration of a MIMO array, scored on held-out targets.
%   files = sim_calibration(mode, outRoot, part) runs one part of the calibration study of
%   configs/studies/calibration.json (field calibration) on the layout of the config,
%   writes its table outRoot/sim/calibration_<part>.csv and returns its path (a 1 x 1
%   cell).
%   files = sim_calibration(mode, outRoot, part, 'list') only returns the path.
%   mode 'full' runs the trials of the config; 'quick' a tenth of them (at least 10,
%   trials_for), at every point.
%
%   Parts:
%     'vs_pilots'           against the number of pilots (vs_pilots.pilots) at the pilot
%                           SNR vs_pilots.snr_db
%     'vs_snr'              against the pilot SNR (vs_snr.snr_db) with vs_snr.pilots pilots
%     'unstructured_truth'  the pilot sweep of 'vs_pilots' with another truth: one
%                           independent gain and phase per virtual antenna and no coupling
%                           (mimo.impair.unstructured_gains)
%
%   Every trial draws a new array. The truth of the first two parts has gain-phase
%   errors on every receiver and transmitter (errors.gain_db_std dB, errors.phase_deg_std
%   deg) and receiver coupling at errors.coupling_db (one and two spacings, random phases;
%   mimo.impair.random_errors), with distortion Phi = mimo.impair.virtual_matrix. The
%   pilots have angles uniform in +-pilot_range_deg and amplitudes of random phase at the
%   pilot SNR per antenna; the test_targets held-out targets have angles uniform in
%   +-test_range_deg at test_snr_db, one snapshot each; all in unit-power noise. Every
%   method of calibration.methods fits Phi to the pilots (their snapshots and their ideal
%   steering vectors on the whole virtual array):
%     'none'                 the identity, no calibration
%     'gain'                 one gain per virtual antenna (mimo.calib.gain_phase)
%     'gain_structured'      transmit kron receive gains (mimo.calib.gain_phase_structured)
%     'coupling_structured'  transmit and receive gains with coupling_band_rx receiver
%                            coupling coefficients and no transmit coupling
%                            (mimo.calib.coupling_structured)
%     'global'               a full matrix (mimo.calib.global_matrix)
%   and is scored by the residual array error (mimo.calib.calibrated_error) and by the
%   angle FFT (mimo.doa.bartlett, one source) on each calibrated test target
%   (mimo.calib.apply_matrix).
%
%   One row per point and method: pilots, snr_db (the pilot SNR), method, trials,
%   test_targets (trials times targets per trial), array_error_median, array_error_p90,
%   angle_median_abs_deg, angle_p90_abs_deg (90th percentiles by mimo.eval.quantile) with
%   its 95 % interval (angle_p90_lo, angle_p90_hi) and angle_rmse_deg, the angle
%   statistics over all test targets of all trials. The interval resamples whole trials,
%   since the targets of one trial share its array (mimo.eval.cluster_bootstrap, 2000
%   resamples, 200 in 'quick' mode, from trial_stream(pointSeed + 777, 1), used by the
%   methods in turn).
%
%   Every sweep point is one job, a struct with all the point needs; the jobs of a part
%   run through mimo.util.run_points (on background threads when run_all allows it) and
%   the table is written once, here, when all are done. Trial t of a point draws from
%   trial_stream(pointSeed, t) only: the array errors, the pilot angles, the pilot phases,
%   the pilot noise, the test angles, the test phases, the test noise. Point seeds:
%   cfg.seed + 1000 + pilots ('vs_pilots'), cfg.seed + 2000 + SNR in dB ('vs_snr') and
%   cfg.seed + 3000 + pilots ('unstructured_truth').
%   Theory: docs/01_theory.md, sections 1.5, 1.11 and 1.12.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
parts = {'vs_pilots', 'vs_snr', 'unstructured_truth'};
part = char(part);
if ~any(strcmp(part, parts))
    error('sim_calibration:unknownPart', 'unknown part ''%s'', choose from: %s', part, ...
        strjoin(parts, ', '));
end
name = ['calibration_', part, '.csv'];
[listOnly, files] = list_or_run(char(outRoot), 'sim', name, char(action));
if listOnly
    return
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
cfg = mimo.util.config('studies/calibration');
cc = cfg.calibration;
names = cellstr(cc.methods(:)).';
known = {'none', 'gain', 'gain_structured', 'coupling_structured', 'global'};
unknown = setdiff(names, known);
if ~isempty(unknown)
    error('sim_calibration:unknownMethod', 'unknown method(s) %s, choose from: %s', ...
        strjoin(unknown, ', '), strjoin(known, ', '));
end
base = struct('seed', NaN, 'pilots', NaN, 'snrDb', NaN, 'truth', 'structured', ...
    'arr', mimo.array.load_layout(cfg.layout), 'cc', cc, 'methods', {names}, ...
    'trials', trials_for(char(mode), cc.trials), 'nBoot', 2000);
if strcmp(char(mode), 'quick')
    base.nBoot = 200;
end
t0 = tic;
switch part
    case 'vs_pilots'
        jobs = pilot_jobs(base, cfg.seed + 1000, cc.vs_pilots);
    case 'vs_snr'
        jobs = snr_jobs(base, cfg.seed + 2000, cc.vs_snr);
    otherwise
        base.truth = 'unstructured';
        jobs = pilot_jobs(base, cfg.seed + 3000, cc.vs_pilots);
end
out = mimo.util.run_points(@point_rows, jobs, 'label', ['sim_calibration:', part]);
T = vertcat(out{:});
mimo.report.write_table(T, files{1});
fprintf('sim_calibration:%s: %d rows written to sim/%s in %.1f s\n', part, height(T), ...
    name, toc(t0));
end

function jobs = pilot_jobs(base, seed0, sweep)
% One job per number of pilots, at the sweep's pilot SNR; point seed seed0 + pilots.
pilots = sweep.pilots(:).';
jobs = cell(1, numel(pilots));
for i = 1:numel(pilots)
    job = base;
    job.seed = seed0 + pilots(i);
    job.pilots = pilots(i);
    job.snrDb = sweep.snr_db;
    jobs{i} = job;
end
end

function jobs = snr_jobs(base, seed0, sweep)
% One job per pilot SNR, with the sweep's number of pilots; point seed seed0 + SNR.
snrs = sweep.snr_db(:).';
jobs = cell(1, numel(snrs));
for i = 1:numel(snrs)
    job = base;
    job.seed = seed0 + snrs(i);
    job.pilots = sweep.pilots;
    job.snrDb = snrs(i);
    jobs{i} = job;
end
end

function T = point_rows(job)
% The rows (one per method) of one sweep point. It may run on a background thread: it
% draws only from the point's own streams, prints nothing and writes nothing.
arr = job.arr;
cc = job.cc;
pos = arr.virtual;
m = arr.nVirtual;
nP = job.pilots;
nT = cc.test_targets;
nMethods = numel(job.methods);
arrayErr = zeros(job.trials, nMethods);
angErr = zeros(nT, job.trials, nMethods);
for t = 1:job.trials
    rs = trial_stream(job.seed, t);
    Phi = true_matrix(rs, arr, cc.errors, job.truth);
    thP = deg2rad(uniform(rs, cc.pilot_range_deg, nP));
    Ap = mimo.array.steering(pos, thP);
    ampP = 10^(job.snrDb / 20) * exp(2j * pi * rand(rs, 1, nP));
    Y = Phi * Ap .* ampP + mimo.signal.complex_noise(rs, [m, nP]);
    thT = deg2rad(uniform(rs, cc.test_range_deg, nT));
    ampT = 10^(cc.test_snr_db / 20) * exp(2j * pi * rand(rs, 1, nT));
    Xt = Phi * mimo.array.steering(pos, thT) .* ampT + mimo.signal.complex_noise(rs, [m, nT]);
    for j = 1:nMethods
        PhiHat = fit_matrix(job.methods{j}, Y, Ap, arr, cc.coupling_band_rx);
        arrayErr(t, j) = mimo.calib.calibrated_error(Phi, PhiHat);
        Xc = mimo.calib.apply_matrix(Xt, PhiHat);
        for k = 1:nT
            r = mimo.doa.bartlett(Xc(:, k), 1, 'positions', pos);
            angErr(k, t, j) = rad2deg(abs(r.angles(1) - thT(k)));
        end
    end
end
T = summarise(arrayErr, angErr, job);
end

function Phi = true_matrix(rs, arr, e, truth)
% The distortion of the virtual array in one trial, drawn from the trial's stream.
if strcmp(truth, 'unstructured')
    Phi = diag(mimo.impair.unstructured_gains(rs, arr.nVirtual, e.gain_db_std, ...
        e.phase_deg_std));
else
    err = mimo.impair.random_errors(rs, arr, 'gainDbStd', e.gain_db_std, ...
        'phaseDegStd', e.phase_deg_std, 'couplingDb', e.coupling_db);
    Phi = mimo.impair.virtual_matrix(arr, err);
end
end

function PhiHat = fit_matrix(method, Y, A, arr, bandRx)
% The distortion estimated by one calibration method from the pilots Y at the ideal
% steering vectors A.
switch method
    case 'none'
        PhiHat = eye(arr.nVirtual);
    case 'gain'
        PhiHat = diag(mimo.calib.gain_phase(Y, A));
    case 'gain_structured'
        PhiHat = diag(mimo.calib.gain_phase_structured(Y, A, arr.nTx, arr.nRx));
    case 'coupling_structured'
        PhiHat = mimo.calib.coupling_structured(Y, A, arr.nTx, arr.nRx, 'bandTx', 0, ...
            'bandRx', bandRx);
    otherwise
        PhiHat = mimo.calib.global_matrix(Y, A);
end
end

function T = summarise(arrayErr, angErr, job)
% One row per method: the array error over the trials and the angle error over all test
% targets of all trials.
nMethods = numel(job.methods);
[aeMed, aeP90, angMed, angP90, angLo, angHi, angRmse, nTargets] = deal(zeros(nMethods, 1));
% The trial of every test target, in the order of angErr(:, :, j)(:).
trialOf = reshape(repmat(1:size(angErr, 2), size(angErr, 1), 1), [], 1);
rsBoot = trial_stream(job.seed + 777, 1);
p90Of = @(v) mimo.eval.quantile(v, 0.9);
for j = 1:nMethods
    ae = arrayErr(:, j);
    ang = reshape(angErr(:, :, j), [], 1);
    aeMed(j) = median(ae);
    aeP90(j) = p90Of(ae);
    angMed(j) = median(ang);
    angP90(j) = p90Of(ang);
    [angLo(j), angHi(j)] = mimo.eval.cluster_bootstrap(rsBoot, ang, trialOf, p90Of, ...
        'nBoot', job.nBoot);
    angRmse(j) = sqrt(mean(ang.^2));
    nTargets(j) = numel(ang);
end
T = table(repmat(job.pilots, nMethods, 1), repmat(job.snrDb, nMethods, 1), ...
    job.methods(:), repmat(job.trials, nMethods, 1), nTargets, aeMed, aeP90, angMed, ...
    angP90, angLo, angHi, angRmse, 'VariableNames', {'pilots', 'snr_db', 'method', ...
    'trials', 'test_targets', 'array_error_median', 'array_error_p90', ...
    'angle_median_abs_deg', 'angle_p90_abs_deg', 'angle_p90_lo', 'angle_p90_hi', ...
    'angle_rmse_deg'});
end

function x = uniform(rs, halfWidth, n)
% n values (a row) drawn uniformly between -halfWidth and halfWidth.
x = -halfWidth + (2 * halfWidth) * rand(rs, 1, n);
end
