function T = design_calculations(outFile)
%DESIGN_CALCULATIONS  The numbers that follow from the problem statement, before any code.
%   T = DESIGN_CALCULATIONS() reads design/problem_statement.json and the configs it
%   names (configs/radar.json, configs/arrays.json, configs/bumper.json), prints the
%   design table and saves it to reports/design/design_table.csv.
%   T = DESIGN_CALCULATIONS(outFile) saves it to outFile instead; '' saves nothing.
%
%   Each row gives a quantity, its value and unit, the formula it comes from (equations
%   in docs/01_theory.md) and what it means for the design. Base MATLAB only.

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
if nargin < 1
    outFile = fullfile(root, 'reports', 'design', 'design_table.csv');
end
ps = jsondecode(fileread(fullfile(here, 'problem_statement.json')));
radar = jsondecode(fileread(fullfile(root, ps.radar_config)));
arrays = jsondecode(fileread(fullfile(root, 'configs', 'arrays.json')));
bumpers = jsondecode(fileread(fullfile(root, ps.bumper.config)));

rows = cell(0, 6);

%% Radar: range, speed and wavelength from the chirp settings
c = radar.speed_of_light_m_per_s;
sampleTime = radar.adc_samples / radar.sample_rate_hz;
bandwidth = radar.slope_hz_per_s * sampleTime;
fc = radar.start_frequency_hz + bandwidth / 2;
lambda = c / fc;
loopTime = radar.n_tx * radar.chirp_duration_s;
beatMax = radar.sample_rate_hz;
if ~radar.complex_samples
    beatMax = beatMax / 2;
end
vMax = lambda / (4 * loopTime);
rows = add(rows, 'radar', 'sampled bandwidth B', bandwidth / 1e6, 'MHz', 'S N_s / f_s', ...
    'the part of the sweep that is sampled');
rows = add(rows, 'radar', 'wavelength at the sweep centre', lambda * 1e3, 'mm', ...
    'c / (f_0 + B/2)', 'sets every phase in the array formulas');
rows = add(rows, 'radar', 'range resolution', c / (2 * bandwidth), 'm', 'c / (2B)', ...
    'two road users in one range cell must be split by angle');
rows = add(rows, 'radar', 'largest range', c * beatMax / (2 * radar.slope_hz_per_s), 'm', ...
    'c f_s / (2S), complex samples', 'covers the scenario range');
rows = add(rows, 'radar', 'loop time T_l', loopTime * 1e6, 'us', 'N_tx T_c', ...
    'one chirp per transmitter per loop');
rows = add(rows, 'radar', 'largest unambiguous speed v_max', vMax, 'm/s', 'lambda / (4 T_l)', ...
    'faster road users wrap in Doppler');
rows = add(rows, 'radar', 'speed resolution', lambda / (2 * radar.loops * loopTime), 'm/s', ...
    'lambda / (2 N_l T_l)', '');
rows = add(rows, 'radar', 'range shift from Doppler', fc / radar.slope_hz_per_s * 1e3, ...
    'mm per m/s', 'f_c / S', 'removed from every measured range');

%% Array: aperture, resolution and field of view of the virtual line
lay = arrays.(ps.layouts.recordings);
[x, blk] = line_positions(lay.tx, lay.rx);
M = numel(x);
xs = sort(x);
filled = all(abs(diff(xs) - 1) < 1e-9);
spread = sum((x - mean(x)).^2);
spacing = radar.rx_spacing_wavelengths;
filledText = {'gaps in the line', 'filled line, no gaps'};
rows = add(rows, 'array', 'virtual antennas on the line M', M, '', ...
    'N_tx N_rx, positions t + r', filledText{1 + filled});
rows = add(rows, 'array', 'virtual aperture', (max(x) - min(x)) * spacing * lambda * 1e3, 'mm', ...
    '(M - 1) d', 'what the angle resolution depends on');
rows = add(rows, 'array', 'field of view free of grating lobes', ...
    asind(min(1, 1 / (2 * spacing))), 'deg (+-)', 'asin(lambda / (2d))', ...
    'd = lambda/2 covers +-90 deg');
