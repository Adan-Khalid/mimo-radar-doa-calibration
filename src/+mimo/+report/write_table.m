function write_table(T, file)
%WRITE_TABLE  Write a report table as CSV, creating the folder if needed.
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
writetable(T, file);
end
