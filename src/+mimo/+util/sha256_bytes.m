function h = sha256_bytes(bytes)
%SHA256_BYTES  SHA-256 of a uint8 vector, as 64 lowercase hex characters.
%   Uses Java's MessageDigest when MATLAB runs with Java; otherwise writes the bytes to a
%   temporary file and hashes it with the system tool (mimo.util.sha256_system).
if usejava('jvm')
    md = java.security.MessageDigest.getInstance('SHA-256');
    % Java refuses an empty array as the byte[] argument; no bytes means no update.
    if ~isempty(bytes)
        md.update(typecast(uint8(bytes(:)), 'int8'));
    end
    d = typecast(md.digest(), 'uint8');
    h = lower(reshape(dec2hex(d, 2).', 1, []));
    return
end
tmp = [tempname, '.bin'];
fid = fopen(tmp, 'w');
if fid < 0
    error('mimo:util:noFile', 'cannot write %s', tmp);
end
fwrite(fid, uint8(bytes(:)), 'uint8');
fclose(fid);
cleanup = onCleanup(@() delete(tmp));
h = mimo.util.sha256_system(tmp);
end
