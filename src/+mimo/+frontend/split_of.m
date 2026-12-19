function splitName = split_of(name, realCfg)
%SPLIT_OF  Split of a recording, 'tuning' or 'test', from its day ('' for neither).
%   splitName = mimo.frontend.split_of(name) takes the day from the first ten characters of
%   the recording name (2019_04_30_mlms000 -> 2019-04-30) and looks it up in the day lists
%   (field splits) of configs/real.json. Splitting by day keeps every frame of one scene in
%   one split.
%   splitName = mimo.frontend.split_of(name, realCfg) uses a struct read from that file.
arguments
    name {mustBeTextScalar}
    realCfg struct = mimo.util.config('real')
end
name = char(name);
splitName = '';
if numel(name) <= 10
    return
end
day = [name(1:4), '-', name(6:7), '-', name(9:10)];
splits = fieldnames(realCfg.splits);
for i = 1:numel(splits)
    if any(strcmp(day, cellstr(realCfg.splits.(splits{i}))))
        splitName = splits{i};
        return
    end
end
end
