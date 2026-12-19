function write_json(value, file)
%WRITE_JSON  Write a MATLAB value as indented JSON (jsonencode), creating the folder.
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
fid = fopen(file, 'w', 'n', 'UTF-8');
if fid < 0
    error('mimo:report:write', 'cannot write %s', file);
end
closer = onCleanup(@() fclose(fid));
fprintf(fid, '%s\n', jsonencode(value, 'PrettyPrint', true));
delete(closer);
end
