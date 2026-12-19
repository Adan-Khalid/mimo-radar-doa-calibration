function s = read_json(file)
%READ_JSON  Decode a JSON file into MATLAB values (jsondecode).
%   Keys that are not valid MATLAB names are changed by jsondecode, for example _about
%   becomes x_about. JSON null becomes [].
if ~isfile(file)
    error('mimo:util:noFile', 'file not found: %s', file);
end
s = jsondecode(fileread(file));
end
