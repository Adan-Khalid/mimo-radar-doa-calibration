function file = out_file(outRoot, folder, name)
%OUT_FILE  Path of a report file under outRoot/folder, creating the folder if needed.
file = fullfile(outRoot, folder, name);
if ~isfolder(fullfile(outRoot, folder))
    mkdir(fullfile(outRoot, folder));
end
end
