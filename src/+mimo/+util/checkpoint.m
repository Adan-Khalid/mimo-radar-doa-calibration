function checkpoint(relPaths)
%CHECKPOINT  Copy finished result files to the checkpoint folder, if one is set.
%   mimo.util.checkpoint(relPaths) copies each file (paths relative to the repository,
%   char or cell) to the same relative path under the checkpoint folder that run_all set
%   for this run, so that results survive the end of a MATLAB Online session. It does
%   nothing when no checkpoint folder is set. Each file is copied under a temporary name
%   and then renamed, so the checkpoint never holds a half-written file. Only small,
%   finished files belong there: tables, markers, caches of extracted snapshots.
folder = getappdata(0, 'mimo_checkpoint');
if isempty(folder)
    return
end
root = mimo.util.repo_root();
relPaths = cellstr(relPaths);
for i = 1:numel(relPaths)
    src = fullfile(root, relPaths{i});
    if ~isfile(src)
        continue
    end
    dst = fullfile(folder, relPaths{i});
    if ~isfolder(fileparts(dst))
        mkdir(fileparts(dst));
    end
    tmp = [dst, '.part'];
    copyfile(src, tmp, 'f');
    movefile(tmp, dst, 'f');
end
end
