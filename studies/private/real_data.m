function D = real_data(splits)
%REAL_DATA  Rows and snapshots of chosen splits from the snapshot file of the recordings.
%   D = real_data(splits) loads real_snapshot_file() (rows, X, info, written by
%   mimo.frontend.merge_cache) once and returns a struct with one field per split named
%   in splits (a cell, for example {'tuning'}), each a struct with
%     rows  the rows of that split, in file order (a table with the columns of
%           mimo.frontend.extract_sequence and recording, split, day)
%     X     their snapshots (virtual antennas x rows, complex double)
%   and the field info, the file's info struct (recordings, splits, rowsPerRecording,
%   settingsHash, ...). Rows of the other splits are dropped at once, so a study that asks
%   for the tuning days never uses a test-day row.
arguments
    splits cell
end
file = real_snapshot_file();
if ~isfile(file)
    error('real_data:noFile', ['the snapshot file is missing (data/export/', ...
        'mimo_snapshots.mat): run the real_extract step or see data/README.md']);
end
S = load(file, 'rows', 'X', 'info');
if ~all(isfield(S, {'rows', 'X', 'info'}))
    error('real_data:badFile', 'the snapshot file must hold rows, X and info');
end
needed = {'frame', 'cls', 'label_azimuth_deg', 'label_radial_speed_mps', 'moving', ...
    'speed_known', 'range_m', 'doppler_cycles', 'snr_db', 'recording', 'split'};
missing = setdiff(needed, S.rows.Properties.VariableNames);
if ~isempty(missing)
    error('real_data:columns', 'the snapshot file has no column %s', strjoin(missing, ', '));
end
if size(S.X, 2) ~= height(S.rows)
    error('real_data:size', 'the snapshot file has %d rows but %d snapshots', ...
        height(S.rows), size(S.X, 2));
end
D = struct('info', S.info);
for i = 1:numel(splits)
    keep = strcmp(S.rows.split, splits{i});
    D.(splits{i}) = struct('rows', S.rows(keep, :), 'X', double(S.X(:, keep)));
end
end
