function rel = real_relative(file)
%REAL_RELATIVE  Path of a file relative to the repository, with forward slashes.
%   rel = real_relative(file) is the part of the absolute path file after the repository
%   root (mimo.util.repo_root), for example 'reports/real/test_scored.json', or '' when
%   file lies outside the repository. mimo.util.checkpoint takes such paths.
arguments
    file (1, :) char
end
root = [strrep(mimo.util.repo_root(), '\', '/'), '/'];
file = strrep(file, '\', '/');
rel = '';
if startsWith(file, root)
    rel = file(numel(root) + 1:end);
end
end