fftRes0 = asind(2 / M);
rows = add(rows, 'array', 'angle FFT resolution at broadside', fftRes0, 'deg', 'asin(2 / M)', ...
    sprintf('larger than the %g deg target separation: needs high-resolution methods', ...
    ps.targets.separation_deg));
rows = add(rows, 'array', 'half-power beamwidth at broadside', 2 * asind(0.886 / M), 'deg', ...
    '2 asin(0.886 / M)', '');
angles = ps.scenario.example_angles_deg(:)';
for th = angles(angles ~= 0)
    rows = add(rows, 'array', sprintf('angle FFT resolution at %g deg', th), ...
        asind(sind(th) + 2 / M) - th, 'deg', 'asin(sin(theta) + 2/M) - theta', ...
        'resolution worsens off broadside');
end

%% Accuracy: Cramer-Rao bound for the scenario
snrDet = 10^(ps.scenario.detection_snr_db / 10);
nSnap = ps.scenario.snapshots_per_detection;
target = deg2rad(ps.targets.angle_std_deg);
for th = angles
    crbStd = sqrt(1 / (2 * nSnap * snrDet * pi^2 * cosd(th)^2 * spread));
    rows = add(rows, 'accuracy', sprintf('CRB std, one source at %g deg', th), rad2deg(crbStd), ...
        'deg', '1 / sqrt(2 N SNR pi^2 cos^2(theta) sum (x - mean x)^2)', ...
        sprintf('%g dB, %d snapshot', ps.scenario.detection_snr_db, nSnap));
    snrNeed = 1 / (2 * nSnap * target^2 * pi^2 * cosd(th)^2 * spread);
    rows = add(rows, 'accuracy', ...
        sprintf('SNR for %g deg std at %g deg', ps.targets.angle_std_deg, th), ...
        10 * log10(snrNeed), 'dB', ...
        'the same bound solved for SNR', ...
        'below this no estimator meets the target');
end
sep = ps.targets.separation_deg;
crb2 = crb_two_sources(x, deg2rad([-sep / 2, sep / 2]), snrDet, nSnap);
rows = add(rows, 'accuracy', sprintf('CRB std, two sources %g deg apart', sep), ...
    rad2deg(sqrt(crb2(1))), 'deg', 'deterministic CRB, (D^H P_perp D) o P^T', ...
    sprintf('%g dB each, %d snapshot, centred on broadside', ps.scenario.detection_snr_db, nSnap));

%% TDM motion phase on the recordings' layout
phasePerSpeed = 4 * pi * radar.chirp_duration_s / lambda;
slopeGain = sum((x - mean(x)) .* (blk - mean(blk))) / spread;
errPerSpeed = asind(slopeGain * phasePerSpeed / pi);
rows = add(rows, 'motion', 'phase of the next transmitter per m/s', phasePerSpeed, ...
    'rad per m/s', '4 pi T_c / lambda', 'added to the whole block of that transmitter');
rows = add(rows, 'motion', 'angle error per m/s without correction', errPerSpeed, 'deg per m/s', ...
    'asin(c_b 4 pi T_c / (pi lambda)), c_b = LS slope of the block index on x', ...
    'at broadside, first order in the phase');
rows = add(rows, 'motion', 'angle error at v_max without correction', ...
    asind(slopeGain * phasePerSpeed * vMax / pi), 'deg', 'the same at v = v_max', ...
    sprintf('above the %g deg target: correct the motion phase', ps.targets.angle_std_deg));

%% Partly calibrated view: cost of unknown phase offsets between transmitter blocks
names = fieldnames(ps.layouts);
for i = 1:numel(names)
    L = arrays.(ps.layouts.(names{i}));
    [xb, bb] = line_positions(L.tx, L.rx, true);
    inside = 0;
    for b = unique(bb)'
        xi = xb(bb == b);
        inside = inside + sum((xi - mean(xi)).^2);
    end
    rows = add(rows, 'partly calibrated', sprintf('std ratio, block offsets unknown, %s', ...
        ps.layouts.(names{i})), sqrt(sum((xb - mean(xb)).^2) / inside), '', ...
        'sqrt(sum (x - mean x)^2 / sum_b sum (x - block mean)^2)', ...
        'one source: the price of not knowing the offsets');
