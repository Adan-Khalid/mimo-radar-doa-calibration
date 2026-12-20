function files = real_fetch(mode, outRoot, part, action)
%REAL_FETCH  Download the archive of recordings once and check its size.
%   real_fetch(mode, outRoot, 'all') makes sure the archive named in
%   configs/recordings.json (url, file, bytes) is in the data root
%   (mimo.frontend.data_root('base', true), by default fullfile(tempdir, 'radar_data')):
%   it downloads it only when it is missing or has the wrong size (an interrupted download
%   continues) and then checks the byte count. A file that does not start like a zip archive
%   (a shared link out of its download quota serves a web page instead) is deleted before a
%   download continues and after every try, and the step stops with the reason
%   (mimo.frontend.archive_problem). It does not unpack anything: the front end
%   (mimo.frontend.run_extraction) unpacks one recording at a time, processes it and
%   deletes it again, so the disk never holds more than the archive and one recording.
%   Nothing is written inside the repository, so files = real_fetch(..., 'list') is
%   empty. run_all calls this step only when asked to: run_all('full', 'fetch', true).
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
if ~isfolder(base)
    mkdir(base);
end
archive = fullfile(base, cfg.file);
% A web page left by an earlier try must go first: curl -C - would append the archive to it.
bad = mimo.frontend.archive_problem(archive);
if ~isempty(bad)
    fprintf('deleting %s: %s\n', archive, bad);
    delete(archive);
end
if file_bytes(archive) == cfg.bytes
    fprintf('%s is already there (%d bytes)\n', cfg.file, cfg.bytes);
    return
end
t0 = tic;
fprintf('downloading %s (%d bytes) ...\n', cfg.file, cfg.bytes);
% MATLAB's own library path breaks the system curl in MATLAB Online, hence
% env -u LD_LIBRARY_PATH; -C - continues an interrupted download. websave is the fallback.
status = 1;
if isunix
    status = system(sprintf('env -u LD_LIBRARY_PATH curl -sSL --retry 5 -C - -o "%s" "%s"', ...
        archive, cfg.url));
    stop_if_not_archive(archive);
end
if status ~= 0 || file_bytes(archive) ~= cfg.bytes
    fprintf('curl did not finish (status %d), trying websave\n', status);
    websave(archive, cfg.url, weboptions('Timeout', 600));
    stop_if_not_archive(archive);
end
if file_bytes(archive) > cfg.bytes
    delete(archive);
    error('real_fetch:size', '%s was larger than the expected %d bytes and is deleted', ...
        cfg.file, cfg.bytes);
end
if file_bytes(archive) ~= cfg.bytes
    error('real_fetch:size', '%s has %d bytes, expected %d', cfg.file, ...
        file_bytes(archive), cfg.bytes);
end
fprintf('%s: %d bytes, as expected, in %.1f min\n', cfg.file, cfg.bytes, toc(t0) / 60);
end

function stop_if_not_archive(file)
% Delete a download that is not the archive and stop with the reason.
bad = mimo.frontend.archive_problem(file);
if ~isempty(bad)
    delete(file);
    error('real_fetch:notArchive', 'the download stopped and %s is deleted: %s', file, bad);
end
end

function n = file_bytes(file)
n = -1;
info = dir(file);
if isscalar(info)
    n = info.bytes;
end
end
