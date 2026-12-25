function summary = run_extraction(opts)
%RUN_EXTRACTION  Snapshots of every recording of the chosen splits, one recording at a time.
%   summary = mimo.frontend.run_extraction() takes the recordings of the tuning and test
%   days from mimo.frontend.recording_source() and, for each one whose cache file is not
%   already valid, in turn:
%     1. unpacks only that recording's radar frames and labels (the members of
%        configs/recordings.json) into the data root, from the archive when it is on disk,
%        else after downloading just those two folders of it (mimo.frontend.fetch_member)
%     2. runs mimo.frontend.extract_sequence on the recording folder (its frames may be
%        spread over thread workers, see there)
%     3. writes <cacheDir>/<recording>.mat (rows, X, info) and copies it to the checkpoint
%        folder (mimo.util.checkpoint), so a finished recording survives the end of a
%        session
%     4. deletes the recording folder it unpacked, also after an error, so the disk holds
%        at most one recording besides an archive that was already there.
%        Recordings found as folders, and a recording folder already in the data root
%        that this function did not unpack, are read in place and never changed.
%   and prints one line per recording. A cache file is valid when it is finished and was
%   made with the same settings (hash), frame step and number of frames; such recordings
%   are skipped (a new session restores them from the checkpoint). At the end the finished
%   caches are merged (mimo.frontend.merge_cache) and the merged file is checkpointed.
%   Options (name-value):
%     'splits'     cell array of split names (default {'tuning', 'test'})
%     'cacheDir'   cache folder ('' for cache_dir of configs/real.json, data/cache/frontend)
%     'outFile'    merged file ('' for export_file of configs/real.json,
%                  data/export/mimo_snapshots.mat)
%     'maxFrames'  frames per recording, for a quick run (default Inf: all)
%     'merge'      merge the caches at the end (default true)
%   Relative folders are taken from the repository root. summary is a table with one row
%   per recording: recording, split, rows (snapshots), frames (processed), seconds (NaN
%   when read from the cache), source ('cache' or 'run').
%   Theory: docs/01_theory.md, section 1.1.
arguments
    opts.splits = {'tuning', 'test'}
    opts.cacheDir {mustBeText} = ''
    opts.outFile {mustBeText} = ''
    opts.maxFrames (1, 1) double = Inf
    opts.merge (1, 1) logical = true
end
radar = mimo.frontend.radar_config();
settings = mimo.frontend.load_settings();
realCfg = mimo.util.config('real');
hash = mimo.real.settings_hash(mimo.frontend.extraction_settings(radar, settings, realCfg));
src = mimo.frontend.recording_source();
cacheDir = from_repo(opts.cacheDir, realCfg.cache_dir);
outFile = from_repo(opts.outFile, realCfg.export_file);

splitOf = cellfun(@(n) mimo.frontend.split_of(n, realCfg), src.names, 'UniformOutput', false);
keep = ismember(splitOf, cellstr(opts.splits));
recording = src.names(keep);
splitOf = splitOf(keep);
nFiles = src.frames(keep);
n = numel(recording);
counts = nan(n, 1);
frames = nan(n, 1);
secs = nan(n, 1);
source = repmat({'run'}, n, 1);
for i = 1:n
    file = fullfile(cacheDir, [recording{i}, '.mat']);
    step = realCfg.frame_step.(splitOf{i});
    planned = min(numel(1:step:nFiles(i)), opts.maxFrames);
    C = reusable_cache(file, step, planned, hash);
    if ~isempty(C)
        counts(i) = height(C.rows);
        frames(i) = C.info.framesProcessed;
        source{i} = 'cache';
        fprintf('%s: %d snapshots from %d frames, from the cache\n', recording{i}, ...
            counts(i), frames(i));
        continue
    end
    t0 = tic;
    [rows, X, info] = extract_one(src, recording{i}, radar, settings, realCfg, hash, ...
        opts.maxFrames);
    secs(i) = toc(t0);
    write_cache(file, rows, X, info);
    counts(i) = height(rows);
    frames(i) = info.framesProcessed;
    fprintf('%s: %d snapshots from %d frames in %.0f s\n', recording{i}, counts(i), ...
        frames(i), secs(i));
end

if opts.merge
    mimo.frontend.merge_cache(cacheDir, outFile);
    checkpoint_file(outFile);
end
summary = table(recording, splitOf, counts, frames, secs, source, 'VariableNames', ...
    {'recording', 'split', 'rows', 'frames', 'seconds', 'source'});
end

function [rows, X, info] = extract_one(src, name, radar, settings, realCfg, hash, maxFrames)
% One recording; an archive member is unpacked first and its folder deleted on the way out
% (onCleanup runs on a normal return and after an error).
seqDir = fullfile(src.root, name);
if ~strcmp(src.kind, 'folders')
    ours = unpack(src, name);
    if ours
        cleaner = onCleanup(@() remove_unpacked(seqDir)); %#ok<NASGU>
    end
