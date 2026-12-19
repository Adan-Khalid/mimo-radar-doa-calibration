function T = read_labels(file)
%READ_LABELS  Labelled objects of one frame: a table with columns uid, cls, px, py, wid, len.
%   T = mimo.frontend.read_labels(file) reads one text_labels CSV file (no header row, one
%   object per line: identifier, class code, px, py, width, length). A missing or empty
%   file means no labelled object and gives a table with these six columns and no rows.
%   Lines with fewer than six fields are skipped. Some files write whole numbers as 12.00,
%   so every field is read as a number and uid and cls are then rounded (halves to even).
%   px is lateral (positive towards +x), py is forward, wid and len the box size, in metres.
%   Class codes: 0 pedestrian, 1 undocumented, 2 car, 3 motorbike, 5 bus, 7 truck,
%   80 cyclist.
arguments
    file {mustBeTextScalar}
end
M = zeros(0, 6);
if isfile(file)
    lines = regexp(fileread(file), '\r\n|\n|\r', 'split');
    M = zeros(numel(lines), 6);
    keep = false(numel(lines), 1);
    for i = 1:numel(lines)
        fields = strsplit(lines{i}, ',', 'CollapseDelimiters', false);
        if numel(fields) >= 6
            M(i, :) = str2double(fields(1:6));
            keep(i) = true;
        end
    end
    M = M(keep, :);
end
M(:, 1:2) = mimo.frontend.round_half_even(M(:, 1:2));
T = array2table(M, 'VariableNames', {'uid', 'cls', 'px', 'py', 'wid', 'len'});
end
