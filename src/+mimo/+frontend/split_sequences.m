function names = split_sequences(root, splitName, realCfg)
%SPLIT_SEQUENCES  Recordings of one split under the data root, sorted by name.
%   names = mimo.frontend.split_sequences(root, splitName) returns the recordings of
%   mimo.frontend.list_sequences(root) whose day is in the day list of splitName
%   ('tuning' or 'test') in configs/real.json.
%   names = mimo.frontend.split_sequences(root, splitName, realCfg) uses a struct read from
%   that file.
arguments
    root {mustBeTextScalar}
    splitName {mustBeTextScalar}
    realCfg struct = mimo.util.config('real')
end
names = mimo.frontend.list_sequences(root);
keep = cellfun(@(n) strcmp(mimo.frontend.split_of(n, realCfg), splitName), names);
names = names(keep);
end
