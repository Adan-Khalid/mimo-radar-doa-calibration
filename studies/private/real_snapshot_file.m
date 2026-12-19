function file = real_snapshot_file()
%REAL_SNAPSHOT_FILE  Absolute path of the snapshot file of the recordings.
%   file = real_snapshot_file() is export_file of configs/real.json
%   (data/export/mimo_snapshots.mat), taken from the repository root when it is relative,
%   as mimo.frontend.run_extraction writes it. It reads only the config, so it serves the
%   'list' calls of the studies without any data.
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
cfg = jsondecode(fileread(fullfile(root, 'configs', 'real.json')));
file = char(cfg.export_file);
if isempty(regexp(file, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
    parts = strsplit(file, {'/', '\'});
    file = fullfile(root, parts{:});
end
end
