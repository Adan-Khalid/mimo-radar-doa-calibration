function [rows, X, info] = extract_sequence(seqDir, radar, settings, realCfg, opts)
%EXTRACT_SEQUENCE  One snapshot per label-matched object in one recording.
%   [rows, X, info] = mimo.frontend.extract_sequence(seqDir, radar, settings, realCfg)
%     seqDir    recording folder (radar_raw_frame/, text_labels/), read in place
%     radar     mimo.frontend.radar_config()
%     settings  mimo.frontend.load_settings()
%     realCfg   configs/real.json, read with mimo.util.config('real')
%   runs the front end (mimo.frontend.process_frame) on the first frame file of the
%   recording and then on every step-th file (the step of the recording's split in
%   realCfg.frame_step), and matches each frame's points to its labels
%   (mimo.frontend.match_frame, gates realCfg.gates, labelled radial speeds from
%   mimo.frontend.label_speeds over all label files of the recording). A labelled object
%   gives a row when
%     - it is detected (a point in its gate),
%     - its labelled range is from settings.minRangeM to radar.maxRangeM -
%       realCfg.label_limits.max_range_margin_m, and |labelled azimuth| is at most
%       realCfg.label_limits.max_abs_azimuth_deg,
%     - exactly one point of the frame has the chosen point's SNR, speed and azimuth
%       within realCfg.match_tolerance (the chosen point is found again by its values).
%   Its snapshot is the virtual-array value of that point's range-Doppler cell.
%   Outputs:
%     rows  table, one row per snapshot: frame, uid, cls, label_range_m,
%           label_azimuth_deg, label_radial_speed_mps, label_ground_speed_mps (NaN when
%           unknown), moving (ground speed >= realCfg.moving_threshold_mps), speed_known,
%           speed_matched, n_points (points in the gate), range_m, speed_mps,
%           doppler_cycles (speed 2 chirpRepetition / wavelength), snr_db, noise_power
%           (CFAR noise level at the cell), fmcw_azimuth_deg (the point's azimuth)
%     X     radar.nVirtual x height(rows) complex: column i is the snapshot of row i,
%           virtual antennas transmitter-major
%     info  struct: recording, split, frameStep, framesPlanned, framesProcessed, complete,
%           settingsHash, settings (mimo.frontend.extraction_settings and its
%           mimo.real.settings_hash)
%   Options (name-value):
%     'step'          frame step; [] (default) for realCfg.frame_step of the split
%     'maxFrames'     process at most this many of the stepped frames (default Inf)
%     'settingsHash'  the hash of mimo.frontend.extraction_settings when the caller has it
%                     ('' (default): computed here)
%     'cacheFile'     MAT file (rows, X, info) to save progress in and resume from; a file
%                     made with other settings, step or frame count is started again (''
%                     for none, the default)
%     'saveEvery'     frames between two saves of the cache file (default 100)
%     'verbose'       print progress (default false)
%     'parallel'      spread the labelled frames over thread workers when
%                     mimo.util.workers() is above 1 and no cacheFile is given (default
%                     true): one mimo.util.run_points job per contiguous chunk of frames,
%                     each job only reading and computing; the labelled speeds are
%                     computed once, here. The chunks are joined in order, so the rows are
%                     the same as from the frame-by-frame loop.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    seqDir {mustBeTextScalar}
    radar struct
    settings struct
    realCfg struct
    opts.step double = []
    opts.maxFrames (1, 1) double = Inf
    opts.settingsHash {mustBeText} = ''
    opts.cacheFile {mustBeText} = ''
    opts.saveEvery (1, 1) double {mustBePositive} = 100
    opts.verbose (1, 1) logical = false
    opts.parallel (1, 1) logical = true
end
seqDir = regexprep(char(seqDir), '[\\/]+$', '');
[~, name] = fileparts(seqDir);
splitName = mimo.frontend.split_of(name, realCfg);
step = opts.step;
if isempty(step)
    if isempty(splitName)
        error('mimo:frontend:noSplit', '%s is on no split day of configs/real.json', name);
    end
    step = realCfg.frame_step.(splitName);
end
files = mimo.frontend.frame_paths(seqDir);
if isempty(files)
    error('mimo:frontend:noFrames', 'no radar frames in %s', seqDir);
end
frames = mimo.frontend.frame_number(files);
pick = 1:step:numel(files);
pick = pick(1:min(numel(pick), opts.maxFrames));
labels = read_all_labels(seqDir, max(frames));
speeds = mimo.frontend.label_speeds(labels, radar.framePeriodS, ...
    'halfWindow', realCfg.label_speed.half_window, ...
    'maxGroundSpeed', realCfg.label_speed.max_ground_speed_mps);

content = mimo.frontend.extraction_settings(radar, settings, realCfg);
hash = char(opts.settingsHash);
if isempty(hash)
    hash = mimo.real.settings_hash(content);
end
info = struct('recording', name, 'split', splitName, 'frameStep', step, ...
    'framesPlanned', numel(pick), 'framesProcessed', 0, 'complete', false, ...
    'settingsHash', hash, 'settings', content);

R = zeros(0, 17);
blocks = {zeros(radar.nVirtual, 0)};
first = 1;
cache = char(opts.cacheFile);
if ~isempty(cache) && isfile(cache)
    C = load(cache, 'rows', 'X', 'info');
    if same_plan(C, info)
        if C.info.complete
            rows = C.rows;
            X = C.X;
            info = C.info;
            return
        end
        R = double(table2array(C.rows));
        blocks = {C.X};
        first = C.info.framesProcessed + 1;
        info.framesProcessed = C.info.framesProcessed;
    end
end

todo = first:numel(pick);
labelled = todo(ismember(frames(pick(todo)), labels.frame));
if opts.parallel && isempty(cache) && mimo.util.workers() > 1 && numel(labelled) > 1
    % Contiguous chunks of the labelled frames, one job each; the results are joined in
    % job order, so the rows come out as in the loop below.
    jobs = frame_chunks(labelled, mimo.util.workers());
    fn = @(jj) chunk_rows(files(pick(jj)), frames(pick(jj)), labels, speeds, radar, ...
        settings, realCfg);
    out = mimo.util.run_points(fn, jobs, 'label', name);
    for c = 1:numel(out)
        R = [R; out{c}.R]; %#ok<AGROW>
        blocks{end + 1} = out{c}.X; %#ok<AGROW>
    end
    todo = [];
    info.framesProcessed = numel(pick);
end
for j = todo
    k = frames(pick(j));
    lab = labels(labels.frame == k, :);
    if height(lab) > 0
        [newR, newX] = frame_rows(files{pick(j)}, k, lab, speeds, radar, settings, realCfg);
        R = [R; newR]; %#ok<AGROW>
        blocks{end + 1} = newX; %#ok<AGROW>
    end
    info.framesProcessed = j;
    if mod(j, opts.saveEvery) == 0
        if ~isempty(cache)
            save_cache(cache, R, blocks, info);
        end
        if opts.verbose
            fprintf('%s: %d of %d frames, %d snapshots\n', name, j, numel(pick), size(R, 1));
        end
    end
end
info.complete = true;
rows = rows_table(R);
X = [blocks{:}];
if ~isempty(cache)
    save_cache(cache, R, blocks, info);
end
end

function out = chunk_rows(fileList, frameList, labels, speeds, radar, settings, realCfg)
% Rows and snapshots of a run of frames, in order (one job; reads and computes only).
R = zeros(0, 17);
blocks = {zeros(radar.nVirtual, 0)};
for i = 1:numel(frameList)
    lab = labels(labels.frame == frameList(i), :);
    [newR, newX] = frame_rows(fileList{i}, frameList(i), lab, speeds, radar, settings, realCfg);
    R = [R; newR]; %#ok<AGROW>
    blocks{end + 1} = newX; %#ok<AGROW>
end
out = struct('R', R, 'X', [blocks{:}]);
end

function jobs = frame_chunks(idx, nChunks)
% idx split into at most nChunks contiguous, nearly equal runs.
nChunks = min(nChunks, numel(idx));
edges = round(linspace(0, numel(idx), nChunks + 1));
jobs = cell(1, nChunks);
for c = 1:nChunks
    jobs{c} = idx(edges(c) + 1:edges(c + 1));
end
end

function [R, X] = frame_rows(file, k, lab, speeds, radar, settings, realCfg)
% Rows and snapshots of one frame with labelled objects lab.
adc = mimo.frontend.read_frame(file);
[pts, rdv, ~, noise] = mimo.frontend.process_frame(adc, radar, settings, 'frame', k);
[radial, ground] = lookup_speeds(speeds, k, lab.uid);
M = mimo.frontend.match_frame(pts, lab, 'gates', realCfg.gates, 'radial', radial, ...
    'vMax', radar.maxSpeedMps, 'speedTolerance', realCfg.speed_tolerance_mps, ...
    'movingPointMps', realCfg.moving_point_mps);
lim = realCfg.label_limits;
tol = realCfg.match_tolerance;
R = zeros(0, 17);
X = zeros(radar.nVirtual, 0);
for i = 1:height(M)
    r = M.label_range_m(i);
    inArea = settings.minRangeM <= r && r <= radar.maxRangeM - lim.max_range_margin_m && ...
        abs(M.label_azimuth_deg(i)) <= lim.max_abs_azimuth_deg;
    if ~M.detected(i) || ~inArea
        continue
    end
    j = find(abs(pts.snr_db - M.snr_db(i)) <= tol.snr_db & ...
        abs(pts.speed_mps - M.speed_mps(i)) <= tol.speed_mps & ...
        abs(pts.azimuth_deg - M.azimuth_strongest_deg(i)) <= tol.azimuth_deg);
    if numel(j) ~= 1
        continue
    end
    ri = pts.range_bin(j);
    di = pts.doppler_bin(j);
    cycles = pts.speed_mps(j) * 2 * radar.chirpRepetitionS / radar.wavelengthM;
    moving = isfinite(ground(i)) && ground(i) >= realCfg.moving_threshold_mps;
    R(end + 1, :) = [k, M.uid(i), M.cls(i), r, M.label_azimuth_deg(i), radial(i), ...
        ground(i), moving, isfinite(radial(i)), M.speed_matched(i), M.n_points(i), ...
        pts.range_m(j), pts.speed_mps(j), cycles, pts.snr_db(j), noise(ri, di), ...
        pts.azimuth_deg(j)]; %#ok<AGROW>
    X(:, end + 1) = reshape(rdv(ri, di, :), [], 1); %#ok<AGROW>
end
end

function [radial, ground] = lookup_speeds(speeds, k, uid)
% Labelled radial and ground speed of the objects uid in frame k (NaN when unknown).
radial = nan(numel(uid), 1);
ground = nan(numel(uid), 1);
if height(speeds) == 0
    return
end
[found, loc] = ismember([repmat(k, numel(uid), 1), uid(:)], [speeds.frame, speeds.uid], 'rows');
radial(found) = speeds.radial_speed_mps(loc(found));
ground(found) = speeds.ground_speed_mps(loc(found));
end

function labels = read_all_labels(seqDir, lastFrame)
% Labels of frames 0 to lastFrame (text_labels/<frame, 10 digits>.csv), with a frame column.
% Frames without a radar frame count too: the speed fits use their neighbours.
labels = array2table(zeros(0, 7), 'VariableNames', ...
    {'uid', 'cls', 'px', 'py', 'wid', 'len', 'frame'});
d = dir(fullfile(seqDir, 'text_labels', '*.csv'));
present = ismember(arrayfun(@(k) sprintf('%010d.csv', k), 0:lastFrame, 'UniformOutput', false), ...
    {d(~[d.isdir]).name});
parts = cell(lastFrame + 1, 1);
for k = find(present) - 1
    T = mimo.frontend.read_labels(mimo.frontend.label_path(seqDir, k));
    T.frame = repmat(k, height(T), 1);
    parts{k + 1} = T;
end
parts = parts(~cellfun(@isempty, parts));
labels = vertcat(labels, parts{:});
end

function ok = same_plan(C, info)
% True when a cache file was made with the same settings, step and number of frames.
ok = isfield(C, 'info') && isfield(C, 'rows') && isfield(C, 'X') && ...
    isfield(C.info, 'settingsHash') && strcmp(C.info.settingsHash, info.settingsHash) && ...
    C.info.frameStep == info.frameStep && C.info.framesPlanned == info.framesPlanned;
end

function save_cache(file, R, blocks, info)
% Write rows, X and info; a temporary file and a rename keep the cache whole if a run stops.
rows = rows_table(R); %#ok<NASGU>
X = [blocks{:}]; %#ok<NASGU>
[folder, stem] = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
tmp = fullfile(folder, [stem, '.partial.mat']);
save(tmp, 'rows', 'X', 'info', '-v7');
movefile(tmp, file, 'f');
end

function T = rows_table(R)
names = {'frame', 'uid', 'cls', 'label_range_m', 'label_azimuth_deg', ...
    'label_radial_speed_mps', 'label_ground_speed_mps', 'moving', 'speed_known', ...
    'speed_matched', 'n_points', 'range_m', 'speed_mps', 'doppler_cycles', 'snr_db', ...
    'noise_power', 'fmcw_azimuth_deg'};
T = array2table(R, 'VariableNames', names);
T.moving = logical(T.moving);
T.speed_known = logical(T.speed_known);
T.speed_matched = logical(T.speed_matched);
end
