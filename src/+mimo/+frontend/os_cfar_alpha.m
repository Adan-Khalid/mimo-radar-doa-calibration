function alpha = os_cfar_alpha(nTrain, osRank, pfa, opts)
%OS_CFAR_ALPHA  Threshold factor of OS-CFAR for a design false-alarm probability.
%   alpha = mimo.frontend.os_cfar_alpha(nTrain, osRank, pfa) solves
%   mimo.frontend.os_pfa(alpha, nTrain, osRank) = pfa for alpha in [1e-4, 1e4], with fzero
%   on the logarithm of the false-alarm probability.
%   alpha = mimo.frontend.os_cfar_alpha(..., 'nChannels', K) for the sum of K channels.
%   Results are kept for the session, so a frame loop solves each setting once.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    nTrain (1, 1) double
    osRank (1, 1) double
    pfa (1, 1) double
    opts.nChannels (1, 1) double = 1
end
persistent cache
if isempty(cache)
    cache = containers.Map('KeyType', 'char', 'ValueType', 'double');
end
key = sprintf('%.17g_%.17g_%.17g_%.17g', nTrain, osRank, pfa, opts.nChannels);
if isKey(cache, key)
    alpha = cache(key);
    return
end
k = opts.nChannels;
g = @(a) log(max(mimo.frontend.os_pfa(a, nTrain, osRank, 'nChannels', k), 1e-300)) - log(pfa);
alpha = fzero(g, [1e-4, 1e4], optimset('TolX', 1e-10));
cache(key) = alpha;
end
