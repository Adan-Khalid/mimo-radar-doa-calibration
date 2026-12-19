function h = settings_hash(settings)
%SETTINGS_HASH  SHA-256 of a settings value in canonical JSON, as 64 lowercase hex characters.
%   h = mimo.real.settings_hash(settings) is
%   mimo.util.sha256_text(mimo.real.canonical_json(settings)): the keys are sorted and the
%   numbers written in one fixed form, so the hash depends only on the values, not on the
%   order of the fields, and a frozen settings file read back with jsondecode hashes the
%   same. Any change of a value changes the hash.
%   Theory: docs/01_theory.md, section 1.16.
h = mimo.util.sha256_text(mimo.real.canonical_json(settings));
end
