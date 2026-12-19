function [chain, frozen] = real_frozen_chain(file, choices)
%REAL_FROZEN_CHAIN  The frozen calibration chain, after checking its hash and the choices.
%   [chain, frozen] = real_frozen_chain(file, choices) reads frozen_chain.json (written by
%   studies/real_calibration.m), checks that mimo.real.settings_hash of its settings is
%   the SHA-256 stored with them (so the file was not changed after it was frozen) and
%   that the chain, array and estimator settings are those of choices (configs/
%   frozen_choices.json, read with mimo.util.config). chain is the struct of
%   mimo.real.make_chain; frozen is the file's content (settings, sha256).
arguments
    file (1, :) char
    choices struct
end
if ~isfile(file)
    error('real_frozen_chain:noFile', 'the frozen chain is missing (real/frozen_chain.json)');
end
frozen = mimo.util.read_json(file);
if ~all(isfield(frozen, {'settings', 'sha256'}))
    error('real_frozen_chain:badFile', 'frozen_chain.json must hold settings and sha256');
end
if ~strcmp(mimo.real.settings_hash(frozen.settings), frozen.sha256)
    error('real_frozen_chain:changed', 'frozen_chain.json was changed after it was frozen');
end
s = frozen.settings;
c = s.chain;
want = choices.chain;
same = strcmp(c.name, want.name) && logical(c.tdm) == logical(want.tdm) && ...
    c.tdm_sign == want.tdm_sign && c.angle_scale == want.angle_scale && ...
    strcmp(s.array, choices.array) && s.estimators.music_L == choices.estimators.music_L && ...
    s.estimators.esprit_L == choices.estimators.esprit_L && ...
    strcmp(s.estimators.sbl_noise, choices.estimators.sbl_noise);
if ~same
    error('real_frozen_chain:choices', ...
        'frozen_chain.json does not match configs/frozen_choices.json');
end
chain = mimo.real.make_chain(c.name, 'tdm', logical(c.tdm), 'tdmSign', c.tdm_sign, ...
    'gainsRe', c.gains_re, 'gainsIm', c.gains_im, 'angleScale', c.angle_scale);
end