end

%% Calibration: how well the channels must match
calStd = deg2rad(ps.targets.calibrated_angle_std_deg);
phaseAllowed = calStd * pi * sqrt(spread);
rows = add(rows, 'calibration', sprintf('channel phase std for %g deg angle std', ...
    ps.targets.calibrated_angle_std_deg), rad2deg(phaseAllowed), 'deg', ...
    'sigma_theta pi cos(theta) sqrt(sum (x - mean x)^2), at broadside', ...
    'what the calibration must reach');
pilotSnr = 1 / (2 * ps.targets.pilots * phaseAllowed^2);
rows = add(rows, 'calibration', sprintf('pilot SNR for that, %d pilots', ps.targets.pilots), ...
    10 * log10(pilotSnr), 'dB', '1 / (2 P sigma_phi^2), high-SNR phase noise', ...
    'per antenna, per pilot');

%% Bumper
bm = bumpers.bumpers.(ps.bumper.model);
plastic = bm.layers(ps.bumper.plastic_layer);
lambda0 = c / bm.freq_hz;
rows = add(rows, 'bumper', 'half-wave thickness of the plastic', ...
    lambda0 / (2 * sqrt(plastic.eps_real)) * 1e3, 'mm', 'lambda_0 / (2 sqrt(eps_r))', ...
    sprintf('the %.2f mm plastic is %.2f half waves thick', plastic.thickness_um / 1e3, ...
    plastic.thickness_um * 1e-6 / (lambda0 / (2 * sqrt(plastic.eps_real)))));
mc = ps.bumper.measured_case;
k0 = 2 * pi * mc.freq_hz / c;
rows = add(rows, 'bumper', 'one-pass phase of the measured sheet', ...
    -rad2deg(k0 * mc.thickness_mm * 1e-3 * (sqrt(mc.eps_real) - 1)), 'deg', ...
    '-k_0 d (n - 1)', 'a check of the slab model against a published measurement');
shortest = inf;
for th = ps.bumper.ripple_angles_deg(:)'
    period = rad2deg(lambda0 / (2 * bm.distance_m * sind(th)));
    shortest = min(shortest, period);
    rows = add(rows, 'bumper', sprintf('one-way bounce ripple period at %g deg', th), ...
        period, 'deg', 'lambda / (2 D sin(theta))', ...
        sprintf('bumper %g mm from the array', bm.distance_m * 1e3));
end
rows = add(rows, 'bumper', 'calibration angle spacing for the two-way first bounce', ...
    shortest / 2 / ps.bumper.samples_per_ripple, 'deg', ...
    'shortest period / 2 (two way) / samples per period', ...
    'later round trips ripple faster but are weaker; the study checks held-out angles');

%% Statistics: how many Monte Carlo trials
z = sqrt(2) * erfinv(ps.statistics.confidence);
h = ps.statistics.rmse_relative_halfwidth;
rows = add(rows, 'statistics', sprintf('trials for +-%g%% RMSE interval', 100 * h), ...
    ceil((z / h)^2 / 2), 'trials', ...
    'n = (z / h)^2 / 2, since std(RMSE estimate) = RMSE / sqrt(2n)', '');
hp = ps.statistics.probability_halfwidth;
rows = add(rows, 'statistics', sprintf('trials for +-%g probability interval', hp), ...
    ceil(z^2 * 0.25 / hp^2), 'trials', 'n = z^2 p (1 - p) / h^2 at p = 0.5', 'worst case');

%% Detection: OS-CFAR threshold on the non-coherent sum of the virtual channels
cf = ps.cfar;
outer = (2 * (cf.guard_cells + cf.training_cells) + 1);
inner = (2 * cf.guard_cells + 1);
nTrain = prod(outer) - prod(inner);
osRank = max(1, min(nTrain, round(cf.rank_fraction * nTrain)));
nChan = radar.n_tx * radar.n_rx;
alpha = os_cfar_alpha(nTrain, osRank, cf.pfa, nChan);
rows = add(rows, 'detection', 'OS-CFAR training cells', nTrain, 'cells', ...
    '(2(g + t) + 1)^2 box minus (2g + 1)^2 guard box, per axis', ...
    sprintf('the order statistic is cell %d (%g of them)', osRank, cf.rank_fraction));
