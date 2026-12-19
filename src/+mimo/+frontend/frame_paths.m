function files = frame_paths(seqDir)
%FRAME_PATHS  Radar frame files of one recording, in frame order.
%   files = mimo.frontend.frame_paths(seqDir) lists <seqDir>/radar_raw_frame/*.mat and
%   returns their full paths as a cell column sorted by frame number
%   (mimo.frontend.frame_number), not by name.
arguments
    seqDir {mustBeTextScalar}
end
d = dir(fullfile(seqDir, 'radar_raw_frame', '*.mat'));
d = d(~[d.isdir]);
files = cell(numel(d), 1);
for i = 1:numel(d)
    files{i} = fullfile(d(i).folder, d(i).name);
end
if isempty(files)
    return
end
[~, order] = sort(mimo.frontend.frame_number(files));
files = files(order);
end
