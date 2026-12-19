function pfa = os_pfa(alpha, nTrain, osRank, opts)
%OS_PFA  False-alarm probability of OS-CFAR with threshold alpha times the rank-th smallest cell.
%   pfa = mimo.frontend.os_pfa(alpha, nTrain, osRank) for noise that is exponential in
%   every cell; pfa = mimo.frontend.os_pfa(..., 'nChannels', K) for a non-coherent sum of K
%   channels, whose noise follows a Gamma(K) distribution F_K.
%   The rank-th smallest of N uniform values U follows Beta(rank, N - rank + 1). The
%   training value is y = F_K^-1(U), and a noise-only cell under test exceeds alpha y with
%   probability Q(K, alpha y), the regularised upper incomplete gamma function. So
%       pfa = integral over u in (0, 1) of Beta(u; rank, N - rank + 1) Q(K, alpha F_K^-1(u)).
%   Base MATLAB: the Beta density is written out with gammaln, F_K^-1 is gammaincinv(u, K)
%   and Q is gammainc(x, K, 'upper'). The integral is split at the mode of the Beta density.
%   For K = 1 the closed form is mimo.frontend.os_pfa_exponential.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    alpha (1, 1) double
    nTrain (1, 1) double
    osRank (1, 1) double
    opts.nChannels (1, 1) double = 1
end
a = osRank;
b = nTrain - osRank + 1;
k = opts.nChannels;
logB = gammaln(a) + gammaln(b) - gammaln(a + b);
f = @(u) beta_density(u, a, b, logB) .* gammainc(alpha * gammaincinv(u, k), k, 'upper');
uMode = 0.5;
if a + b > 2
    uMode = (a - 1) / (a + b - 2);
end
if uMode > 0 && uMode < 1
    pfa = integral(f, 0, 1, 'Waypoints', uMode, 'RelTol', 1e-7, 'AbsTol', 1e-20);
else
    pfa = integral(f, 0, 1, 'RelTol', 1e-7, 'AbsTol', 1e-20);
end
end

function p = beta_density(u, a, b, logB)
% Beta(a, b) density in logarithms, so large a and b do not overflow. An exponent of zero
% (a or b equal to 1) is left out, so u = 0 or 1 stays finite.
logP = -logB * ones(size(u));
if a ~= 1
    logP = logP + (a - 1) * log(u);
end
if b ~= 1
    logP = logP + (b - 1) * log1p(-u);
end
p = exp(logP);
end
