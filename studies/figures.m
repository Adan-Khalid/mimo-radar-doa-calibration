function rows = figures(mode, outRoot)
%FIGURES  Draw every figure of the README and the docs from the report tables.
%   rows = figures(mode, outRoot) reads the tables the studies wrote under outRoot
%   (reports/ in 'full' mode, reports/quick/ in 'quick' mode; figures(mode) uses that
%   folder) and draws each figure in one style (mimo.report.figure_style) as a 150 dpi
%   PNG in outRoot/figures/. It writes outRoot/figures/figures.csv and returns the same
%   table, one row per figure: figure, made_from (its tables and configs, relative to the
%   repository), status (PASS, FAIL or SKIPPED) and note.
%
%   Each figure is drawn on its own. A figure whose input is missing is SKIPPED (a quick
%   run without the recordings has no real-data tables); one that stops with an error is
%   FAIL and the others still run. Once all are tried, any FAIL raises an error that
%   names them, so run_all marks the step as failed.
%
%   In 'full' mode the hero figure and the social preview (exactly 1280 x 640 pixels),
%   both drawn from the simulation tables, are copied to assets/hero.png and
%   assets/social-preview.png, and the demo frames of the recordings (900 x 390 pixels
%   each) are joined into assets/demo.gif (1.6 s a frame, 3 s on the last), which must
%   stay under 8 MB. In 'quick' mode they stay in the figures folder. Base MATLAB only.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})} = 'quick'
    outRoot {mustBeText} = ''
end
root = fileparts(fileparts(mfilename('fullpath')));
if isempty(which('mimo.report.figure_style'))
    addpath(fullfile(root, 'src'));
end
outRoot = char(outRoot);
if isempty(outRoot)
    outRoot = fullfile(root, 'reports');
    if strcmp(mode, 'quick')
        outRoot = fullfile(outRoot, 'quick');
    end
