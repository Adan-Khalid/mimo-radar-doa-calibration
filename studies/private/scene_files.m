function [files, cleaner] = scene_files(recording, frame)
%SCENE_FILES  The radar frame, camera picture and labels of one frame of a recording.
%   [files, cleaner] = scene_files(recording, frame) returns the paths radar, camera and
%   labels. With recording folders on disk (mimo.frontend.recording_source) the files are
%   read in place. With the archive, or only its directory, the three files are unpacked, or
%   first downloaded by byte range (a few megabytes in all), into a new temporary folder,
%   which is deleted when cleaner goes away.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    recording (1, :) char
    frame (1, 1) double {mustBeInteger, mustBeNonnegative}
end
members = struct('radar', sprintf('radar_raw_frame/%06d.mat', frame), ...
    'camera', sprintf('images_0/%010d.jpg', frame), ...
    'labels', sprintf('text_labels/%010d.csv', frame));
src = mimo.frontend.recording_source();
cleaner = [];
root = src.root;
if ~strcmp(src.kind, 'folders')
    base = tempname;
    mkdir(base);
    cleaner = onCleanup(@() rmdir(base, 's'));
    root = fullfile(base, src.prefix);
end
names = fieldnames(members);
files = struct();
for i = 1:numel(names)
    member = [recording, '/', members.(names{i})];
    if ~strcmp(src.kind, 'folders')
        unpack(src, [src.prefix, member], base);
    end
    files.(names{i}) = fullfile(root, member);
    if ~isfile(files.(names{i}))
        error('scene_files:missing', '%s is not among the recordings', member);
    end
end
end

function unpack(src, member, base)
% One file of the archive into base, keeping its folders.
archive = src.zip;
if strcmp(src.kind, 'parts')
    cfg = mimo.util.config('recordings');
    archive = [tempname(base), '.zip'];
    mimo.frontend.fetch_member(src.directory, cfg.url, member, archive);
end
[status, out] = system(sprintf('%s -q -o %s %s -d %s', mimo.frontend.unzip_command(), ...
    mimo.frontend.shell_quote(archive), mimo.frontend.shell_quote(member), ...
    mimo.frontend.shell_quote(base)));
if status ~= 0
    error('scene_files:unzip', 'unpacking %s failed: %s', member, strtrim(out));
end
end
