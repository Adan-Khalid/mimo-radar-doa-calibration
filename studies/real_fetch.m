function files = real_fetch(mode, outRoot, part, action)
%REAL_FETCH  Download the recordings once and unpack the radar frames and labels.
%   real_fetch(mode, outRoot, 'all') makes sure the recordings are unpacked under the data
%   root (mimo.frontend.data_root('base', true), by default fullfile(tempdir,
%   'radar_data')). It skips every part that is already done:
%     1. the archive (configs/recordings.json: url, file, bytes) is downloaded only when
%        it is missing or has the wrong size; an interrupted download continues;
%     2. its size is checked against the expected byte count;
%     3. only the radar frames and the labels are unpacked (the camera images are not
%        used), and files already there are kept;
%     4. the number of recording folders is checked.
%   Nothing is written inside the repository, so files = real_fetch(..., 'list') is
%   empty. The recordings are only read afterwards, never changed.
%   run_all calls this step only when asked to: run_all('full', 'fetch', true).
arguments
    mode (1, :) char = 'full' %#ok<INUSA>
    outRoot (1, :) char = '' %#ok<INUSA>
    part (1, :) char = 'all'
    action (1, :) char = 'run'
end
files = {};
if strcmp(action, 'list')
    return
end
if ~strcmp(part, 'all')
    error('real_fetch:part', 'real_fetch has one part, ''all''');
end
cfg = mimo.util.config('recordings');
base = mimo.frontend.data_root('base', true);
done = fullfile(base, 'unpacked_ok.json');
if isfile(done) && numel(recording_folders(base)) >= cfg.recordings
    fprintf('recordings already unpacked (%d folders)\n', numel(recording_folders(base)));
    return
end
if ~isfolder(base)
    mkdir(base);
end
archive = fullfile(base, cfg.file);
if file_bytes(archive) ~= cfg.bytes
    download(cfg.url, archive, cfg.bytes);
end
if file_bytes(archive) ~= cfg.bytes
    error('real_fetch:size', '%s has %d bytes, expected %d', cfg.file, ...
        file_bytes(archive), cfg.bytes);
end
fprintf('%s: %d bytes, as expected\n', cfg.file, cfg.bytes);
unpack(archive, base, cellstr(cfg.unpack));
found = recording_folders(base);
if numel(found) < cfg.recordings
    error('real_fetch:count', 'found %d recording folders after unpacking, expected %d', ...
        numel(found), cfg.recordings);
end
mimo.report.write_json(struct('file', cfg.file, 'bytes', cfg.bytes, ...
    'recordings', numel(found)), done);
fprintf('recordings unpacked: %d folders\n', numel(found));
end

function download(url, archive, expected)
% curl continues an interrupted download (-C -). MATLAB's own library path breaks the
% system curl in MATLAB Online, hence env -u LD_LIBRARY_PATH. websave is the fallback.
t0 = tic;
fprintf('downloading %d bytes ...\n', expected);
cmd = sprintf('env -u LD_LIBRARY_PATH curl -L --fail --retry 5 -C - -s -S -o "%s" "%s"', ...
    archive, url);
status = 1;
if isunix
    status = system(cmd);
end
if status ~= 0 || file_bytes(archive) ~= expected
    fprintf('curl did not finish (status %d), trying websave\n', status);
    websave(archive, url, weboptions('Timeout', 600));
end
fprintf('download took %.1f min\n', toc(t0) / 60);
end

function unpack(archive, base, patterns)
% The system unzip extracts only the matching members and keeps files already there
% (-n). Without it, MATLAB's unzip extracts the whole archive.
t0 = tic;
[status, ~] = system('env -u LD_LIBRARY_PATH unzip -v');
if isunix && status == 0
    quoted = strjoin(cellfun(@(p) ['"', p, '"'], patterns, 'UniformOutput', false), ' ');
    status = system(sprintf('env -u LD_LIBRARY_PATH unzip -n -q "%s" %s -d "%s"', ...
        archive, quoted, base));
    % unzip returns 1 for warnings only; the folder count is checked afterwards.
    if status > 1
        error('real_fetch:unzip', 'unzip stopped with status %d', status);
    end
else
    unzip(archive, base);
end
fprintf('unpacking took %.1f min\n', toc(t0) / 60);
end

function names = recording_folders(base)
% Recording folders (for example 2019_04_09_bms1000) directly in base or one level down.
names = {};
if ~isfolder(base)
    return
end
for pattern = {'*', fullfile('*', '*')}
    d = dir(fullfile(base, pattern{1}));
    d = d([d.isdir] & ~cellfun(@isempty, regexp({d.name}, '^\d{4}_\d{2}_\d{2}_', 'once')));
    d = d(arrayfun(@(e) isfolder(fullfile(e.folder, e.name, 'radar_raw_frame')), d));
    names = [names, {d.name}]; %#ok<AGROW>
end
names = unique(names);
end

function n = file_bytes(file)
n = -1;
info = dir(file);
if isscalar(info)
    n = info.bytes;
end
end
