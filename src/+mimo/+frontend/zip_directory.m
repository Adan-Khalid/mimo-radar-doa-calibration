function D = zip_directory(tail, archiveBytes)
%ZIP_DIRECTORY  Read the list of members from the last bytes of a zip archive.
%   D = mimo.frontend.zip_directory(tail, archiveBytes) takes the last numel(tail) bytes of
%   an archive of archiveBytes bytes (uint8) and returns a struct:
%     names       member names (a cell column); folders end with '/'
%     offset      position of each member in the archive, from 0
%     compressed  size of each member inside the archive, bytes
%     size        size of each member unpacked, bytes
%     headers     46-by-n uint8, the fixed part of each member's directory entry
%     start       position of the directory itself (every member lies before it)
%   The zip format puts this directory at the end, so the last few megabytes of a large
%   archive tell where every member is, and mimo.frontend.fetch_member can download only
%   the members that are needed. Archives over 4 GB keep their large positions in zip64
%   records, which are read too.
%   Errors with mimo:frontend:zipDirectory when tail is not the end of a zip archive or
%   does not reach back to the start of the directory.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    tail (1, :) uint8
    archiveBytes (1, 1) double
end
marked = 4294967295;  % the value that says "too large for this field, see zip64"
base = archiveBytes - numel(tail);
last = strfind(char(tail), char([80, 75, 5, 6]));
if isempty(last) || last(end) + 21 > numel(tail)
    error('mimo:frontend:zipDirectory', 'this is not the end of a zip archive');
end
last = last(end);
count = number(tail, last + 10, 2);
start = number(tail, last + 16, 4);
if count == 65535 || start == marked
    % A locator just before the end record points to the zip64 record.
    locator = last - 20;
    if locator < 1 || ~isequal(tail(locator:locator + 3), uint8([80, 75, 6, 7]))
        error('mimo:frontend:zipDirectory', 'the zip64 records are missing');
    end
    record = number(tail, locator + 8, 8) - base + 1;
    if record < 1 || ~isequal(tail(record:record + 3), uint8([80, 75, 6, 6]))
        error('mimo:frontend:zipDirectory', 'the zip64 record is not in the bytes given');
    end
    count = number(tail, record + 32, 8);
    start = number(tail, record + 48, 8);
end
at = start - base + 1;
if at < 1
    error('mimo:frontend:zipDirectory', ['the directory starts %d bytes before the bytes ', ...
        'given'], 1 - at);
end
D = struct('names', {cell(count, 1)}, 'offset', zeros(count, 1), 'compressed', ...
    zeros(count, 1), 'size', zeros(count, 1), 'headers', zeros(46, count, 'uint8'), ...
    'start', start);
for i = 1:count
    if ~isequal(tail(at:at + 3), uint8([80, 75, 1, 2]))
        error('mimo:frontend:zipDirectory', 'entry %d of %d is damaged', i, count);
    end
    lengths = double(typecast(tail(at + 28:at + 33), 'uint16'));  % name, extra, comment
    D.headers(:, i) = tail(at:at + 45);
    D.names{i} = char(tail(at + 46:at + 45 + lengths(1)));
    sizes = double(typecast(tail(at + 20:at + 27), 'uint32'));
    values = [sizes(2), sizes(1), number(tail, at + 42, 4)];  % unpacked, packed, position
    if any(values == marked)
        first = at + 46 + lengths(1);
        values = large_values(values, marked, tail(first:first + lengths(2) - 1));
    end
    D.size(i) = values(1);
    D.compressed(i) = values(2);
    D.offset(i) = values(3);
    at = at + 46 + sum(lengths);
end
end

function values = large_values(values, marked, extra)
% The 8-byte values of the zip64 extra field, which holds only the marked ones, in order.
at = 1;
while at + 3 <= numel(extra)
    if number(extra, at, 2) == 1
        at = at + 4;
        for k = find(values == marked)
            values(k) = number(extra, at, 8);
            at = at + 8;
        end
        return
    end
    at = at + 4 + number(extra, at + 2, 2);
end
error('mimo:frontend:zipDirectory', 'a zip64 entry has no zip64 field');
end

function v = number(bytes, at, width)
% An unsigned number of width bytes, lowest byte first, as a double.
v = double(bytes(at:at + width - 1)) * (256.^(0:width - 1)).';
end
