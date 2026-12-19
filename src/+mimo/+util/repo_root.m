function root = repo_root()
%REPO_ROOT  Folder of this repository (the one that holds src/ and configs/).
here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(fileparts(here)));
end
