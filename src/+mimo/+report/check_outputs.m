function problems = check_outputs(folders, root, opts)
%CHECK_OUTPUTS  Check generated files before they are published.
%   problems = mimo.report.check_outputs(folders, root) looks at every file under the
%   given folders (cell array of paths relative to root) and returns a table with one row
%   per problem (file, problem). A file fails when it is empty, when a PNG or GIF does not
%   read as an image, or when a text file (csv, json, txt, md) holds a home or session
%   folder path, a MATLAB version or product listing, or an en or em dash.
%   An empty table means every file passed. Option 'exclude': relative path prefixes
%   (forward slashes) to leave out.
arguments
    folders cell
    root {mustBeTextScalar}
    opts.exclude cell = {}
end
root = char(root);
textExt = {'.csv', '.json', '.txt', '.md'};
imageExt = {'.png', '.gif'};
patterns = {
    '[A-Za-z]:[\\/]+Users[\\/]', 'home folder path'
    '/Users/[^/\s]+/', 'home folder path'
    '/home/[^/\s]+/', 'home folder path'
    '/mnt/[^/\s]+/', 'session folder path'
    'MATLAB Drive', 'session folder path'
    '(?i)licen[cs]e\s*(number|type|:)', 'version or product listing'
    '(?i)operating system\s*:', 'version or product listing'
    '(?i)java version\s*:', 'version or product listing'
    '(?i)toolbox\s+version', 'version or product listing'
    '(?i)MATLAB\s+Version\s+\d', 'version or product listing'
    char([8211, 124, 8212]), 'en or em dash'
    };
problems = cell(0, 2);
for i = 1:numel(folders)
    base = fullfile(root, folders{i});
    if ~isfolder(base)
        continue
    end
    files = dir(fullfile(base, '**', '*'));
    files = files(~[files.isdir]);
    for j = 1:numel(files)
        f = fullfile(files(j).folder, files(j).name);
        rel = relative(f, root);
        if ~isempty(opts.exclude) && startsWith(rel, opts.exclude)
            continue
        end
        [~, ~, ext] = fileparts(f);
        ext = lower(ext);
        if files(j).bytes == 0
            problems(end + 1, :) = {rel, 'empty file'}; %#ok<AGROW>
            continue
        end
        if any(strcmp(ext, imageExt)) && ~mimo.report.is_image(f)
            problems(end + 1, :) = {rel, 'not a readable image'}; %#ok<AGROW>
        end
        if any(strcmp(ext, textExt))
            txt = fileread(f);
            for p = 1:size(patterns, 1)
                if ~isempty(regexp(txt, patterns{p, 1}, 'once'))
                    problems(end + 1, :) = {rel, patterns{p, 2}}; %#ok<AGROW>
                end
            end
        end
    end
end
problems = cell2table(problems, 'VariableNames', {'file', 'problem'});
problems = unique(problems, 'rows');
end

function rel = relative(f, root)
rel = strrep(f, [root, filesep], '');
rel = strrep(rel, '\', '/');
end
