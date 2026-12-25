function files = real_fetch(mode, outRoot, part, action)
%REAL_FETCH  Make the recordings available: download the archive's directory once.
%   real_fetch(mode, outRoot, 'all') downloads the last tail_bytes bytes of the archive
%   named in configs/recordings.json (url, file, bytes) into the data root
%   (mimo.frontend.data_root('base', true), by default fullfile(tempdir, 'radar_data')).
%   They hold the zip directory, which says where every recording is. It checks that the
%   directory lists the expected number of recordings and downloads nothing else: the
%   front end (mimo.frontend.run_extraction) fetches the radar frames and labels of one
%   recording at a time, processes them and deletes them again. So the disk never holds
%   the archive (a MATLAB Online session ends when its files grow to that size) and the
%   camera images are never downloaded. An archive downloaded by hand is used as it is.
%   A shared link out of its download quota serves a web page instead; the step then stops
%   with that reason (mimo.frontend.fetch_range).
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
archive = dir(fullfile(base, cfg.file));
directory = fullfile(base, [cfg.file, '.directory']);
saved = dir(directory);
if ~(isscalar(archive) && archive.bytes == cfg.bytes) && ...
        ~(isscalar(saved) && saved.bytes == cfg.tail_bytes)
    mimo.frontend.fetch_range(cfg.url, cfg.bytes - cfg.tail_bytes, cfg.bytes - 1, directory);
end
src = mimo.frontend.recording_source();
if numel(src.names) ~= cfg.recordings
    error('real_fetch:recordings', 'found %d recordings, expected %d', numel(src.names), ...
        cfg.recordings);
end
fprintf('%s: %d recordings, %d radar frames (source: %s)\n', cfg.file, numel(src.names), ...
    sum(src.frames), src.kind);
end
