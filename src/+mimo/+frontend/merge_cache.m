function [rows, X, info] = merge_cache(cacheDir, outFile)
%MERGE_CACHE  Join the finished recordings of the extraction cache into one snapshot file.
%   [rows, X, info] = mimo.frontend.merge_cache(cacheDir, outFile) reads every cache file
%   <cacheDir>/<recording>.mat written by mimo.frontend.extract_sequence, keeps the
%   finished ones (info.complete), and saves to outFile (MAT, version 7):
%     rows  the rows of all recordings in name order, with three more columns: recording,
%           split and day (cell columns of text)
%     X     the snapshots, column i for row i
%     info  struct: recordings, splits (cell columns), frameStep, framesProcessed,
%           rowsPerRecording (columns, one entry per recording), settingsHash, settings,
%           skipped (cache files left out because they are not finished)
%   All finished recordings must share one settings hash. Defaults ('' or no argument):
%   cacheDir = cache_dir and outFile = export_file of configs/real.json
%   (data/cache/frontend and data/export/mimo_snapshots.mat).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    cacheDir {mustBeText} = ''
    outFile {mustBeText} = ''
end
cacheDir = char(cacheDir);
outFile = char(outFile);
if isempty(cacheDir) || isempty(outFile)
    realCfg = mimo.util.config('real');
    if isempty(cacheDir)
        cacheDir = fullfile(mimo.util.repo_root(), realCfg.cache_dir);
    end
    if isempty(outFile)
        outFile = fullfile(mimo.util.repo_root(), realCfg.export_file);
    end
end
d = dir(fullfile(cacheDir, '*.mat'));
names = sort({d(~[d.isdir]).name});
names = names(~endsWith(names, '.partial.mat'));
parts = {};
blocks = {};
info = struct('recordings', {cell(0, 1)}, 'splits', {cell(0, 1)}, ...
    'frameStep', zeros(0, 1), 'framesProcessed', zeros(0, 1), ...
    'rowsPerRecording', zeros(0, 1), 'settingsHash', '', 'settings', struct(), ...
    'skipped', {cell(0, 1)});
for i = 1:numel(names)
    C = load(fullfile(cacheDir, names{i}), 'rows', 'X', 'info');
    if ~isfield(C, 'info') || ~C.info.complete
        info.skipped{end + 1, 1} = names{i};
        continue
    end
    if isempty(info.settingsHash)
        info.settingsHash = C.info.settingsHash;
        info.settings = C.info.settings;
    elseif ~strcmp(info.settingsHash, C.info.settingsHash)
        error('mimo:frontend:mixedSettings', ...
            '%s was extracted with other settings than %s', names{i}, info.recordings{1});
    end
    T = C.rows;
    n = height(T);
    T.recording = repmat({C.info.recording}, n, 1);
    T.split = repmat({C.info.split}, n, 1);
    T.day = repmat({mimo.frontend.sequence_day(C.info.recording)}, n, 1);
    parts{end + 1} = T; %#ok<AGROW>
    blocks{end + 1} = C.X; %#ok<AGROW>
    info.recordings{end + 1, 1} = C.info.recording;
    info.splits{end + 1, 1} = C.info.split;
    info.frameStep(end + 1, 1) = C.info.frameStep;
    info.framesProcessed(end + 1, 1) = C.info.framesProcessed;
    info.rowsPerRecording(end + 1, 1) = n;
end
if isempty(parts)
    error('mimo:frontend:noCache', 'no finished recording in %s', cacheDir);
end
rows = vertcat(parts{:});
X = [blocks{:}];
folder = fileparts(outFile);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
save(outFile, 'rows', 'X', 'info', '-v7');
end
