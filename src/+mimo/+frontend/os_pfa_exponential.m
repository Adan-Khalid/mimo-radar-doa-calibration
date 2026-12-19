function pfa = os_pfa_exponential(alpha, nTrain, osRank)
%OS_PFA_EXPONENTIAL  OS-CFAR false-alarm probability in closed form for one channel.
%   pfa = mimo.frontend.os_pfa_exponential(alpha, nTrain, osRank) for exponential noise
%   (K = 1): the product over i = 0, ..., rank - 1 of (N - i) / (N - i + alpha), computed in
%   logarithms (Rohling, 1983).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    alpha (1, 1) double
    nTrain (1, 1) double
    osRank (1, 1) double
end
i = 0:osRank - 1;
pfa = exp(sum(log(nTrain - i) - log(nTrain - i + alpha)));
end
