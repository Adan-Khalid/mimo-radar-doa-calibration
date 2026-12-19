function root = data_root(opts)
%DATA_ROOT  Folder that holds the recording folders (2019_04_09_bms1000 and so on).
%   root = mimo.frontend.data_root() takes the configured folder from the first of
%     1. the environment variable MIMO_DATA_ROOT
%     2. data_root in configs/paths.local.json (kept out of git)
%     3. data_root in configs/recordings.json, where an empty value means
%        fullfile(tempdir, 'radar_data')
%   that is set and not empty (a relative path is taken from the repository root). If that
%   folder holds no recording folder but exactly one of its subfolders does (the archive
%   may unpack into Automotive/), that subfolder is returned. A recording folder has a name
%   like 2019_04_09_bms1000 and a radar_raw_frame subfolder. Errors
%   (mimo:frontend:noRecordings) when no recording folder is found.
%   base = mimo.frontend.data_root('base', true) returns the configured folder itself,
%   without looking inside it and without requiring it to exist (the fetch step downloads
%   the archive there, and mimo.frontend.recording_source looks for it there).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    opts.base (1, 1) logical = false
end
repo = mimo.util.repo_root();
root = strtrim(getenv('MIMO_DATA_ROOT'));
if isempty(root)
    root = configured(fullfile(repo, 'configs', 'paths.local.json'));
end
if isempty(root)
    root = configured(fullfile(repo, 'configs', 'recordings.json'));
end
if isempty(root)
    root = fullfile(tempdir, 'radar_data');
end
if isempty(regexp(root, '^([A-Za-z]:[\\/]|[\\/])', 'once'))
    root = fullfile(repo, root);
end
if opts.base
    return
end
if ~isempty(mimo.frontend.list_sequences(root))
    return
end
d = dir(root);
d = d([d.isdir] & ~ismember({d.name}, {'.', '..'}));
inner = {};
for i = 1:numel(d)
    sub = fullfile(root, d(i).name);
    if ~isempty(mimo.frontend.list_sequences(sub))
        inner{end + 1} = sub; %#ok<AGROW>
    end
end
if isscalar(inner)
    root = inner{1};
    return
end
error('mimo:frontend:noRecordings', ['no recording folder (like 2019_04_09_bms1000 with ', ...
    'radar_raw_frame/) in %s or in exactly one of its subfolders; set MIMO_DATA_ROOT or ', ...
    'data_root in configs/paths.local.json, or run the fetch step (data/README.md)'], root);
end

function root = configured(file)
% The data_root value of a JSON file, '' when the file or the value is missing or empty.
root = '';
if isfile(file)
    s = mimo.util.read_json(file);
    if isfield(s, 'data_root') && ~isempty(s.data_root)
        root = strtrim(char(s.data_root));
    end
end
end
