function k = frame_number(file)
%FRAME_NUMBER  Frame number of a frame file: the integer that is its name (000123.mat -> 123).
%   k = mimo.frontend.frame_number(file) accepts one path, or a cell array of paths, and
%   returns the numbers in an array of the same size.
if iscell(file)
    k = cellfun(@one_number, file);
else
    k = one_number(file);
end
end

function k = one_number(file)
[~, stem] = fileparts(char(file));
k = str2double(stem);
if ~isfinite(k) || k ~= fix(k)
    error('mimo:frontend:badFrameName', 'not a frame file name: %s', char(file));
end
end
