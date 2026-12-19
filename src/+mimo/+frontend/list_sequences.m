function names = list_sequences(root)
%LIST_SEQUENCES  Recording folders under the data root, sorted by name.
%   names = mimo.frontend.list_sequences(root) returns, as a cell column, the names of the
%   folders in root that match YYYY_MM_DD_<letters, digits or underscores> (for example
%   2019_04_30_mlms000) and hold a radar_raw_frame folder.
%   names = mimo.frontend.list_sequences() looks in mimo.frontend.data_root().
arguments
    root {mustBeTextScalar} = mimo.frontend.data_root()
end
d = dir(root);
d = d([d.isdir]);
names = sort({d.name}).';
match = ~cellfun(@isempty, regexp(names, '^\d{4}_\d{2}_\d{2}_\w+$', 'once'));
names = names(match);
hasFrames = cellfun(@(n) isfolder(fullfile(root, n, 'radar_raw_frame')), names);
names = names(hasFrames);
end
