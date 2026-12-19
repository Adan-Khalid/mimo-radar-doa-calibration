function files = real_fetch(mode, outRoot, part, action)
%REAL_FETCH  Download the archive of recordings once and check its size.
%   real_fetch(mode, outRoot, 'all') makes sure the archive named in
%   configs/recordings.json (url, file, bytes) is in the data root
%   (mimo.frontend.data_root('base', true), by default fullfile(tempdir, 'radar_data')):
%   it downloads it only when it is missing or has the wrong size (an interrupted download
%   continues) and then checks the byte count. It does not unpack anything: the front end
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
end
if status ~= 0 || file_bytes(archive) ~= cfg.bytes
    fprintf('curl did not finish (status %d), trying websave\n', status);
    websave(archive, cfg.url, weboptions('Timeout', 600));
end
if file_bytes(archive) ~= cfg.bytes
    error('real_fetch:size', '%s has %d bytes, expected %d', cfg.file, ...
        file_bytes(archive), cfg.bytes);
end
fprintf('%s: %d bytes, as expected, in %.1f min\n', cfg.file, cfg.bytes, toc(t0) / 60);
end

function n = file_bytes(file)
n = -1;
info = dir(file);
if isscalar(info)
    n = info.bytes;
end
end
