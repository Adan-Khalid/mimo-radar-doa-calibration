function fetch_member(D, url, folder, file)
%FETCH_MEMBER  Download one folder of a remote zip archive as a small zip file.
%   mimo.frontend.fetch_member(D, url, folder, file) takes the directory D of an archive
%   (mimo.frontend.zip_directory), its url and a folder inside it, such as
%   'Automotive/2019_04_09_bms1000/radar_raw_frame/'. It downloads the bytes from the
%   first to the last file of that folder in one request (mimo.frontend.fetch_range) and
%   adds a directory of these files, with positions counted from the start of the new
%   file. The result is an ordinary zip file. The files keep their names and checksums,
%   so unpacking it checks everything that was downloaded.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    D (1, 1) struct
    url (1, :) char
    folder (1, :) char
    file (1, :) char
end
wanted = find(startsWith(D.names, folder) & ~endsWith(D.names, '/'));
if isempty(wanted)
    error('mimo:frontend:noMember', 'the archive has no files in %s', folder);
end
first = min(D.offset(wanted));
last = min([D.offset(D.offset > max(D.offset(wanted))); D.start]) - 1;
bytes = last - first + 1;
if numel(wanted) >= 65535 || bytes >= 4294967295
    error('mimo:frontend:tooLarge', '%s is too large for a plain zip file', folder);
end
mimo.frontend.fetch_range(url, first, last, file);

H = D.headers(:, wanted);
H(21:24, :) = as_bytes(D.compressed(wanted), 'uint32');
H(25:28, :) = as_bytes(D.size(wanted), 'uint32');
H(31:34, :) = 0;  % no extra field, no comment
H(43:46, :) = as_bytes(D.offset(wanted) - first, 'uint32');
entries = cell(1, numel(wanted));
for i = 1:numel(wanted)
    entries{i} = [H(:, i).', uint8(D.names{wanted(i)})];
end
entries = [entries{:}];
n = as_bytes(numel(wanted), 'uint16').';
ending = [uint8([80, 75, 5, 6, 0, 0, 0, 0]), n, n, as_bytes(numel(entries), 'uint32').', ...
    as_bytes(bytes, 'uint32').', uint8([0, 0])];
fid = fopen(file, 'a');
cleaner = onCleanup(@() fclose(fid));
fwrite(fid, [entries, ending], 'uint8');
end

function b = as_bytes(values, type)
% The bytes of each value, one column per value, lowest byte first.
b = reshape(typecast(cast(values(:).', type), 'uint8'), [], numel(values));
end