end
[rows, X, info] = mimo.frontend.extract_sequence(seqDir, radar, settings, realCfg, ...
    'maxFrames', maxFrames, 'settingsHash', hash);
end

function ours = unpack(src, name)
% Unpack the radar frames and labels of one recording into src.base.
% A marker file, written before unzip runs, says that this function made the folder, so
% that it (and a partial unpack left by a stopped session) may be deleted again. A
% folder that is already there without the marker was unpacked by someone else: it is
% read in place and left alone (ours = false).
cfg = mimo.util.config('recordings');
members = cellstr(cfg.members);
seqDir = fullfile(src.root, name);
marker = fullfile(seqDir, marker_name());
ours = ~isfolder(seqDir) || isfile(marker);
if ~ours
    for i = 1:numel(members)
        if ~isfolder(fullfile(seqDir, members{i}))
            error('mimo:frontend:unzip', '%s is there without its %s folder', seqDir, ...
                members{i});
        end
    end
    return
end
if ~isfolder(seqDir)
    mkdir(seqDir);
end
fid = fopen(marker, 'w');
fclose(fid);
try
    for i = 1:numel(members)
        unpack_member(src, name, members{i});
    end
catch err
    remove_unpacked(seqDir);
    rethrow(err);
end
for i = 1:numel(members)
    if ~isfolder(fullfile(seqDir, members{i}))
        remove_unpacked(seqDir);
        error('mimo:frontend:unzip', '%s has no %s folder after unpacking', name, members{i});
    end
end
end

function unpack_member(src, name, member)
% One folder of one recording. Without the archive on disk it is downloaded as a small zip
% file first, which is deleted on the way out.
folder = [src.prefix, name, '/', member, '/'];
file = src.zip;
if strcmp(src.kind, 'parts')
    file = fullfile(src.base, [name, '_', member, '.zip']);
    cleaner = onCleanup(@() delete_file(file)); %#ok<NASGU>
    cfg = mimo.util.config('recordings');
    mimo.frontend.fetch_member(src.directory, cfg.url, folder, file);
end
[status, out] = system(sprintf('%s -q -o %s %s -d %s', mimo.frontend.unzip_command(), ...
    mimo.frontend.shell_quote(file), mimo.frontend.shell_quote([folder, '*']), ...
    mimo.frontend.shell_quote(src.base)));
if status ~= 0
    error('mimo:frontend:unzip', 'unpacking %s of %s from %s failed: %s', member, name, ...
        file, strtrim(out));
end
end

function delete_file(file)
if isfile(file)
    delete(file);
end
end

function remove_unpacked(seqDir)
% Delete a recording folder, but only one that carries the marker of unpack.
if isfolder(seqDir) && isfile(fullfile(seqDir, marker_name()))
    rmdir(seqDir, 's');
end
end

function name = marker_name()
name = 'unpacked_by_run_extraction';
end

function write_cache(file, rows, X, info) %#ok<INUSD>
% Write a recording's cache file (temporary name, then rename) and checkpoint it.
folder = fileparts(file);
if ~isfolder(folder)
    mkdir(folder);
end
tmp = [file(1:end - 4), '.partial.mat'];
save(tmp, 'rows', 'X', 'info', '-v7');
movefile(tmp, file, 'f');
checkpoint_file(file);
end

function C = reusable_cache(file, step, planned, hash)
% The cache file's contents when it is finished and made with these settings and frame
% count, else [].
C = [];
if ~isfile(file)
    return
end
S = load(file, 'rows', 'info');
if ~isfield(S, 'rows') || ~isfield(S, 'info') || ~isfield(S.info, 'complete') || ...
        ~isfield(S.info, 'settingsHash')
    return
end
if S.info.complete && strcmp(S.info.settingsHash, hash) && S.info.frameStep == step && ...
        S.info.framesPlanned == planned
    C = S;
else
    fprintf('%s: made with other settings or frame count, extracting again\n', file);
end
end

function p = from_repo(given, default)
% A path from an option or the configured default; relative paths from the repo root.
p = char(given);
if isempty(p)
    p = char(default);
end
if isempty(regexp(p, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
    p = fullfile(mimo.util.repo_root(), p);
end
end

function checkpoint_file(file)
% Checkpoint a file that lies inside the repository (paths outside it are left alone).
repo = strrep(mimo.util.repo_root(), '\', '/');
file = strrep(file, '\', '/');
if startsWith(file, [repo, '/'])
    mimo.util.checkpoint(file(numel(repo) + 2:end));
end
end
