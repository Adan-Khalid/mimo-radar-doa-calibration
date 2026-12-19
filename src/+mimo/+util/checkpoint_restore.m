function n = checkpoint_restore(folder)
%CHECKPOINT_RESTORE  Copy files from a checkpoint folder back into the repository.
%   n = mimo.util.checkpoint_restore(folder) copies every file under folder to the same
%   relative path in the repository when the repository does not have it yet, and returns
%   how many it copied. With a fresh copy of the code in a new session this brings back
%   the finished steps (their outputs and markers), so run_all continues where it stopped.
%   Zipped results at the top of the folder and unfinished copies (*.part) are left out.
n = 0;
if isempty(folder) || ~isfolder(folder)
    return
end
root = mimo.util.repo_root();
files = dir(fullfile(folder, '**', '*'));
files = files(~[files.isdir]);
for i = 1:numel(files)
    src = fullfile(files(i).folder, files(i).name);
    rel = src(numel(folder) + 2:end);
    if endsWith(rel, '.part') || (~contains(rel, {'/', '\'}) && endsWith(rel, {'.zip', '.tar.gz'}))
        continue
    end
    dst = fullfile(root, rel);
    if isfile(dst)
        continue
    end
    if ~isfolder(fileparts(dst))
        mkdir(fileparts(dst));
    end
    copyfile(src, dst, 'f');
    n = n + 1;
end
end
