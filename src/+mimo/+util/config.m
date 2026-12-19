function s = config(name)
%CONFIG  Read configs/<name>.json, for example mimo.util.config('studies/estimators').
s = mimo.util.read_json(fullfile(mimo.util.repo_root(), 'configs', [char(name), '.json']));
end