elseif isempty(regexp(outRoot, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
    outRoot = fullfile(root, outRoot);  % a relative folder is taken from the repository
end
outRoot = regexprep(outRoot, '[\\/]+$', '');
ctx = struct('root', root, 'outRoot', outRoot, 'rel', repo_relative(outRoot, root), ...
    'figDir', fullfile(outRoot, 'figures'), 'assets', fullfile(root, 'assets'), ...
    'full', strcmp(mode, 'full'), 'S', mimo.report.figure_style());
if ~isfolder(ctx.figDir)
    mkdir(ctx.figDir);
end

% Inputs are paths relative to the repository: report tables under outRoot, configs under
% configs/. A figure is drawn only when every one of its inputs exists.
rep = @(varargin) cellfun(@(p) [ctx.rel, '/', p], varargin, 'UniformOutput', false);
estimators = {'configs/studies/estimators.json'};
demo = rep('real/demo_pairs.csv', 'real/demo_snapshots.csv', 'real/two_objects.csv');
hero = rep('sim/resolution.csv', 'tdm/tdm_vs_speed.csv', 'bumper/calibration.csv');
jobs = {
    'arrays.png', {'configs/arrays.json'}, @fig_arrays
    'estimators_rmse_vs_snr.png', rep('sim/rmse_vs_snr.csv'), @fig_rmse_vs_snr
    'estimators_rmse_vs_snapshots.png', rep('sim/rmse_vs_snapshots.csv'), ...
    @fig_rmse_vs_snapshots
    'estimators_resolution.png', [rep('sim/resolution.csv'), estimators], @fig_resolution
    'estimators_phase.png', rep('sim/resolution_vs_phase.csv'), @fig_phase
    'estimators_runtime.png', [rep('runtime/runtime.csv', 'sim/rmse_vs_snr.csv'), ...
    estimators], @fig_runtime
    'tdm_motion_phase.png', rep('tdm/tdm_vs_speed.csv'), @fig_tdm
    'imperfections.png', rep('sim/imperfections.csv'), @fig_imperfections
    'calibration_pilots.png', rep('sim/calibration_vs_pilots.csv', ...
    'sim/calibration_vs_snr.csv', 'sim/calibration_unstructured_truth.csv'), ...
    @fig_calibration_pilots
    'bumper_transmission.png', rep('bumper/transmission.csv'), @fig_bumper_transmission
    'bumper_error.png', rep('bumper/error_vs_angle.csv'), @fig_bumper_error
    'bumper_calibration.png', rep('bumper/calibration.csv'), @fig_bumper_calibration
    'partcal_offset.png', rep('partcal/offset.csv', 'partcal/snr.csv'), @fig_partcal_offset
    'partcal_speed.png', rep('partcal/speed.csv', 'partcal/wraps.csv'), @fig_partcal_speed
    'partcal_joint.png', rep('partcal/wraps_vs_separation.csv'), @fig_partcal_joint
    'real_spectra.png', rep('real/tuning_example_snapshots.csv', ...
    'real/tuning_error_vs_angle.csv'), @fig_real_spectra
    'real_calibration.png', rep('real/tuning_checks.json', 'real/tuning_motion_phase.csv'), ...
    @fig_real_calibration
    'real_errors.png', rep('real/test_error_quantiles.csv'), @fig_real_errors
    'real_two_objects.png', rep('real/two_objects.csv'), @fig_real_two_objects
    'real_receiver_mismatch.png', rep('real/receiver_mismatch.csv'), @fig_receiver_mismatch
    'real_example_pair.png', demo, @fig_real_example
    'demo_frame_*.png', demo, @fig_demo_frames
    'hero.png', hero, @fig_hero
    'social-preview.png', hero, @fig_social
    };

n = size(jobs, 1);
[madeFrom, status, notes] = deal(cell(n, 1));
for i = 1:n
    inputs = jobs{i, 2};
    madeFrom{i} = strjoin(inputs, ', ');
    % A file from an earlier run must not stand in for a figure that is not drawn this time.
    delete_outputs(ctx.figDir, jobs{i, 1});
    missing = inputs(~cellfun(@(p) isfile(fullfile(root, p)), inputs));
    if ~isempty(missing)
        [status{i}, notes{i}] = deal('SKIPPED', ['missing input ', strjoin(missing, ', ')]);
    else
        try
            notes{i} = jobs{i, 3}(ctx, jobs{i, 1});
            status{i} = 'PASS';
        catch err
            [status{i}, notes{i}] = deal('FAIL', error_note(err, root));
        end
    end
    close_figures();
    fprintf('%-34s %-7s %s\n', jobs{i, 1}, status{i}, notes{i});
end
rows = table(jobs(:, 1), madeFrom, status, notes, 'VariableNames', ...
    {'figure', 'made_from', 'status', 'note'});
mimo.report.write_table(rows, fullfile(ctx.figDir, 'figures.csv'));
failed = strcmp(status, 'FAIL');
fprintf('%d of %d figures drawn, %d skipped, %d failed\n', sum(strcmp(status, 'PASS')), n, ...
    sum(strcmp(status, 'SKIPPED')), sum(failed));
if any(failed)
    error('figures:failed', '%d figure(s) failed: %s', sum(failed), ...
        strjoin(jobs(failed, 1).', ', '));
end
end

% Arrays and simulation studies

function note = fig_arrays(ctx, name)
% Transmitters, receivers and virtual array of the three layouts in configs/arrays.json.
S = ctx.S;
show = {'uw_2x4', 'Recordings: 2 TX x 4 RX'
    'uw_2x4_alt', 'Recordings, other TX hypothesis'
    'awr1843_3x4', 'AWR1843 board: 3 TX x 4 RX'};
virtColour = hex('#6250d6');
[fig, tl] = mimo.report.new_figure(S, px(7.2), px(6.6), size(show, 1), 1);
counts = zeros(1, size(show, 1));
hU = gobjects(1, 0);
for i = 1:size(show, 1)
    arr = mimo.array.load_layout(show{i, 1});
    V = arr.virtual;
    onLine = false(arr.nVirtual, 1);
    onLine(mimo.array.azimuth_line(arr)) = true;
    ax = new_axes(tl, S);
    hT = scatter(ax, arr.tx(:, 1), arr.tx(:, 2) + 4.0, 60, S.orange, '^', 'filled', ...
        'DisplayName', 'Transmitters');
    hR = scatter(ax, arr.rx(:, 1), arr.rx(:, 2) + 2.4, 40, S.blue, 'o', 'filled', ...
        'DisplayName', 'Receivers');
    hV = scatter(ax, V(onLine, 1), V(onLine, 2), 40, virtColour, 's', 'filled', ...
        'DisplayName', 'Virtual, azimuth line');
    if any(~onLine)
        hU = scatter(ax, V(~onLine, 1), V(~onLine, 2), 40, virtColour, 's', 'LineWidth', 1.3, ...
            'DisplayName', 'Virtual, raised row');
    end
    virtNames = arrayfun(@(t, r) sprintf('T%dR%d', t, r), arr.txOf, arr.rxOf, ...
        'UniformOutput', false);
    text(ax, V(:, 1), V(:, 2) - 0.62, virtNames, 'HorizontalAlignment', 'center', ...
        'FontSize', 6, 'Color', S.tick, 'Interpreter', 'none');
    txNames = arrayfun(@(t) sprintf('TX%d', t), (1:arr.nTx).', 'UniformOutput', false);
    text(ax, arr.tx(:, 1) + 0.13, arr.tx(:, 2) + 4.0, txNames, 'FontSize', 7, ...
        'Color', S.tick, 'Interpreter', 'none');
    set(ax, 'YTick', [0.5, 2.4, 4.4], 'YTickLabel', {'virtual', 'RX', 'TX'}, 'YGrid', 'off', ...
        'XTick', 0:7, 'XLim', [-0.5, 7.5], 'YLim', [-1.2, 5.6]);
    counts(i) = sum(onLine);
    ttl(ax, S, sprintf('%s: %d virtual antennas on the azimuth line', show{i, 2}, counts(i)));
    if i < size(show, 1)
        set(ax, 'XTickLabel', {});
    end
end
xlab(ax, S, 'Horizontal position (half wavelengths)');
% The last layout has a raised row, so every legend entry is drawn in the last panel.
leg_tile(ax, S, [hT, hR, hV, hU], 'south', 4);
save_one(fig, ctx, name);
note = sprintf('virtual antennas on the azimuth line: %d, %d, %d', counts);
end

function note = fig_rmse_vs_snr(ctx, name)
S = ctx.S;
T = report_table(ctx, 'sim/rmse_vs_snr.csv');
ns = unique(T.snapshots).';
[fig, tl] = mimo.report.new_figure(S, px(8.6), px(3.4), 1, numel(ns));
axs = gobjects(1, numel(ns));
for q = 1:numel(ns)
    ax = new_axes(tl, S);
    axs(q) = ax;
    sub = T(T.snapshots == ns(q), :);
    h = [method_lines(ax, sub, S.estimators, 'method', 'snr_db', 'rmse_deg'), ...
        crb_line(ax, S, sub, 'snr_db')];
    set(ax, 'YScale', 'log');
    xlab(ax, S, 'SNR per antenna (dB)');
    ttl(ax, S, sprintf('%d %s, two sources 20 deg apart', ns(q), plural(ns(q), 'snapshot')));
end
log_panels(axs, S, 'RMSE (deg)');
leg_in(axs(end), S, h, 'northeast');
note = save_one(fig, ctx, name);
end

function note = fig_rmse_vs_snapshots(ctx, name)
S = ctx.S;
T = report_table(ctx, 'sim/rmse_vs_snapshots.csv');
[fig, tl] = mimo.report.new_figure(S, px(5.2), px(3.4), 1, 1);
ax = new_axes(tl, S);
h = [method_lines(ax, T, S.estimators, 'method', 'snapshots', 'rmse_deg'), ...
    crb_line(ax, S, T, 'snapshots')];
ns = unique(T.snapshots).';
set(ax, 'XScale', 'log', 'YScale', 'log', 'XTick', ns, 'XTickLabel', num_labels(ns));
nice_log(ax, 'Y');
xlab(ax, S, 'Snapshots');
ylab(ax, S, 'RMSE (deg)');
ttl(ax, S, sprintf('RMSE against snapshots, %g dB', unique(T.snr_db)));
leg_in(ax, S, h, 'northeast');
note = save_one(fig, ctx, name);
end

function note = fig_resolution(ctx, name)
S = ctx.S;
T = report_table(ctx, 'sim/resolution.csv');
cfg = mimo.util.config('studies/estimators');
beamwidth = r2d(asin(2 / cfg.n_antennas));  % angle FFT resolution asin(2/M) at broadside
caseCol = T.('case');
snrs = unique(T.snr_db(strcmp(caseCol, 'single'))).';
cases = [num2cell(snrs), {unique(T.snr_db(strcmp(caseCol, 'coherent')))}
    repmat({'single'}, 1, numel(snrs)), {'coherent'}];
[fig, tl] = mimo.report.new_figure(S, px(10.5), px(3.6), 1, size(cases, 2));
axs = gobjects(1, size(cases, 2));
for q = 1:size(cases, 2)
    ax = new_axes(tl, S);
    axs(q) = ax;
    sub = T(strcmp(caseCol, cases{2, q}) & T.snr_db == cases{1, q}, :);
    h = method_lines(ax, sub, S.estimators, 'method', 'separation_deg', 'p_resolved', ...
        {'p_lo', 'p_hi'});
    xline(ax, beamwidth, '--', 'Color', S.muted, 'LineWidth', 0.8, 'HandleVisibility', 'off');
    xlab(ax, S, 'Separation (deg)');
    if strcmp(cases{2, q}, 'single')
        ttl(ax, S, sprintf('One snapshot, %g dB', cases{1, q}));
    else
        ttl(ax, S, sprintf('Coherent pair, %d snapshots, %g dB', unique(sub.snapshots), ...
            cases{1, q}));
    end
    if q == 1
        hFirst = h;
    end
end
set(axs, 'YLim', [-0.02, 1.02]);
ylab(axs(1), S, 'Probability of resolution');
text(axs(1), beamwidth - 0.3, 0.04, 'asin(2/M)', 'Color', S.tick, 'FontSize', 7.5, ...
    'Interpreter', 'none', 'HorizontalAlignment', 'right');
% Below the panels: inside, the curves of the best methods run through the legend.
leg_tile(axs(1), S, hFirst, 'south', numel(hFirst));
note = save_one(fig, ctx, name);
end

function note = fig_phase(ctx, name)
% Two sources a fixed separation apart in one snapshot, against the phase difference of
% their echoes at the centre of the array: probability of resolution, then RMSE.
S = ctx.S;
T = report_table(ctx, 'sim/resolution_vs_phase.csv');
setting = sprintf('%g deg apart, one snapshot, %g dB', unique(T.separation_deg), ...
    unique(T.snr_db));
phases = unique(T.phase_deg).';
ticks = phases(mod(phases, 30) == 0);
[fig, tl] = mimo.report.new_figure(S, px(8.6), px(3.6), 1, 2);
ax1 = new_axes(tl, S);
method_lines(ax1, T, S.estimators, 'method', 'phase_deg', 'p_resolved', {'p_lo', 'p_hi'});
set(ax1, 'YLim', [-0.02, 1.02]);
ylab(ax1, S, 'Probability of resolution');
ttl(ax1, S, ['Resolution, ', setting]);
ax2 = new_axes(tl, S);
h = [method_lines(ax2, T, S.estimators, 'method', 'phase_deg', 'rmse_deg', ...
    {'rmse_lo', 'rmse_hi'}), crb_line(ax2, S, T, 'phase_deg')];
set(ax2, 'YScale', 'log');
nice_log(ax2, 'Y');
ylab(ax2, S, 'RMSE (deg)');
ttl(ax2, S, ['RMSE, ', setting]);
for ax = [ax1, ax2]
    set(ax, 'XLim', [phases(1), phases(end)], 'XTick', ticks);
    xlab(ax, S, 'Phase difference at the array centre (deg)');
end
leg_tile(ax2, S, h, 'south', ceil(numel(h) / 2));
note = save_one(fig, ctx, name);
end

function note = fig_runtime(ctx, name)
% Time per call against array size, then accuracy against time at the array size of the
% estimator study (open markers: one snapshot).
S = ctx.S;
T = report_table(ctx, 'runtime/runtime.csv');
A = report_table(ctx, 'sim/rmse_vs_snr.csv');
cfg = mimo.util.config('studies/estimators');
nAnt = cfg.n_antennas;
accuracySnr = 10;
ns = unique(T.snapshots).';
sizes = unique(T.n_antennas).';
[fig, tl] = mimo.report.new_figure(S, px(12.6), px(3.3), 1, numel(ns) + 1);
axs = gobjects(1, numel(ns));
for q = 1:numel(ns)
    ax = new_axes(tl, S);
    axs(q) = ax;
    h = method_lines(ax, T(T.snapshots == ns(q), :), S.estimators, 'method', 'n_antennas', ...
        'median_ms');
    set(ax, 'XScale', 'log', 'YScale', 'log', 'XTick', sizes, 'XTickLabel', num_labels(sizes));
    xlab(ax, S, 'Antennas');
    ttl(ax, S, sprintf('Time per call, %d %s', ns(q), plural(ns(q), 'snapshot')));
    if q == 1
        hFirst = h;
    end
end
log_panels(axs, S, 'Median time (ms)');
leg_tile(axs(1), S, hFirst, 'south', numel(hFirst));

ax = new_axes(tl, S);
for st = S.estimators
    pts = zeros(numel(ns), 4);
    for q = 1:numel(ns)
        t = T.median_ms(strcmp(T.method, st.key) & T.snapshots == ns(q) & T.n_antennas == nAnt);
        a = A(strcmp(A.method, st.key) & A.snapshots == ns(q) & A.snr_db == accuracySnr, :);
        if numel(t) ~= 1 || height(a) ~= 1
            error('figures:runtime', 'no single run time or accuracy row for %s', st.key);
        end
        pts(q, :) = [t, a.rmse_deg, a.rmse_lo, a.rmse_hi];
    end
    plot(ax, pts(:, 1), pts(:, 2), 'Color', st.color, 'LineStyle', st.ls, 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
    for q = 1:numel(ns)
        face = st.color;
        if ns(q) == 1
            face = S.surface;
        end
        errorbar(ax, pts(q, 1), pts(q, 2), pts(q, 2) - pts(q, 3), pts(q, 4) - pts(q, 2), ...
            'LineStyle', 'none', 'Marker', st.marker, 'Color', st.color, ...
            'MarkerFaceColor', face, 'MarkerSize', 5, 'LineWidth', 0.8, 'CapSize', 3, ...
            'HandleVisibility', 'off');
    end
end
set(ax, 'XScale', 'log', 'YScale', 'log');
nice_log(ax, 'X');
nice_log(ax, 'Y');
xlab(ax, S, sprintf('Median time per call (ms), %d antennas', nAnt));
ylab(ax, S, sprintf('RMSE at %g dB (deg)', accuracySnr));
ttl(ax, S, 'Accuracy against time (open: 1 snapshot)');
note = save_one(fig, ctx, name);
end

function note = fig_tdm(ctx, name)
S = ctx.S;
T = report_table(ctx, 'tdm/tdm_vs_speed.csv');
layouts = unique(T.layout, 'stable');
[fig, tl] = mimo.report.new_figure(S, px(9.4), px(3.5), 1, numel(layouts));
axs = gobjects(1, numel(layouts));
vmax = zeros(1, numel(layouts));
for q = 1:numel(layouts)
    ax = new_axes(tl, S);
    axs(q) = ax;
    sub = T(strcmp(T.layout, layouts{q}), :);
    vmax(q) = sub.vmax_mps(1);
    h = method_lines(ax, sub, S.tdm, 'case', 'speed_mps', 'p90_abs_deg', {'p90_lo', 'p90_hi'});
    span_lines(ax, S, vmax(q), max(sub.speed_mps));
    set(ax, 'YScale', 'log');
    xlab(ax, S, 'Radial speed (m/s)');
    ttl(ax, S, sprintf('%s, v_max = %.1f m/s', layout_title(layouts{q}), vmax(q)));
    if q == 1
        hFirst = h;
    end
end
log_panels(axs, S, '90th percentile angle error (deg)');
for q = 1:numel(axs)
    yl = axs(q).YLim;
    text(axs(q), vmax(q), yl(1) * (yl(2) / yl(1))^0.04, ' v_max', 'Color', S.tick, ...
        'FontSize', 7.5, 'Interpreter', 'none', 'VerticalAlignment', 'bottom');
end
leg_in(axs(1), S, hFirst, 'east');
note = save_one(fig, ctx, name);
end

function note = fig_imperfections(ctx, name)
S = ctx.S;
T = report_table(ctx, 'sim/imperfections.csv');
kinds = {'gain_phase', 'Gain-phase error, phase std (deg)'
    'coupling', 'Receiver coupling at one spacing (dB)'
    'position', 'Position error std (half wavelengths)'};
[fig, tl] = mimo.report.new_figure(S, px(10.5), px(3.4), 1, size(kinds, 1));
axs = gobjects(1, size(kinds, 1));
for q = 1:size(kinds, 1)
    ax = new_axes(tl, S);
    axs(q) = ax;
    h = method_lines(ax, T(strcmp(T.kind, kinds{q, 1}), :), S.methods, 'method', 'level', ...
        'median_abs_deg');
    set(ax, 'YScale', 'log');
    xlab(ax, S, kinds{q, 2});
end
log_panels(axs, S, 'Median angle error (deg)');
% One title for the three panels, as the first panel's: it starts at that panel's left
% edge and runs on over the others, which have no title of their own.
ttl(axs(1), S, 'Two sources 20 deg apart, one snapshot, 20 dB, no calibration');
leg_in(axs(end), S, h, 'northwest');
note = save_one(fig, ctx, name);
end

function note = fig_calibration_pilots(ctx, name)
S = ctx.S;
sweeps = {'calibration_vs_pilots.csv', 'pilots', 'Pilots'
    'calibration_vs_snr.csv', 'snr_db', 'Pilot SNR per antenna (dB)'
    'calibration_unstructured_truth.csv', 'pilots', 'Pilots'};
[fig, tl] = mimo.report.new_figure(S, px(12.6), px(3.4), 1, size(sweeps, 1));
axs = gobjects(1, size(sweeps, 1));
tables = cell(1, size(sweeps, 1));
for q = 1:size(sweeps, 1)
    T = report_table(ctx, ['sim/', sweeps{q, 1}]);
    tables{q} = T;
    ax = new_axes(tl, S);
    axs(q) = ax;
    h = method_lines(ax, T, S.calPilots, 'method', sweeps{q, 2}, 'angle_p90_abs_deg', ...
        {'angle_p90_lo', 'angle_p90_hi'});
    set(ax, 'YScale', 'log');
    if strcmp(sweeps{q, 2}, 'pilots')
        pilots = unique(T.pilots).';
        set(ax, 'XScale', 'log', 'XTick', pilots, 'XTickLabel', num_labels(pilots));
    end
    xlab(ax, S, sweeps{q, 3});
    if q == 2
        hLegend = h;
    end
end
log_panels(axs, S, '90th percentile angle error (deg)');
ttl(axs(1), S, sprintf('Gain-phase and coupling, pilot SNR %g dB', unique(tables{1}.snr_db)));
ttl(axs(2), S, sprintf('%g pilots, pilot SNR varied', unique(tables{2}.pilots)));
ttl(axs(3), S, 'Truth: independent gain per virtual antenna');
leg_tile(axs(2), S, hLegend, 'south', numel(hLegend));
note = save_one(fig, ctx, name);
end

% Bumper

function note = fig_bumper_transmission(ctx, name)
% One pass through the bumper relative to free space, as the bumper study tabulates it.
S = ctx.S;
Tr = report_table(ctx, 'bumper/transmission.csv');
bumpers = {'default', 'Painted', S.blue; 'unpainted', 'Plastic only', S.orange};
pols = {'TE', '-'; 'TM', '--'};
[fig, tl] = mimo.report.new_figure(S, px(9.0), px(3.3), 1, 2);
axM = new_axes(tl, S);
axP = new_axes(tl, S);
h = gobjects(1, 0);
for b = 1:size(bumpers, 1)
    for q = 1:size(pols, 1)
        sel = strcmp(Tr.bumper, bumpers{b, 1}) & strcmp(Tr.pol, pols{q, 1});
        r = sortrows(Tr(sel, :), 'incidence_deg');
        if height(r) < 2
            error('figures:bumper', 'no transmission rows for bumper %s, %s', bumpers{b, 1}, ...
                pols{q, 1});
        end
        h(end + 1) = plot(axM, r.incidence_deg, r.t_mag_db, 'Color', bumpers{b, 3}, ...
            'LineStyle', pols{q, 2}, 'LineWidth', 1.4, ...
            'DisplayName', sprintf('%s, %s', bumpers{b, 2}, pols{q, 1})); %#ok<AGROW>
        % The table holds the phase in (-180, 180]; unwrapped along the incidence angle.
        plot(axP, r.incidence_deg, r2d(unwrap(d2r(r.t_phase_deg))), 'Color', bumpers{b, 3}, ...
            'LineStyle', pols{q, 2}, 'LineWidth', 1.4, 'HandleVisibility', 'off');
    end
end
xlab(axM, S, 'Incidence angle (deg)');
xlab(axP, S, 'Incidence angle (deg)');
ylab(axM, S, 'Insertion loss (dB)');
ylab(axP, S, 'Insertion phase (deg, unwrapped)');
ttl(axM, S, 'One pass through the bumper, magnitude');
ttl(axP, S, 'One pass through the bumper, phase');
leg_in(axM, S, h, 'southwest');
note = save_one(fig, ctx, name);
end

function note = fig_bumper_error(ctx, name)
S = ctx.S;
T = report_table(ctx, 'bumper/error_vs_angle.csv');
panels = {'tilt_deg', 'Flat bumper, tilt (deg)'
    'curvature_radius_m', 'Curved bumper, radius (m), no tilt'
    'face_reflection', 'Array face reflection, 5 deg tilt'};
% Light to dark blue; a panel with fewer than four values uses the darkest shades.
shades = [hex('#9dc1ee'); hex('#5a9be4'); hex('#2a78d6'); hex('#174c8f')];
[fig, tl] = mimo.report.new_figure(S, px(11.0), px(3.3), 1, size(panels, 1));
axs = gobjects(1, size(panels, 1));
for q = 1:size(panels, 1)
    ax = new_axes(tl, S);
    axs(q) = ax;
    sub = T(strcmp(T.sweep, panels{q, 1}), :);
    vals = unique(sub.value).';
    h = gobjects(1, numel(vals));
    for i = 1:numel(vals)
        r = sortrows(sub(sub.value == vals(i), :), 'angle_deg');
        h(i) = plot(ax, r.angle_deg, r.error_deg, 'LineWidth', 1.3, ...
            'Color', shades(min(max(i + 4 - numel(vals), 1), 4), :), ...
            'DisplayName', sprintf('%g', vals(i)));
    end
    yline(ax, 0, 'Color', S.muted, 'LineWidth', 0.6, 'HandleVisibility', 'off');
    xlab(ax, S, 'True angle (deg)');
    ttl(ax, S, panels{q, 2});
    leg_in(ax, S, h, 'southeast', 'NumColumns', 2);
end
linkaxes(axs, 'y');
ylab(axs(1), S, 'Angle error, angle FFT (deg)');
note = save_one(fig, ctx, name);
end

function note = fig_bumper_calibration(ctx, name)
S = ctx.S;
T = report_table(ctx, 'bumper/calibration.csv');
T = T(strcmp(T.sweep, 'angles'), :);
cases = unique(T.('case'), 'stable').';
ticks = [1, 1.5, 2, 3, 5, 7.5, 15];
[fig, tl] = mimo.report.new_figure(S, px(11.0), px(3.5), 1, numel(cases));
axs = gobjects(1, numel(cases));
for q = 1:numel(cases)
    ax = new_axes(tl, S);
    axs(q) = ax;
    h = method_lines(ax, T(strcmp(T.('case'), cases{q}), :), S.calBumper, 'method', ...
        'spacing_deg', 'rms_deg', {'rms_lo', 'rms_hi'});
    set(ax, 'XScale', 'log', 'YScale', 'log', 'XTick', ticks, 'XTickLabel', num_labels(ticks), ...
        'XDir', 'reverse');
    xlab(ax, S, 'Calibration angle spacing (deg)');
    parts = split(cases{q}, '_');
    if startsWith(cases{q}, 'tilt')
        ttl(ax, S, sprintf('Flat bumper, tilt %s deg', parts{2}));
    else
        ttl(ax, S, sprintf('Curved bumper, radius %s m', erase(parts{2}, 'm')));
    end
    if q == 1
        hLegend = h;
    end
end
log_panels(axs, S, 'RMS angle error on held-out angles (deg)');
leg_tile(axs(1), S, hLegend, 'south', numel(hLegend));
note = save_one(fig, ctx, name);
end

% Partly calibrated arrays

function note = fig_partcal_offset(ctx, name)
S = ctx.S;
off = report_table(ctx, 'partcal/offset.csv');
snr = report_table(ctx, 'partcal/snr.csv');
layouts = unique(off.layout, 'stable');
oneM = {'known_fft', 'ignore_fft', 'est_fft', 'overlap_esprit', 'rare', 'block_esprit'};
twoM = {'known_esprit', 'ignore_esprit', 'est_esprit', 'overlap_esprit', 'rare', 'block_esprit'};
snrM = {'known_fft', 'est_fft', 'overlap_esprit', 'rare', 'block_esprit'};
[fig, tl] = mimo.report.new_figure(S, px(11.5), px(3.1 * numel(layouts) + 1.0), ...
    numel(layouts), 3);
for row = 1:numel(layouts)
    a = new_axes(tl, S);
    b = new_axes(tl, S);
    c = new_axes(tl, S);
    lay = layouts{row};
    sub1 = off(strcmp(off.layout, lay) & off.targets == 1, :);
    sub2 = off(strcmp(off.layout, lay) & off.targets == 2, :);
    for k = 1:numel(oneM)
        pc_line(a, S, sub1, 'offset_deg', 'rmse_deg', oneM{k});
    end
    set(a, 'YScale', 'log');
    nice_log(a, 'Y');
    ylab(a, S, {layout_title(lay), 'RMSE, one target (deg)'});
    for k = 1:numel(twoM)
        pc_line(b, S, sub2, 'offset_deg', 'p_resolved', twoM{k});
    end
    ylim(b, [-0.02, 1.02]);
    ylab(b, S, 'Probability of resolution');
    subs = snr(strcmp(snr.layout, lay), :);
    for k = 1:numel(snrM)
        pc_line(c, S, subs, 'snr_db', 'rmse_deg', snrM{k});
    end
    ref = sortrows(subs(strcmp(subs.method, 'known_fft'), :), 'snr_db');
    plot(c, ref.snr_db, ref.crb_cal_deg, '--', 'Color', S.text, 'LineWidth', 1.0, ...
        'HandleVisibility', 'off');
    plot(c, ref.snr_db, ref.crb_offset_deg, ':', 'Color', S.text, 'LineWidth', 1.0, ...
        'HandleVisibility', 'off');
    set(c, 'YScale', 'log');
    nice_log(c, 'Y');
    ylab(c, S, 'RMSE, one target (deg)');
    set([a, b], 'XTick', 0:30:180);
    if row == 1
        ttl(a, S, 'One target, 20 dB');
        ttl(b, S, 'Two targets 10 deg apart, 20 dB');
        ttl(c, S, 'One target, random offsets');
    end
    if row == numel(layouts)
        xlab(a, S, 'Offset on each later block (deg)');
        xlab(b, S, 'Offset on each later block (deg)');
        xlab(c, S, 'SNR per antenna (dB)');
    end
end
bounds = struct('color', S.text, 'ls', {'--', ':'}, 'marker', 'none', 'face', 'none', ...
    'label', {'Bound, offset known', 'Bound, offset unknown'});
entries = [style_entries(S.partcal, unique([oneM, twoM, snrM], 'stable')), bounds];
legend_of(c, S, entries, 'south', 4);
note = save_one(fig, ctx, name);
end

function pc_line(ax, S, rows, xKey, yKey, method)
% One method of the partly calibrated study, with its 95 % interval as a band.
r = sortrows(rows(strcmp(rows.method, method), :), xKey);
if isempty(r)
    return
end
st = mimo.report.pick(S.partcal, method);
if strcmp(yKey, 'rmse_deg')
    band(ax, r.(xKey), r.rmse_lo, r.rmse_hi, st.color);
else
    band(ax, r.(xKey), r.p_lo, r.p_hi, st.color);
end
plot(ax, r.(xKey), r.(yKey), 'Color', st.color, 'LineStyle', st.ls, 'Marker', st.marker, ...
    'MarkerSize', 4, 'MarkerFaceColor', st.color, 'LineWidth', 1.2, 'DisplayName', st.label);
end

function note = fig_partcal_joint(ctx, name)
% Two targets in one cell on the first layout: probability of resolution against their
% separation, one row per SNR and one column per condition.
S = ctx.S;
T = report_table(ctx, 'partcal/wraps_vs_separation.csv');
layout = T.layout{1};
T = T(strcmp(T.layout, layout), :);
shown = {'ignore_esprit', 'hyp_esprit', 'rare', 'block_esprit', 'joint_ml'};
conditions = {'equal speeds', 'one span apart'};
titles = {'equal speeds', 'speeds one Doppler span apart'};
snrs = unique(T.snr_db).';
[fig, tl] = mimo.report.new_figure(S, px(8.6), px(6.2), numel(snrs), numel(conditions));
for row = 1:numel(snrs)
    for col = 1:numel(conditions)
        ax = new_axes(tl, S);
        sub = T(T.snr_db == snrs(row) & strcmp(T.condition, conditions{col}), :);
        for k = 1:numel(shown)
            pc_line(ax, S, sub, 'separation_deg', 'p_resolved', shown{k});
        end
        set(ax, 'YLim', [-0.02, 1.02], 'XLim', [0, max(T.separation_deg)]);
        ttl(ax, S, sprintf('%g dB, %s', snrs(row), titles{col}));
        if col == 1
            ylab(ax, S, 'Probability of resolution');
        end
        if row == numel(snrs)
            xlab(ax, S, 'Separation (deg)');
        end
    end
end
legend_of(ax, S, style_entries(S.partcal, shown), 'south', 3);
note = [layout_title(layout), ', ', save_one(fig, ctx, name)];
end

function note = fig_partcal_speed(ctx, name)
S = ctx.S;
sp = report_table(ctx, 'partcal/speed.csv');
wr = report_table(ctx, 'partcal/wraps.csv');
layouts = unique(sp.layout, 'stable');
speedM = {'known_fft', 'ignore_fft', 'hyp_fft', 'est_fft', 'overlap_esprit', 'rare', ...
    'block_esprit'};
wrapM = {'ignore_esprit', 'hyp_esprit', 'est_esprit', 'overlap_esprit', 'rare', ...
    'block_esprit', 'joint_ml'};
wrapStyles = style_entries(S.partcal, wrapM);
conditions = {'equal speeds', 'one span apart'};
% Equal speeds (filled) sit below each method's tick and one span apart (open) above it,
% on an axis that runs downwards.
offsets = [0.18, -0.18];
faces = {[], S.surface};
nW = numel(wrapStyles);
[fig, tl] = mimo.report.new_figure(S, px(10.5), px(7.2), 2, numel(layouts));
top = gobjects(1, numel(layouts));
bottom = gobjects(1, numel(layouts));
for col = 1:numel(layouts)
    top(col) = new_axes(tl, S, col);
end
for col = 1:numel(layouts)
    bottom(col) = new_axes(tl, S, numel(layouts) + col);
end
for col = 1:numel(layouts)
    lay = layouts{col};
    ax = top(col);
    sub = sp(strcmp(sp.layout, lay), :);
    for k = 1:numel(speedM)
        pc_line(ax, S, sub, 'speed_mps', 'rmse_deg', speedM{k});
    end
    vmax = sub.vmax_mps(1);
    span_lines(ax, S, vmax, max(sub.speed_mps));
    set(ax, 'YScale', 'log');
    nice_log(ax, 'Y');
    xlab(ax, S, 'Radial speed (m/s)');
    ttl(ax, S, sprintf('%s: one target, v_max = %.1f m/s', layout_title(lay), vmax));

    ax = bottom(col);
    subw = wr(strcmp(wr.layout, lay), :);
    for i = 1:nW
        st = wrapStyles(i);
        faces{1} = st.color;
        for j = 1:numel(conditions)
            r = subw(strcmp(subw.method, wrapM{i}) & strcmp(subw.condition, conditions{j}), :);
            if isempty(r) && j == 1
                text(ax, 0.5, i, 'no shared antennas', 'HorizontalAlignment', 'center', ...
                    'FontSize', 7.5, 'Color', S.muted, 'Interpreter', 'none');
            elseif ~isempty(r)
                errorbar(ax, r.p_resolved, i + offsets(j), r.p_resolved - r.p_lo, ...
                    r.p_hi - r.p_resolved, 'horizontal', 'LineStyle', 'none', ...
                    'Marker', st.marker, 'Color', st.color, 'MarkerFaceColor', faces{j}, ...
                    'MarkerSize', 5, 'CapSize', 3, 'LineWidth', 0.9, 'HandleVisibility', 'off');
            end
        end
    end
    labels = {wrapStyles.label};
    if col > 1
        labels(:) = {''};
    end
    set(ax, 'YDir', 'reverse', 'YLim', [0.5, nW + 0.5], 'YTick', 1:nW, 'YTickLabel', labels, ...
        'XLim', [-0.02, 1.02], 'YGrid', 'off');
    xlab(ax, S, 'Probability of resolution, 10 deg apart');
    ttl(ax, S, sprintf('%s: two targets in one cell', layout_title(lay)));
end
ylab(top(1), S, 'RMSE (deg)');
legend_of(top(1), S, style_entries(S.partcal, speedM), 'north', 4);
key = struct('color', S.tick, 'ls', 'none', 'marker', 'o', 'face', {S.tick, S.surface}, ...
    'label', {'Equal speeds', 'Speeds one Doppler span apart (different offsets per target)'});
legend_of(bottom(1), S, key, 'south', 2);
note = save_one(fig, ctx, name);
end

% Recordings

function note = fig_real_spectra(ctx, name)
S = ctx.S;
E = report_table(ctx, 'real/tuning_example_snapshots.csv');
V = report_table(ctx, 'real/tuning_error_vs_angle.csv');
objects = unique(E.object, 'stable');
g = (-900:900).' / 10;
[fig, tl] = mimo.report.new_figure(S, px(13.0), px(3.3), 1, numel(objects) + 1);
for i = 1:numel(objects)
    r = sortrows(E(strcmp(E.object, objects{i}), :), 'antenna');
    pRaw = fft_power(r.x_half_wavelengths, r.raw_re + 1i * r.raw_im, g);
    pCal = fft_power(r.x_half_wavelengths, r.calibrated_re + 1i * r.calibrated_im, g);
    ax = new_axes(tl, S);
    h1 = plot(ax, g, 10 * log10(pRaw / max(pRaw)), '--', 'Color', S.tick, 'LineWidth', 1.3, ...
        'DisplayName', 'Raw');
    h2 = plot(ax, g, 10 * log10(pCal / max(pCal)), '-', 'Color', S.blue, 'LineWidth', 1.3, ...
        'DisplayName', 'Calibrated');
    h3 = xline(ax, r.label_deg(1), ':', 'Color', S.orange, 'LineWidth', 1.0, ...
        'DisplayName', 'Label');
    set(ax, 'XLim', [-90, 90], 'YLim', [-30, 1]);
    xlab(ax, S, 'Azimuth (deg)');
    ttl(ax, S, sprintf('%s, %.1f m, %.0f dB', objects{i}, r.range_m(1), r.snr_db(1)));
    if i == 1
        ylab(ax, S, 'Angle FFT power (dB)');
        leg_tile(ax, S, [h1, h2, h3], 'south', 3);
    end
end
ax = new_axes(tl, S);
centres = 0.5 * (V.label_angle_lo_deg + V.label_angle_hi_deg);
series = {'raw_median_signed_deg', '--s', S.tick, 'Raw'
    'calibrated_median_signed_deg', '-o', S.blue, 'Gains (recording left out)'
    'scaled_median_signed_deg', '-^', S.orange, 'Gains + angle scale'};
h = gobjects(1, size(series, 1));
for k = 1:size(series, 1)
    h(k) = plot(ax, centres, V.(series{k, 1}), series{k, 2}, 'Color', series{k, 3}, ...
        'MarkerSize', 4, 'MarkerFaceColor', series{k, 3}, 'LineWidth', 1.4, ...
        'DisplayName', series{k, 4});
end
yline(ax, 0, 'Color', S.muted, 'LineWidth', 0.6, 'HandleVisibility', 'off');
xlab(ax, S, 'Label azimuth (deg)');
ylab(ax, S, 'Median signed error (deg)');
ttl(ax, S, 'Tuning days, angle FFT');
leg_in(ax, S, h, 'best');
save_one(fig, ctx, name);
note = sprintf('%d detections, %d antennas each', numel(objects), height(E) / numel(objects));
end

function note = fig_real_calibration(ctx, name)
S = ctx.S;
C = mimo.util.read_json(fullfile(ctx.outRoot, 'real', 'tuning_checks.json'));
M = report_table(ctx, 'real/tuning_motion_phase.csv');
[fig, tl] = mimo.report.new_figure(S, px(11.2), px(3.4), 1, 3);

ax = new_axes(tl, S);
G = C.geometry;
x = G.shift_half_wavelengths(:);
y = G.resultant(:);
b = bar(ax, x, y, 0.6, 'FaceColor', 'flat', 'EdgeColor', 'none');
% The geometry of configs/arrays.json (transmitters four spacings apart) in blue.
colours = repmat(S.light, numel(x), 1);
colours(abs(x - 4) < 1e-9, :) = repmat(S.blue, sum(abs(x - 4) < 1e-9), 1);
b.CData = colours;
errorbar(ax, x, y, y - G.resultant_lo(:), G.resultant_hi(:) - y, 'LineStyle', 'none', ...
    'Color', S.tick, 'LineWidth', 0.8, 'CapSize', 3);
set(ax, 'YLim', [0, 1], 'XTick', x.');
xlab(ax, S, 'Assumed distance between transmitters (half wavelengths)');
ylab(ax, S, 'Mean resultant length');
ttl(ax, S, 'Which transmitter geometry fits');

ax = new_axes(tl, S);
m = C.motion_phase;
v = M.label_speed_mps;
psi = M.block_phase_rad;
if numel(v) ~= C.moving_pilots_with_known_speed
    error('figures:motion', 'tuning_motion_phase.csv has %d rows, tuning_checks.json %d', ...
        numel(v), C.moving_pilots_with_known_speed);
end
h = gobjects(1, 4);
h(1) = scatter(ax, v, r2d(psi), 3, S.muted, 'filled', 'MarkerFaceAlpha', 0.25, ...
    'DisplayName', 'Detections');
% Circular mean of the phase per 1 m/s bin, for bins with at least 20 detections.
edges = -6:1:6;
[centres, means] = deal([]);
for k = 1:numel(edges) - 1
    inBin = v >= edges(k) & v < edges(k + 1);
    if sum(inBin) >= 20
        centres(end + 1) = 0.5 * (edges(k) + edges(k + 1)); %#ok<AGROW>
        means(end + 1) = r2d(angle(mean(exp(1i * psi(inBin))))); %#ok<AGROW>
    end
end
h(2) = plot(ax, centres, means, 'o', 'Color', S.blue, 'MarkerFaceColor', S.blue, ...
    'MarkerSize', 5, 'DisplayName', 'Circular mean per 1 m/s');
vv = linspace(-6, 6, 50);
h(3) = plot(ax, vv, r2d(m.intercept + m.slope * vv), '-', 'Color', S.blue, 'LineWidth', 1.4, ...
    'DisplayName', sprintf('Fit: %.3f rad per m/s', m.slope));
h(4) = plot(ax, vv, r2d(m.intercept + m.theory_slope * vv), '--', 'Color', S.orange, ...
    'LineWidth', 1.4, 'DisplayName', sprintf('Theory: %.3f rad per m/s', m.theory_slope));
set(ax, 'XLim', [-6, 6], 'YLim', [-180, 180]);
xlab(ax, S, 'Label radial speed (m/s)');
ylab(ax, S, 'TX2 block phase (deg)');
ttl(ax, S, 'Motion phase between transmitters');
leg_in(ax, S, h, 'southwest', 'FontSize', 7);

ax = new_axes(tl, S);
kinds = {'per_channel', 'Per channel', S.blue, 'o', -0.12
    'structured', 'TX kron RX', S.orange, '^', 0.12};
h = gobjects(1, size(kinds, 1));
for i = 1:size(kinds, 1)
    gg = C.gains.(kinds{i, 1});
    ph = gg.phase_deg(:).';
    % The interval ends are stored relative to the phase (the lower one negative).
    h(i) = errorbar(ax, (1:8) + kinds{i, 5}, ph, -gg.phase_deg_lo(:).', gg.phase_deg_hi(:).', ...
        'LineStyle', 'none', 'Marker', kinds{i, 4}, 'Color', kinds{i, 3}, ...
        'MarkerFaceColor', kinds{i, 3}, 'MarkerSize', 5, 'LineWidth', 0.9, 'CapSize', 3, ...
        'DisplayName', kinds{i, 2});
end
[rxIdx, txIdx] = ndgrid(1:4, 1:2);
names = arrayfun(@(t, r) sprintf('T%dR%d', t, r), txIdx(:).', rxIdx(:).', 'UniformOutput', false);
set(ax, 'XTick', 1:8, 'XTickLabel', names, 'XLim', [0.4, 8.6]);
ylab(ax, S, 'Channel phase (deg)');
ttl(ax, S, 'Fitted channel phases, tuning days');
leg_in(ax, S, h, 'best', 'FontSize', 7);
save_one(fig, ctx, name);
note = sprintf('%d moving detections, %d speed bins with 20 or more', numel(v), numel(centres));
end

function note = fig_real_errors(ctx, name)
S = ctx.S;
Q = report_table(ctx, 'real/test_error_quantiles.csv');
tags = {'raw', 'Raw snapshots'; 'calibrated', 'Frozen calibration'};
[fig, tl] = mimo.report.new_figure(S, px(9.4), px(3.4), 1, 2);
axs = gobjects(1, 2);
for q = 1:2
    ax = new_axes(tl, S);
    axs(q) = ax;
    h = gobjects(1, 0);
    for st = S.methods
        r = sortrows(Q(strcmp(Q.estimator, st.key) & strcmp(Q.data, tags{q, 1}), :), 'quantile');
        h(end + 1) = plot(ax, r.abs_error_deg, r.quantile, 'Color', st.color, ...
            'LineStyle', st.ls, 'LineWidth', 1.4, 'DisplayName', st.label); %#ok<AGROW>
    end
    set(ax, 'XScale', 'log', 'XLim', [0.05, 30], 'XTick', [0.1, 1, 10], ...
        'XTickLabel', {'0.1', '1', '10'}, 'YLim', [0, 1]);
    xlab(ax, S, 'Absolute angle error against the label (deg)');
    ttl(ax, S, tags{q, 2});
end
ylab(axs(1), S, 'Fraction of detections');
leg_in(axs(2), S, h, 'southeast');
save_one(fig, ctx, name);
note = sprintf('%d quantiles per estimator and data', height(Q) / 10);
end

function note = fig_real_two_objects(ctx, name)
S = ctx.S;
W = report_table(ctx, 'real/two_objects.csv');
[fig, tl] = mimo.report.new_figure(S, px(5.6), px(3.4), 1, 1);
ax = new_axes(tl, S);
h = gobjects(1, 0);
for st = S.methods
    cal = sortrows(W(strcmp(W.estimator, st.key) & strcmp(W.data, 'calibrated'), :), ...
        'separation_deg');
    raw = sortrows(W(strcmp(W.estimator, st.key) & strcmp(W.data, 'raw'), :), 'separation_deg');
    % Every calibrated line is solid (the angle FFT is dashed in the other figures), so
    % that only the raw lines are dotted.
    solid = st;
    solid.ls = '-';
    h(end + 1) = mline(ax, cal.separation_deg, cal.p_resolved, solid); %#ok<AGROW>
    plot(ax, raw.separation_deg, raw.p_resolved, ':', 'Color', st.color, 'LineWidth', 1.0, ...
        'HandleVisibility', 'off');
end
ylim(ax, [-0.02, 1.02]);
xlab(ax, S, 'Label separation (deg)');
ylab(ax, S, 'Probability of resolution');
ttl(ax, S, 'Two measured objects added (dotted: raw)');
leg_in(ax, S, h, 'southeast');
note = save_one(fig, ctx, name);
end

function note = fig_receiver_mismatch(ctx, name)
S = ctx.S;
R = report_table(ctx, 'real/receiver_mismatch.csv');
[fig, tl] = mimo.report.new_figure(S, px(10.0), px(3.5), 1, 2);
ax = new_axes(tl, S);
groups = {'tuning', 'Tuning days', S.blue, 'o', -0.1
    'test, refitted', 'Test days (refitted)', S.orange, '^', 0.1};
% The quick run has only the tuning-day row.
groups = groups(ismember(groups(:, 1), R.data), :);
h = row_dots(ax, R, groups, arrayfun(@(k) sprintf('d_rx%d', k), 1:4, 'UniformOutput', false));
yline(ax, 0, 'Color', S.muted, 'LineWidth', 0.6, 'HandleVisibility', 'off');
set(ax, 'XTick', 1:4, 'XTickLabel', {'RX1', 'RX2', 'RX3', 'RX4'}, 'XLim', [0.5, 4.5], ...
    'YLim', [-0.5, 0.4]);
ylab(ax, S, 'TX2 minus TX1 channel phase (rad)');
ttl(ax, S, 'Same transmitter offset on every receiver');
leg_in(ax, S, h, 'southeast');

ax = new_axes(tl, S);
cols = {'jump', 'Measured'; 'jump_rx_removed', 'RX phases removed'
    'jump_tx_removed', 'TX2 offset removed'};
groups = {'tuning', 'Tuning days', S.blue, 'o', -0.12
    'test, receivers from tuning days', 'Test days, RX phases from tuning days', S.orange, ...
    '^', 0.12};
groups = groups(ismember(groups(:, 1), R.data), :);
h = row_dots(ax, R, groups, cols(:, 1).');
yline(ax, 0, 'Color', S.muted, 'LineWidth', 0.6, 'HandleVisibility', 'off');
set(ax, 'XTick', 1:size(cols, 1), 'XTickLabel', cols(:, 2), ...
    'XLim', [0.5, size(cols, 1) + 0.5], 'YLim', [-0.8, 0.2]);
ylab(ax, S, 'Mean jump, antenna 4 to 5 (rad)');
ttl(ax, S, 'Jump the FMCW chain read as a TX2 offset');
leg_in(ax, S, h, 'southeast');
note = save_one(fig, ctx, name);
end

function h = row_dots(ax, R, groups, prefixes)
% One series of dots with intervals per group (data name, label, colour, marker, x offset):
% from the row of receiver_mismatch.csv with that data name, the values <prefix>_rad and
% their intervals <prefix>_lo to <prefix>_hi, at x = 1, 2, ... plus the offset.
h = gobjects(1, size(groups, 1));
for i = 1:size(groups, 1)
    r = R(strcmp(R.data, groups{i, 1}), :);
    if height(r) ~= 1
        error('figures:row', 'expected one row "%s" in receiver_mismatch.csv, found %d', ...
            groups{i, 1}, height(r));
    end
    y = cellfun(@(p) r.([p, '_rad']), prefixes);
    lo = cellfun(@(p) r.([p, '_lo']), prefixes);
    hi = cellfun(@(p) r.([p, '_hi']), prefixes);
    h(i) = errorbar(ax, (1:numel(prefixes)) + groups{i, 5}, y, y - lo, hi - y, ...
        'LineStyle', 'none', 'Marker', groups{i, 4}, 'Color', groups{i, 3}, ...
        'MarkerFaceColor', groups{i, 3}, 'MarkerSize', 5, 'CapSize', 3, 'LineWidth', 0.9, ...
        'DisplayName', groups{i, 2});
end
end

% Hero figure and social preview, from the simulation tables

function note = fig_hero(ctx, name)
% Three problems of the radar, each method against its baseline: two targets close
% together in one snapshot, a moving target when the transmitters take turns, and a
% tilted bumper in front of the array.
S = ctx.S;
[fig, tl] = mimo.report.new_figure(S, px(9.6), px(3.3), 1, 3);
hero_resolution(new_axes(tl, S), ctx, 'northwest');
hero_motion(new_axes(tl, S), ctx);
hero_bumper(new_axes(tl, S), ctx);
save_one(fig, ctx, name);
note = 'resolution at 10 dB, motion phase with 2 TX, bumper tilted 5 deg';
if ctx.full
    copy_asset(ctx, name);
    note = [note, ', copied to assets/hero.png'];
end
end

function note = fig_social(ctx, name)
% The 1280 x 640 image shown when the repository is shared: the title, three results read
% from the simulation tables, and the resolution panel of the hero figure.
S = ctx.S;
deg = char(176);
sep = 8;
snr = 10;
spacing = 2;  % 61 calibration angles, the setting of the SNR and estimator sweeps
R = report_table(ctx, 'sim/resolution.csv');
R = R(strcmp(R.('case'), 'single') & R.snr_db == snr & R.separation_deg == sep, :);
pSbl = one_value(R, 'method', 'sbl', 'p_resolved');
pFft = one_value(R, 'method', 'fft', 'p_resolved');
D = report_table(ctx, 'tdm/tdm_vs_speed.csv');
D = D(strcmp(D.layout, 'uw_2x4') & strcmp(D.('case'), 'hypotheses'), :);
if isempty(D)
    error('figures:social', 'no uw_2x4 hypotheses rows in tdm_vs_speed.csv');
end
B = report_table(ctx, 'bumper/calibration.csv');
B = B(strcmp(B.sweep, 'angles') & strcmp(B.('case'), 'tilt_5') & B.spacing_deg == spacing, :);
bNone = one_value(B, 'method', 'none', 'rms_deg');
% The calibration with the lowest RMS error at this spacing.
keys = {'boresight', 'global', 'table', 'fourier', 'global+gp'};
phrases = {'a gain-phase fit at 0 deg', 'one full matrix', 'a lookup table', ...
    'a Fourier series', 'a matrix plus GP residual'};
C = B(ismember(B.method, keys), :);
[bBest, iBest] = min(C.rms_deg);
phrase = phrases{strcmp(keys, C.method{iBest})};
results = {
    sprintf('Two targets %g%s apart in one snapshot (%g dB):', sep, deg, snr)
    sprintf('SBL separates %.0f %%, the angle FFT %.0f %%', 100 * pSbl, 100 * pFft)
    ''
    sprintf('Moving targets up to %g m/s, 2 transmitters:', max(D.speed_mps))
    sprintf('angle error at most %.2f%s (90th percentile)', max(D.p90_abs_deg), deg)
    ''
    sprintf('Bumper tilted 5%s, calibrated every %g%s:', deg, spacing, deg)
    sprintf('RMS error %.2f%s without, %.2f%s with %s', bNone, deg, bBest, deg, phrase)};
% Undocked first: a docked figure ignores its Position, which would change the size.
fig = figure('WindowStyle', 'normal', 'Units', 'pixels', 'Position', [20, 20, 1280, 640], ...
    'Color', S.surface, 'InvertHardcopy', 'off', 'Tag', 'mimo-figure');
axT = axes(fig, 'Position', [0, 0, 1, 1], 'Visible', 'off', 'XLim', [0, 1], 'YLim', [0, 1]);
text(axT, 0.05, 0.88, 'MIMO radar direction finding and calibration', 'FontSize', 30, ...
    'FontWeight', 'bold', 'VerticalAlignment', 'top', 'Color', S.text, 'Interpreter', 'none');
text(axT, 0.05, 0.76, 'A 77 GHz car radar with 8 virtual antennas, in simulation', ...
    'FontSize', 16, 'VerticalAlignment', 'top', 'Color', S.tick, 'Interpreter', 'none');
text(axT, 0.05, 0.62, results, 'FontSize', 14, 'VerticalAlignment', 'top', 'Color', S.text, ...
    'Interpreter', 'none');
text(axT, 0.05, 0.08, 'Adan Khalid', 'FontSize', 14, 'Color', S.tick, 'Interpreter', 'none');
ax = axes(fig, 'Position', [0.62, 0.15, 0.34, 0.47]);
mimo.report.style_axes(ax, S);
lg = hero_resolution(ax, ctx, 'northwest');
set(ax, 'FontSize', 11, 'LabelFontSizeMultiplier', 1, 'TitleFontSizeMultiplier', 12 / 11);
lg.FontSize = 10;
mimo.report.save_exact(fig, fullfile(ctx.figDir, name), 1280, 640);
close(fig);
note = '1280 x 640 pixels';
if ctx.full
    copy_asset(ctx, name);
    note = [note, ', copied to assets/social-preview.png'];
end
end

function lg = hero_resolution(ax, ctx, where)
% Probability of resolving two sources in one snapshot at 10 dB: the angle FFT against
% ESPRIT and SBL, with 95 % intervals.
S = ctx.S;
snr = 10;
T = report_table(ctx, 'sim/resolution.csv');
T = T(strcmp(T.('case'), 'single') & T.snr_db == snr, :);
if isempty(T)
    error('figures:hero', 'no one-snapshot rows at %g dB in resolution.csv', snr);
end
styles = S.methods(ismember({S.methods.key}, {'fft', 'esprit', 'sbl'}));
% Short names, so that the legend fits in the corner the curves leave free.
short = struct('fft', 'Angle FFT', 'esprit', 'ESPRIT', 'sbl', 'SBL');
for k = 1:numel(styles)
    styles(k).label = short.(styles(k).key);
end
h = method_lines(ax, T, styles, 'method', 'separation_deg', 'p_resolved', {'p_lo', 'p_hi'});
set(ax, 'YLim', [-0.02, 1.02]);
xlab(ax, S, 'Separation of the two targets (deg)');
ylab(ax, S, 'Probability of resolution');
ttl(ax, S, sprintf('Two targets, one snapshot, %g dB', snr));
lg = leg_in(ax, S, h, where);
end

function hero_motion(ax, ctx)
% 90th percentile angle error of a moving target with 2 transmitters taking turns, against
% radial speed: no correction, the measured (wrapped) Doppler, and the measured Doppler
% with the wrap hypothesis test.
S = ctx.S;
T = report_table(ctx, 'tdm/tdm_vs_speed.csv');
T = T(strcmp(T.layout, 'uw_2x4'), :);
if isempty(T)
    error('figures:hero', 'no uw_2x4 rows in tdm_vs_speed.csv');
end
styles = S.tdm;
[styles.label] = deal('No correction', 'Measured Doppler', 'Doppler + wrap test');
h = method_lines(ax, T, styles, 'case', 'speed_mps', 'p90_abs_deg', {'p90_lo', 'p90_hi'});
vmax = T.vmax_mps(1);
span_lines(ax, S, vmax, max(T.speed_mps));
set(ax, 'YScale', 'log');
nice_log(ax, 'Y');
% Down to 0.1 deg as in the motion phase figure, so the v_max label sits under the curves.
ax.YLim = [min(0.1, ax.YLim(1)), ax.YLim(2)];
nice_log(ax, 'Y');
yl = ax.YLim;
text(ax, vmax, yl(1) * (yl(2) / yl(1))^0.04, ' v_max', 'Color', S.tick, 'FontSize', 7.5, ...
    'Interpreter', 'none', 'VerticalAlignment', 'bottom');
xlab(ax, S, 'Radial speed (m/s)');
ylab(ax, S, '90th percentile angle error (deg)');
ttl(ax, S, 'Moving target, 2 TX taking turns');
leg_in(ax, S, h, 'east');
end

function hero_bumper(ax, ctx)
% RMS angle error on held-out angles behind a flat bumper tilted 5 deg, against the
% spacing of the calibration angles: no calibration, one full matrix, the lookup table.
S = ctx.S;
T = report_table(ctx, 'bumper/calibration.csv');
T = T(strcmp(T.sweep, 'angles') & strcmp(T.('case'), 'tilt_5'), :);
if isempty(T)
    error('figures:hero', 'no tilt_5 rows in calibration.csv');
end
styles = S.calBumper(ismember({S.calBumper.key}, {'none', 'global', 'table'}));
h = method_lines(ax, T, styles, 'method', 'spacing_deg', 'rms_deg', {'rms_lo', 'rms_hi'});
ticks = [1, 1.5, 2, 3, 5, 7.5, 15];
set(ax, 'XScale', 'log', 'YScale', 'log', 'XTick', ticks, 'XTickLabel', num_labels(ticks), ...
    'XDir', 'reverse');
nice_log(ax, 'Y');
xlab(ax, S, 'Calibration angle spacing (deg)');
ylab(ax, S, 'RMS angle error (deg)');
ttl(ax, S, 'Behind a bumper tilted 5 deg');
leg_in(ax, S, h, 'southwest');
end

function v = one_value(T, keyCol, key, valueCol)
% valueCol of the one row of T whose keyCol is key.
r = T(strcmp(T.(keyCol), key), :);
if height(r) ~= 1
    error('figures:value', 'expected one row with %s = %s, found %d', keyCol, key, height(r));
end
v = r.(valueCol);
end

% Recordings: example pair and demo GIF frames

function note = fig_real_example(ctx, name)
% One measured pair added (spectrum and the directions each method reported) next to the
% share of all pairs each method separates at that separation.
S = ctx.S;
[P, Z, W] = demo_tables(ctx);
pair = P(strcmp(P.role, 'hero'), :);
if height(pair) ~= 1
    error('figures:hero', 'expected one hero pair in demo_pairs.csv, found %d', height(pair));
end
sep = pair.separation_deg;
[fig, tl] = mimo.report.new_figure(S, px(10.4), px(3.9), 3, 7);
axS = new_axes(tl, S, 1, [1, 4]);
axP = new_axes(tl, S, 8, [2, 4]);
hs = draw_example(axS, axP, S, pair, Z);
leg_in(axP, S, hs, 'east', 'FontSize', 7);
ttl(axS, S, sprintf('One example: two measured detections %g%s apart, added', sep, char(176)));
axB = new_axes(tl, S, 5, [3, 3]);
draw_bars(axB, S, W, sep, 8.5);
ttl(axB, S, sprintf('How often each method separates such pairs %g%s apart', sep, char(176)));
save_one(fig, ctx, name);
note = sprintf('example pair %g deg apart', sep);
end

function note = fig_demo_frames(ctx, ~)
% One frame per sweep pair, widest separation first, each exactly 900 x 390 pixels.
S = ctx.S;
[widthPx, heightPx] = deal(900, 390);
[P, Z, W] = demo_tables(ctx);
sweep = sortrows(P(strcmp(P.role, 'sweep'), :), 'separation_deg', 'descend');
if height(sweep) == 0
    error('figures:demo', 'no sweep pairs in demo_pairs.csv');
end
shown = {'fft', 'esprit', 'sbl'};
% Pairs drawn per separation; a quick run may draw fewer at some separations.
nPairs = unique(W.pairs);
pairText = sprintf('%d per separation', max(nPairs));
if numel(nPairs) > 1
    pairText = sprintf('%d to %d per separation', min(nPairs), max(nPairs));
end
dayText = 'tuning-day';
if ctx.full
    dayText = 'test-day';
end
frames = cell(1, height(sweep));
for i = 1:height(sweep)
    pair = sweep(i, :);
    sep = pair.separation_deg;
    [fig, tl] = mimo.report.new_figure(S, widthPx, heightPx, 3, 7);
    axS = new_axes(tl, S, 1, [1, 4]);
    axP = new_axes(tl, S, 8, [2, 4]);
    hs = draw_example(axS, axP, S, pair, Z);
    leg_tile(axP, S, hs, 'south', 2);
    ttl(axS, S, sprintf('Two measured detections %.0f%s apart, added (one example)', sep, ...
        char(176)));
    ax = new_axes(tl, S, 5, [3, 3]);
    h = gobjects(1, numel(shown));
    for k = 1:numel(shown)
        st = mimo.report.pick(S.methods, shown{k});
        r = sortrows(W(strcmp(W.estimator, shown{k}) & strcmp(W.data, 'calibrated'), :), ...
            'separation_deg');
        band(ax, r.separation_deg, r.p_lo, r.p_hi, st.color);
        h(k) = plot(ax, r.separation_deg, r.p_resolved, '-o', 'Color', st.color, ...
            'MarkerFaceColor', st.color, 'MarkerSize', 3.5, 'LineWidth', 1.6, ...
            'DisplayName', st.short);
    end
    xline(ax, sep, '-', 'Color', S.text, 'LineWidth', 0.9, 'HandleVisibility', 'off');
    set(ax, 'XLim', [1, 21], 'YLim', [-0.02, 1.02]);
    xlab(ax, S, 'Separation (deg)');
    ylab(ax, S, 'Share of pairs separated');
    ttl(ax, S, sprintf('All %s pairs (%s)', dayText, pairText));
    leg_in(ax, S, h, 'southeast');
    frames{i} = fullfile(ctx.figDir, sprintf('demo_frame_%02d.png', i));
    mimo.report.save_exact(fig, frames{i}, widthPx, heightPx);
    close(fig);
end
note = sprintf('%d frames of %d x %d pixels', numel(frames), widthPx, heightPx);
if ctx.full
    % 1.6 s a frame and 3 s on the last, so that the loop rests on the closest pair.
    gifLimitBytes = 8e6;
    gif = fullfile(ctx.assets, 'demo.gif');
    if ~isfolder(ctx.assets)
        mkdir(ctx.assets);
    end
    mimo.report.write_gif(frames, gif, [repmat(1.6, 1, numel(frames) - 1), 3.0]);
    info = dir(gif);
    if isempty(info) || info.bytes == 0
        error('figures:gif', 'writing assets/demo.gif gave no file');
    elseif info.bytes >= gifLimitBytes
        error('figures:gif', 'assets/demo.gif is %.1f MB, the limit is %.0f MB', ...
            info.bytes / 1e6, gifLimitBytes / 1e6);
    end
    note = sprintf('%s, joined into assets/demo.gif (%.1f MB)', note, info.bytes / 1e6);
end
end

function [P, Z, W] = demo_tables(ctx)
P = report_table(ctx, 'real/demo_pairs.csv');
Z = report_table(ctx, 'real/demo_snapshots.csv');
W = report_table(ctx, 'real/two_objects.csv');
end

function hs = draw_example(axS, axP, S, pair, Z)
% The angle FFT spectrum of the added snapshot, the directions each method reported (from
% demo_pairs.csv) and the camera labels, over 60 deg around the pair.
pid = pair.pair_id;
labels = sort([pair.label_1_deg, pair.label_2_deg]);
[lo, hi] = deal(mean(labels) - 30, mean(labels) + 30);
r = sortrows(Z(Z.pair_id == pid, :), 'antenna');
if isempty(r)
    error('figures:demo', 'no snapshot for pair %d in demo_snapshots.csv', pid);
end
g = (-360:360).' / 4;
p = fft_power(r.x_half_wavelengths, r.re + 1i * r.im, g);
p = p / max(p);
fftStyle = mimo.report.pick(S.methods, 'fft');
fill(axP, [g; flipud(g)], [p; zeros(size(p))], fftStyle.color, 'FaceAlpha', 0.10, ...
    'EdgeColor', 'none', 'HandleVisibility', 'off');
hP = plot(axP, g, p, 'Color', fftStyle.color, 'LineWidth', 1.8, ...
    'DisplayName', 'Angle FFT power');
for x = labels
    xline(axS, x, '--', 'Color', S.text, 'LineWidth', 0.9, 'HandleVisibility', 'off');
    xline(axP, x, '--', 'Color', S.text, 'LineWidth', 0.9, 'HandleVisibility', 'off');
end
hL = plot(axP, NaN, NaN, '--', 'Color', S.text, 'LineWidth', 0.9, ...
    'DisplayName', 'Camera labels');
shown = {'fft', 'esprit', 'sbl'};
marks = {'s', '^', 'v'};
names = cell(1, numel(shown));
for k = 1:numel(shown)
    st = mimo.report.pick(S.methods, shown{k});
    est = [pair.([shown{k}, '_1_deg']), pair.([shown{k}, '_2_deg'])];
    est = est(~isnan(est) & est >= lo & est <= hi);
    if ~isempty(est)
        plot(axS, est, (k - 1) * ones(size(est)), 'LineStyle', 'none', 'Marker', marks{k}, ...
            'MarkerSize', 7.5, 'MarkerFaceColor', st.color, 'MarkerEdgeColor', S.surface, ...
            'LineWidth', 0.8, 'HandleVisibility', 'off');
    end
    word = 'not separated';
    if pair.([shown{k}, '_resolved']) == 1
        word = 'two objects';
    end
    names{k} = sprintf('%s: %s', st.short, word);
end
set(axS, 'YTick', 0:numel(shown) - 1, 'YTickLabel', names, ...
    'YLim', [-0.6, numel(shown) - 0.4], 'YGrid', 'off', 'FontSize', 7.5);
axS.XAxis.Visible = 'off';
set(axS, 'XLim', [lo, hi]);
set(axP, 'XLim', [lo, hi], 'YLim', [0, 1.08], 'YTick', [0, 0.5, 1]);
linkaxes([axS, axP], 'x');
xlab(axP, S, 'Direction (deg)');
ylab(axP, S, {'Angle FFT power', '(normalised)'});
hs = [hP, hL];
end

function draw_bars(ax, S, W, sep, fontSize)
% Share of test-day pairs each method separated at one separation, with Wilson intervals.
order = {'fft', 'music', 'iaa', 'esprit', 'sbl'};
[vals, lo, hi] = deal(zeros(1, numel(order)));
colours = zeros(numel(order), 3);
names = cell(1, numel(order));
for k = 1:numel(order)
    sel = W.separation_deg == sep & strcmp(W.data, 'calibrated') & strcmp(W.estimator, order{k});
    r = W(sel, :);
    if height(r) ~= 1
        error('figures:bars', 'no single row for %s at %g deg in two_objects.csv', order{k}, ...
            sep);
    end
    vals(k) = r.p_resolved;
    lo(k) = r.p_resolved - r.p_lo;
    hi(k) = r.p_hi - r.p_resolved;
    n = r.pairs;
    st = mimo.report.pick(S.methods, order{k});
    colours(k, :) = st.color;
    names{k} = st.short;
end
y = 1:numel(order);
b = barh(ax, y, vals, 0.55, 'FaceColor', 'flat', 'EdgeColor', 'none');
b.CData = colours;
errorbar(ax, vals, y, lo, hi, 'horizontal', 'LineStyle', 'none', 'Color', S.tick, ...
    'LineWidth', 0.9, 'CapSize', 3);
pct = arrayfun(@(v) sprintf('%.0f %%', 100 * v), vals, 'UniformOutput', false);
text(ax, vals + hi + 0.02, y, pct, 'VerticalAlignment', 'middle', 'FontSize', fontSize, ...
    'Color', S.text, 'Interpreter', 'none');
set(ax, 'YTick', y, 'YTickLabel', names, 'YGrid', 'off', 'YLim', [0.4, numel(order) + 0.6], ...
    'XLim', [0, 1], 'XTick', 0:0.25:1, 'XTickLabel', {'0', '25 %', '50 %', '75 %', '100 %'});
xlab(ax, S, sprintf('Pairs separated, out of %d pairs (test days)', n));
end

function p = fft_power(x, snapshot, gridDeg)
% Angle FFT (Bartlett) power of one snapshot on a grid of azimuths in degrees, for antennas
% at x half wavelengths on one line: |a(theta)' * snapshot|^2.
A = mimo.array.steering(x(:), d2r(gridDeg));
p = abs(A' * snapshot(:)).^2;
end

% Drawing helpers

function n = px(inches)
% Figure sizes are given in inches at 96 screen pixels per inch; saved at 150 dpi, a
% 10 inch wide figure is 1500 pixels wide.
n = round(96 * inches);
end

function ax = new_axes(tl, S, varargin)
% The next tile of the layout (or the given tile and span), in the figure style.
ax = nexttile(tl, varargin{:});
mimo.report.style_axes(ax, S);
end

function ttl(ax, S, txt)
title(ax, txt, 'Interpreter', 'none', 'Color', S.text, 'FontWeight', 'bold');
end

function xlab(ax, S, txt)
xlabel(ax, txt, 'Interpreter', 'none', 'Color', S.text);
end

function ylab(ax, S, txt)
ylabel(ax, txt, 'Interpreter', 'none', 'Color', S.text);
end

function h = mline(ax, x, y, st)
% One method's line in its style: colour, line style and filled marker.
h = plot(ax, x, y, 'Color', st.color, 'LineStyle', st.ls, 'Marker', st.marker, ...
    'MarkerSize', 5, 'MarkerFaceColor', st.color, 'LineWidth', 1.4, 'DisplayName', st.label);
end

function h = method_lines(ax, T, styles, keyCol, xCol, yCol, bandCols)
% One line per style entry, from the rows of T whose keyCol is the entry's key, sorted by
% xCol; with bandCols {lo, hi}, each line's 95 % interval as a band behind it.
h = gobjects(1, numel(styles));
for k = 1:numel(styles)
    st = styles(k);
    r = sortrows(T(strcmp(T.(keyCol), st.key), :), xCol);
    if nargin > 6
        band(ax, r.(xCol), r.(bandCols{1}), r.(bandCols{2}), st.color);
    end
    h(k) = mline(ax, r.(xCol), r.(yCol), st);
end
end

function h = crb_line(ax, S, T, xCol)
% The Cramer-Rao bound, which every method's rows carry; taken from the first method's.
r = sortrows(T(strcmp(T.method, S.methods(1).key), :), xCol);
h = plot(ax, r.(xCol), r.crb_deg, ':', 'Color', S.text, 'LineWidth', 1.2, ...
    'DisplayName', 'Cramer-Rao bound');
end

function band(ax, x, lo, hi, colour)
% A 95 % interval as a light band behind its line.
[x, lo, hi] = deal(x(:), lo(:), hi(:));
ok = ~(isnan(x) | isnan(lo) | isnan(hi));
if sum(ok) >= 2
    fill(ax, [x(ok); flipud(x(ok))], [lo(ok); flipud(hi(ok))], colour, 'FaceAlpha', 0.12, ...
        'EdgeColor', 'none', 'HandleVisibility', 'off');
end
end

function span_lines(ax, S, vmax, topSpeed)
% Dotted lines at odd multiples of the largest unambiguous speed, where the phase between
% transmitters wraps.
k = 1;
while vmax > 0 && k * vmax < topSpeed + 1
    xline(ax, k * vmax, ':', 'Color', S.light, 'LineWidth', 0.8, 'HandleVisibility', 'off');
    k = k + 2;
end
end

function log_panels(axs, S, label)
% Panels side by side on one log y axis: linked limits, 1-2-5 ticks, the label on the first.
linkaxes(axs, 'y');
nice_log(axs, 'Y');
ylab(axs(1), S, label);
end

function lg = leg_in(ax, S, h, location, varargin)
% A legend inside the axes, without a box.
lg = legend(ax, h, 'Location', location, 'Box', 'off', 'TextColor', S.tick, ...
    'FontSize', 7.5, 'Interpreter', 'none', 'AutoUpdate', 'off', varargin{:});
end

function lg = leg_tile(ax, S, h, tile, nCols)
% A legend in a tile of the layout (south, north, ...), outside the plots.
lg = legend(ax, h, 'Box', 'off', 'TextColor', S.tick, 'FontSize', 7.5, 'Interpreter', 'none', ...
    'AutoUpdate', 'off', 'NumColumns', nCols);
lg.Layout.Tile = tile;
end

function lg = legend_of(ax, S, entries, tile, nCols)
% A legend for lines drawn in several axes: one invisible line per entry, drawn in ax.
h = gobjects(1, numel(entries));
for i = 1:numel(entries)
    e = entries(i);
    h(i) = plot(ax, NaN, NaN, 'Color', e.color, 'LineStyle', e.ls, 'Marker', e.marker, ...
        'MarkerFaceColor', e.face, 'MarkerSize', 5, 'LineWidth', 1.2, 'DisplayName', e.label);
end
lg = leg_tile(ax, S, h, tile, nCols);
end

function e = style_entries(styles, keys)
% Legend entries (colour, line style, filled marker, label) for the given keys, in order.
[found, idx] = ismember(keys, {styles.key});
if ~all(found)
    error('figures:style', 'no style for %s', strjoin(keys(~found), ', '));
end
st = styles(idx);
e = struct('color', {st.color}, 'ls', {st.ls}, 'marker', {st.marker}, 'face', {st.color}, ...
    'label', {st.label});
end

function nice_log(axs, axisName)
% Ticks at 1, 2 and 5 times powers of ten on a log axis, labelled as plain numbers; only
% the powers of ten when that would give more than seven ticks. The limits are first widened
% so that no marker sits on the frame (pad_log).
pad_log(axs, axisName);
for ax = axs(:).'
    lim = ax.([axisName, 'Lim']);
    k = floor(log10(lim(1))):ceil(log10(lim(2)));
    cand = reshape([1; 2; 5] * 10.^k, 1, []);
    t = cand(cand >= lim(1) * (1 - 1e-9) & cand <= lim(2) * (1 + 1e-9));
    if numel(t) > 7
        t = t(abs(log10(t) - round(log10(t))) < 1e-9);
    end
    if numel(t) >= 2
        ax.([axisName, 'Tick']) = t;
        ax.([axisName, 'TickLabel']) = num_labels(t);
    end
end
end

function pad_log(axs, axisName)
% Widen log limits to the plotted data (lines, bands, error bars, hidden ones included) plus
% 5 % of its span in decades at each end, so markers at the extremes are not cut by the
% frame. Limits that are already wider stay.
v = [];
for ax = axs(:).'
    for h = allchild(ax).'
        if ~isprop(h, [axisName, 'Data'])
            continue
        end
        base = double(h.([axisName, 'Data']));
        d = base(:).';
        if isprop(h, [axisName, 'NegativeDelta'])
            neg = double(h.([axisName, 'NegativeDelta']));
            pos = double(h.([axisName, 'PositiveDelta']));
            if numel(neg) == numel(base)
                d = [d, base(:).' - neg(:).']; %#ok<AGROW>
            end
            if numel(pos) == numel(base)
                d = [d, base(:).' + pos(:).']; %#ok<AGROW>
            end
        end
        v = [v, d]; %#ok<AGROW>
    end
end
v = v(isfinite(v) & v > 0);
if isempty(v)
    return
end
lo = log10(min(v));
hi = log10(max(v));
pad = max(0.05 * (hi - lo), 0.02);
for ax = axs(:).'
    lim = ax.([axisName, 'Lim']);
    ax.([axisName, 'Lim']) = [min(lim(1), 10^(lo - pad)), max(lim(2), 10^(hi + pad))];
end
end

function c = num_labels(v)
c = arrayfun(@(x) sprintf('%g', x), v, 'UniformOutput', false);
end

function w = plural(n, word)
w = word;
if n ~= 1
    w = [word, 's'];
end
end

function t = layout_title(name)
switch name
    case 'uw_2x4'
        t = 'Recordings layout, 2 TX';
    case 'awr1843_3x4'
        t = 'AWR1843 layout, 3 TX';
    otherwise
        t = name;
end
end

function c = hex(s)
c = sscanf(s(2:end), '%2x').' / 255;
end

function r = d2r(d)
r = d * (pi / 180);
end

function d = r2d(r)
d = r * (180 / pi);
end

% Files and folders

function T = report_table(ctx, rel)
% A report table under outRoot (rel with forward slashes).
T = mimo.report.read_table(fullfile(ctx.outRoot, rel));
end

function note = save_one(fig, ctx, name)
% Save as a PNG at the style's resolution in the figures folder and close the figure. The
% note is empty: a figure that has something to report sets its own.
mimo.report.save_figure(fig, fullfile(ctx.figDir, name), ctx.S.dpi);
close(fig);
note = '';
end

function copy_asset(ctx, name)
% The README pictures in assets/ are copies of the checked images in the figures folder.
if ~isfolder(ctx.assets)
    mkdir(ctx.assets);
end
copyfile(fullfile(ctx.figDir, name), fullfile(ctx.assets, name), 'f');
end

function delete_outputs(folder, name)
% The files a figure writes (name may hold a wildcard, as for the demo frames).
files = dir(fullfile(folder, name));
for i = 1:numel(files)
    delete(fullfile(files(i).folder, files(i).name));
end
end

function close_figures()
left = findall(groot, 'Type', 'figure', 'Tag', 'mimo-figure');
if ~isempty(left)
    close(left);
end
end

function rel = repo_relative(p, root)
% p relative to the repository with forward slashes (unchanged when p lies outside it).
rel = strrep(p, '\', '/');
base = [strrep(root, '\', '/'), '/'];
if startsWith(rel, base)
    rel = rel(numel(base) + 1:end);
end
end

function txt = error_note(err, root)
% The message and where it stopped: the function and line, and the first line of this
% file on the way when the error came from deeper down. Folders are taken out of it.
txt = regexprep(err.message, '\s+', ' ');
txt = strrep(txt, [root, filesep], '');
txt = strrep(txt, [strrep(root, '\', '/'), '/'], '');
txt = strrep(txt, root, '<repo>');
txt = regexprep(txt, '[A-Za-z]:[\\/]([^\\/\s''"]+[\\/])*', '');
txt = regexprep(txt, '(?<![\w.])/([^/\s''"]+/)+', '');
st = err.stack;
if isempty(st)
    return
end
txt = sprintf('%s (in %s, line %d', txt, st(1).name, st(1).line);
[~, own] = fileparts(mfilename('fullpath'));
mine = find(strcmp({st.name}, own) | startsWith({st.name}, [own, '>']), 1);
if ~isempty(mine) && mine > 1
    txt = sprintf('%s; from %s, line %d', txt, st(mine).name, st(mine).line);
end
txt = [txt, ')'];
end