rows = add(rows, 'detection', ...
    sprintf('OS-CFAR threshold factor, Pfa %g, %d channels', cf.pfa, nChan), ...
    10 * log10(alpha), 'dB', ...
    'P_fa(alpha) = int Beta(u) Q(K, alpha F_K^-1(u)) du', ...
    'noise is Gamma(K) after summing K channels');

T = cell2table(rows, 'VariableNames', ...
    {'section', 'quantity', 'value', 'unit', 'formula', 'meaning'});
print_table(T);
if ~isempty(outFile)
    folder = fileparts(outFile);
    if ~isfolder(folder)
        mkdir(folder);
    end
    writetable(T, outFile);
    fprintf('saved %s\n', outFile);
end
end

function rows = add(rows, section, quantity, value, unit, formula, meaning)
rows(end + 1, :) = {section, quantity, value, unit, formula, meaning};
end

function [x, blk] = line_positions(tx, rx, allRows)
%LINE_POSITIONS  Horizontal positions and transmitter index of the virtual antennas.
%   By default only the antennas at zero height (the azimuth line); with allRows true,
%   every virtual antenna (the azimuth line at zero elevation sees all of them).
if nargin < 3
    allRows = false;
end
nTx = size(tx, 1);
nRx = size(rx, 1);
x = zeros(nTx * nRx, 1);
z = zeros(nTx * nRx, 1);
blk = zeros(nTx * nRx, 1);
for t = 1:nTx
    for r = 1:nRx
        k = (t - 1) * nRx + r;
        x(k) = tx(t, 1) + rx(r, 1);
        z(k) = tx(t, 2) + rx(r, 2);
        blk(k) = t - 1;
    end
end
if ~allRows
    keep = abs(z) < 1e-9;
    x = x(keep);
    blk = blk(keep);
end
end

function crb = crb_two_sources(x, theta, snr, nSnap)
%CRB_TWO_SOURCES  Deterministic CRB (rad^2) per source, equal powers, unit noise.
A = exp(1j * pi * x(:) * sin(theta(:)'));
D = 1j * pi * (x(:) * cos(theta(:)')) .* A;
Pperp = eye(numel(x)) - A * pinv(A);
P = snr * eye(numel(theta));
F = 2 * nSnap * real((D' * Pperp * D) .* P.');
crb = diag(inv(F));
end

function alpha = os_cfar_alpha(nTrain, osRank, pfa, nChan)
%OS_CFAR_ALPHA  Threshold factor of OS-CFAR for Gamma(nChan) noise (docs/01_theory.md 1.1).
%   Same formula as mimo.frontend.os_cfar_alpha; repeated here so the design step runs
%   before the package exists.
a = osRank;
b = nTrain - osRank + 1;
logB = gammaln(a) + gammaln(b) - gammaln(a + b);
uMode = (a - 1) / (a + b - 2);
betaPdf = @(u) exp((a - 1) * log(u) + (b - 1) * log1p(-u) - logB);
pfaOf = @(al) integral(@(u) betaPdf(u) .* gammainc(al * gammaincinv(u, nChan), nChan, 'upper'), ...
    0, 1, 'Waypoints', uMode, 'RelTol', 1e-9, 'AbsTol', 0);
g = @(la) log(max(pfaOf(exp(la)), 1e-300)) - log(pfa);
alpha = exp(fzero(g, [log(1e-4), log(1e4)]));
end

function print_table(T)
fprintf('\nDesign calculations\n');
section = '';
for i = 1:height(T)
    if ~strcmp(T.section{i}, section)
        section = T.section{i};
        fprintf('\n%s\n', upper(section));
    end
    fprintf('  %-52s %12.4g  %-12s %s\n', T.quantity{i}, T.value(i), T.unit{i}, T.meaning{i});
end
fprintf('\n');
end
