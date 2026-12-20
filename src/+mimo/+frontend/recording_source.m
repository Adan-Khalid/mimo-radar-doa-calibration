function src = recording_source()
%RECORDING_SOURCE  Where the recordings are: the downloaded archive or unpacked folders.
%   src = mimo.frontend.recording_source() returns a struct:
%     kind     'zip' when the data root (mimo.frontend.data_root('base', true)) holds the
%              archive named in configs/recordings.json (file) with its expected size
%              (bytes); else 'folders' when mimo.frontend.data_root() finds unpacked
%              recording folders, which are then read in place and never changed
%     names    sorted recording names (a cell column), from the archive listing or the
%              folders
%     frames   number of radar frame files of each recording (a column)
%     root     folder that holds (or, for 'zip', will hold) the recording folders
%     base     the data root; for 'zip' the archive is unpacked there
%     zip      path of the archive ('' for 'folders')
%     prefix   folder of the recordings inside the archive, for example 'Automotive/'
%              ('' for 'folders')
%   Errors with mimo:frontend:noRecordings when there is neither. Listing the archive
%   reads only its directory (system unzip -Z1); the result is kept for the session, so
%   the call is cheap enough to serve as a readiness check.
%   Theory: docs/01_theory.md, section 1.1.
cfg = mimo.util.config('recordings');
base = mimo.frontend.data_root('base', true);
archive = fullfile(base, cfg.file);
note = '';
if isfile(archive)
    d = dir(archive);
    bad = mimo.frontend.archive_problem(archive);
    if d.bytes == cfg.bytes && isempty(bad)
        [prefix, names, frames] = archive_listing(archive, d.bytes, d.datenum);
        src = struct('kind', 'zip', 'names', {names}, 'frames', frames, ...
            'root', fullfile(base, regexprep(prefix, '/$', '')), 'base', base, ...
            'zip', archive, 'prefix', prefix);
        return
    end
    note = sprintf(' (%s has %d bytes, not the expected %d)', archive, d.bytes, cfg.bytes);
    if ~isempty(bad)
        note = sprintf(' (%s is not the archive: %s)', archive, bad);
    end
end
try
    root = mimo.frontend.data_root();
catch err
    if ~strcmp(err.identifier, 'mimo:frontend:noRecordings')
        rethrow(err);
    end
    error('mimo:frontend:noRecordings', ['no recordings: neither the archive %s%s nor ', ...
        'unpacked recording folders were found; download the archive with ', ...
        'run_all(''full'', ''fetch'', true) or see data/README.md'], archive, note);
end
names = mimo.frontend.list_sequences(root);
frames = zeros(numel(names), 1);
for i = 1:numel(names)
    frames(i) = numel(dir(fullfile(root, names{i}, 'radar_raw_frame', '*.mat')));
end
src = struct('kind', 'folders', 'names', {names}, 'frames', frames, 'root', root, ...
    'base', root, 'zip', '', 'prefix', '');
end

function [prefix, names, frames] = archive_listing(archive, bytes, stamp)
% Recording names, their frame counts and the folder above them, from the archive's
% listing; kept for the session for an unchanged archive.
persistent cache
key = sprintf('%s|%d|%.10f', archive, bytes, stamp);
if isstruct(cache) && strcmp(cache.key, key)
    prefix = cache.prefix;
    names = cache.names;
    frames = cache.frames;
    return
end
[status, out] = system([mimo.frontend.unzip_command(), ' -Z1 ', ...
    mimo.frontend.shell_quote(archive)]);
if status ~= 0
    error('mimo:frontend:unzip', 'listing %s failed: %s', archive, strtrim(out));
end
% One line per member: <prefix><recording>/radar_raw_frame/<frame>.mat
pattern = '^([^\r\n]*?)(\d{4}_\d{2}_\d{2}_\w+)/radar_raw_frame/[^/\r\n]+\.mat\r?$';
tok = regexp(out, pattern, 'tokens', 'lineanchors');
if isempty(tok)
    error('mimo:frontend:noRecordings', 'no radar frames listed in %s', archive);
end
tok = vertcat(tok{:});
% The folder with the most frames holds the recordings (this skips copies such as the
% resource files some archivers add under another folder).
[prefixes, ~, where] = unique(tok(:, 1));
[~, best] = max(accumarray(where(:), 1));
prefix = prefixes{best};
tok = tok(where == best, :);
[names, ~, slot] = unique(tok(:, 2));
frames = accumarray(slot(:), 1);
names = names(:);
cache = struct('key', key, 'prefix', prefix, 'names', {names}, 'frames', frames);
end
