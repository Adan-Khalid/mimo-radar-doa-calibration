function h = sha256_file(file)
%SHA256_FILE  SHA-256 of a file's bytes, as 64 lowercase hex characters.
fid = fopen(file, 'r');
if fid < 0
    error('mimo:util:noFile', 'cannot open %s', file);
end
cleanup = onCleanup(@() fclose(fid));
bytes = fread(fid, inf, '*uint8');
h = mimo.util.sha256_bytes(bytes);
end
