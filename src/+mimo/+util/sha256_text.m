function h = sha256_text(txt)
%SHA256_TEXT  SHA-256 of a text's UTF-8 bytes, as 64 lowercase hex characters.
h = mimo.util.sha256_bytes(unicode2native(char(txt), 'UTF-8'));
end
