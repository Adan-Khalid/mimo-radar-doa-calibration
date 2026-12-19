function file = real_scored_marker(outRoot)
%REAL_SCORED_MARKER  The marker of the scored test days, test_scored.json, if it exists.
%   file = real_scored_marker(outRoot) returns outRoot/real/test_scored.json when it
%   exists, else its copy in the checkpoint folder of the run (mimo.util.checkpoint) when
%   that exists, else ''. studies/real_evaluate.m writes the marker last when it scores
%   the test days; from then on the test days are not scored again and the frozen chain
%   does not change.
arguments
    outRoot (1, :) char
end
file = fullfile(outRoot, 'real', 'test_scored.json');
if isfile(file)
    return
end
ckpt = getappdata(0, 'mimo_checkpoint');
rel = real_relative(file);
if ~isempty(ckpt) && ~isempty(rel) && isfile(fullfile(ckpt, rel))
    file = fullfile(ckpt, rel);
    return
end
file = '';
end
