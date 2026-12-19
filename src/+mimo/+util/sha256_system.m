function h = sha256_system(file)
%SHA256_SYSTEM  SHA-256 of a file with the operating system's tool, as 64 lowercase hex
%   characters: sha256sum on Linux (with MATLAB's library path removed, as for curl and
%   unzip), shasum on macOS, certutil on Windows. Used when MATLAB runs without Java.
if ispc
    cmd = sprintf('certutil -hashfile "%s" SHA256', file);
else
    quoted = ['''', strrep(file, '''', '''\'''''), ''''];
    if ismac
        cmd = ['shasum -a 256 ', quoted];
    else
        cmd = ['env -u LD_LIBRARY_PATH sha256sum ', quoted];
    end
end
[status, out] = system(cmd);
lines = strsplit(lower(out), newline);
h = '';
for i = 1:numel(lines)
    line = strtrim(lines{i});
    % certutil on older Windows prints the digest in pairs separated by spaces.
    if ~isempty(regexp(line, '^([0-9a-f]{2} ){31}[0-9a-f]{2}$', 'once'))
        line = strrep(line, ' ', '');
    end
    tok = regexp(line, '^[0-9a-f]{64}', 'match', 'once');
    if ~isempty(tok)
        h = tok;
        break
    end
end
if status ~= 0 || isempty(h)
    error('mimo:util:sha256', 'could not hash %s with the system tool: %s', file, ...
        strtrim(out));
end
end
