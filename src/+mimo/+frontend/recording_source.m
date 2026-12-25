function src = recording_source()
%RECORDING_SOURCE  Where the recordings are: an archive, its parts online, or folders.
%   src = mimo.frontend.recording_source() returns a struct:
%     kind       'zip' when the data root (mimo.frontend.data_root('base', true)) holds
%                the archive named in configs/recordings.json (file) with its expected
%                size (bytes); else 'parts' when it holds the archive's directory, which
%                real_fetch downloads (each recording is then fetched when it is needed);
%                else 'folders' when mimo.frontend.data_root() finds unpacked recording
%                folders, which are then read in place and never changed
%     names      sorted recording names (a cell column), from the archive's listing or the
%                folders
%     frames     number of radar frame files of each recording (a column)
%     root       folder that holds (or will hold) the recording folders
%     base       the data root; recordings of an archive are unpacked there
%     zip        path of the archive ('' unless kind is 'zip')
%     prefix     folder of the recordings inside the archive, for example 'Automotive/'
%                ('' for 'folders')
%     directory  the archive's directory (mimo.frontend.zip_directory) for 'parts', else []
%   Errors with mimo:frontend:noRecordings when there is none of the three. The listing of
%   an archive is kept for the session, so the call is cheap enough to serve as a
%   readiness check.
%   Theory: docs/01_theory.md, section 1.1.
cfg = mimo.util.config('recordings');
base = mimo.frontend.data_root('base', true);
archive = fullfile(base, cfg.file);
note = '';
if isfile(archive)
    d = dir(archive);
    bad = mimo.frontend.archive_problem(archive);
    if d.bytes == cfg.bytes && isempty(bad)
        src = from_archive('zip', base, listing(archive, d, @whole_archive));
        src.zip = archive;
        return
    end
    note = sprintf(' (%s has %d bytes, not the expected %d)', archive, d.bytes, cfg.bytes);
    if ~isempty(bad)
        note = sprintf(' (%s is not the archive: %s)', archive, bad);
    end
end
d = dir([archive, '.directory']);
if isscalar(d) && d.bytes == cfg.tail_bytes
    src = from_archive('parts', base, listing([archive, '.directory'], d, ...
        @(file) directory_only(file, cfg.bytes)));
    return
end
try
    root = mimo.frontend.data_root();
catch err
    if ~strcmp(err.identifier, 'mimo:frontend:noRecordings')
        rethrow(err);
    end
    error('mimo:frontend:noRecordings', ['no recordings: neither the archive %s%s nor ', ...
        'unpacked recording folders were found; fetch them with ', ...
        'run_all(''full'', ''fetch'', true) or see data/README.md'], archive, note);
end
names = mimo.frontend.list_sequences(root);
frames = zeros(numel(names), 1);
for i = 1:numel(names)
    frames(i) = numel(dir(fullfile(root, names{i}, 'radar_raw_frame', '*.mat')));
end
src = struct('kind', 'folders', 'names', {names}, 'frames', frames, 'root', root, ...
    'base', root, 'zip', '', 'prefix', '', 'directory', []);
end

function src = from_archive(kind, base, L)
src = struct('kind', kind, 'names', {L.names}, 'frames', L.frames, 'root', ...
    fullfile(base, regexprep(L.prefix, '/$', '')), 'base', base, 'zip', '', ...
    'prefix', L.prefix, 'directory', L.directory);
end

function L = listing(file, info, reader)
% Recording names, their frame counts and the folder above them; kept for the session for
% an unchanged file.
persistent cache
key = sprintf('%s|%d|%.10f', file, info.bytes, info.datenum);
if isstruct(cache) && strcmp(cache.key, key)
    L = cache;
    return
end
[members, directory] = reader(file);
% One line per member: <prefix><recording>/radar_raw_frame/<frame>.mat
pattern = '^([^\r\n]*?)(\d{4}_\d{2}_\d{2}_\w+)/radar_raw_frame/[^/\r\n]+\.mat\r?$';
tok = regexp(members, pattern, 'tokens', 'lineanchors');
if isempty(tok)
    error('mimo:frontend:noRecordings', 'no radar frames listed in %s', file);
end
tok = vertcat(tok{:});
% The folder with the most frames holds the recordings (this skips copies such as the
% resource files some archivers add under another folder).
[prefixes, ~, where] = unique(tok(:, 1));
[~, best] = max(accumarray(where(:), 1));
tok = tok(where == best, :);
[names, ~, slot] = unique(tok(:, 2));
L = struct('key', key, 'prefix', prefixes{best}, 'names', {names(:)}, 'frames', ...
    accumarray(slot(:), 1), 'directory', directory);
cache = L;
end

function [members, directory] = whole_archive(file)
% The member names of an archive on disk, one per line.
[status, members] = system([mimo.frontend.unzip_command(), ' -Z1 ', ...
    mimo.frontend.shell_quote(file)]);
if status ~= 0
    error('mimo:frontend:unzip', 'listing %s failed: %s', file, strtrim(members));
end
directory = [];
end

function [members, directory] = directory_only(file, archiveBytes)
% The same from the downloaded end of the archive.
fid = fopen(file, 'r');
tail = fread(fid, Inf, '*uint8').';
fclose(fid);
directory = mimo.frontend.zip_directory(tail, archiveBytes);
members = strjoin(directory.names, newline);
end
