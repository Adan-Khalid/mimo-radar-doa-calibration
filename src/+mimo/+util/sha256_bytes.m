function h = sha256_bytes(bytes)
%SHA256_BYTES  SHA-256 of a uint8 vector, as 64 lowercase hex characters.
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(uint8(bytes(:)), 'int8'));
d = typecast(md.digest(), 'uint8');
h = lower(reshape(dec2hex(d, 2).', 1, []));
end
