function [mask, threshold, noise] = os_cfar_2d(power, opts)
%OS_CFAR_2D  Ordered-statistic CFAR on a range x Doppler power map.
%   [mask, threshold, noise] = mimo.frontend.os_cfar_2d(power) compares every cell of power
%   (range bins x Doppler bins) with alpha times the rank-th smallest of its N training
%   cells: the cells of the (2 (guard + train) + 1)-wide window around it, without the
%   (2 guard + 1)-wide guard block in its middle. At the edges the range axis is mirrored
%   about the edge cells and the Doppler axis wraps around (mimo.frontend.pad_index).
%   One strong neighbour sits at the top of the sorted training cells and barely moves the
%   rank-th value, so a weak target next to a strong one keeps its threshold.
%   Options (name-value):
%     'guard'         [range Doppler] guard half-widths (default [2 2])
%     'train'         [range Doppler] training half-widths beyond the guard (default [8 4])
%     'pfa'           design false-alarm probability (default 1e-4)
%     'nChannels'     K, the number of channels summed in power (default 1)
%     'rankFraction'  rank = rankFraction N, rounded half to even, kept in 1..N (default 0.75)
%     'candidates'    logical map: the order statistic (the slow part) is computed only
%                     there; other cells get an infinite threshold and a NaN noise level.
%                     [] (default) computes it everywhere. The local maxima
%                     (mimo.frontend.local_maxima) give the same points after peak grouping.
%   Outputs:
%     mask       power > threshold
%     threshold  alpha times the order statistic, alpha from mimo.frontend.os_cfar_alpha
%     noise      the order statistic scaled to the mean of Gamma(K) noise,
%                K / F_K^-1(rank / (N + 1)), where rank / (N + 1) is the mean of the
%                Beta(rank, N - rank + 1) order statistic of N uniform values (for the SNR)
%   Theory: docs/01_theory.md, section 1.1.
arguments
    power double
    opts.guard double = [2 2]
    opts.train double = [8 4]
    opts.pfa (1, 1) double = 1e-4
    opts.nChannels (1, 1) double = 1
    opts.rankFraction (1, 1) double = 0.75
    opts.candidates = []
end
guard = opts.guard;
train = opts.train;
a = guard(1) + train(1);
b = guard(2) + train(2);
[nR, nD] = size(power);
P = power(mimo.frontend.pad_index(nR, a, 'mirror'), mimo.frontend.pad_index(nD, b, 'wrap'));

ring = true(2 * a + 1, 2 * b + 1);
ring(a - guard(1) + 1:a + guard(1) + 1, b - guard(2) + 1:b + guard(2) + 1) = false;
n = nnz(ring);
osRank = max(1, min(n, mimo.frontend.round_half_even(opts.rankFraction * n)));
alpha = mimo.frontend.os_cfar_alpha(n, osRank, opts.pfa, 'nChannels', opts.nChannels);
toMean = opts.nChannels / gammaincinv(osRank / (n + 1), opts.nChannels);

if isempty(opts.candidates)
    cells = (1:nR * nD).';
else
    cells = find(opts.candidates);
end
threshold = inf(nR, nD);
noise = nan(nR, nD);
% The window of cell (i, j) starts at (i, j) of the extended map P; its training cells are
% fixed offsets from there, so the values of many cells are gathered in one indexing step.
[wr, wd] = find(ring);
nP = size(P, 1);
offsets = (wr.' - 1) + (wd.' - 1) * nP;
[ci, cj] = ind2sub([nR, nD], cells);
first = ci + (cj - 1) * nP;
chunk = 4096;
for s = 1:chunk:numel(cells)
    k = s:min(s + chunk - 1, numel(cells));
    vals = sort(P(first(k) + offsets), 2);
    orderStat = vals(:, osRank);
    threshold(cells(k)) = alpha * orderStat;
    noise(cells(k)) = orderStat * toMean;
end
mask = power > threshold;
end
