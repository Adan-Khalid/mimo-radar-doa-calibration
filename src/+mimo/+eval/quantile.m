function q = quantile(x, p)
%QUANTILE  Sample quantiles by linear interpolation between order statistics.
%   q = mimo.eval.quantile(x, p) returns, for every probability in p (any shape, values in
%   [0, 1]), the quantile of all values of x, the same shape as p. With x sorted
%   ascending, x(1) <= ... <= x(n), the quantile p sits at the position h = (n - 1) p
%   counted from 0, between x(floor(h) + 1) and the next value, with weight
%   g = h - floor(h) on the next value (definition 7 of Hyndman and Fan 1996, the one
%   where p = 0 and p = 1 give the minimum and the maximum). For g >= 0.5 the value is
%   formed from the upper neighbour, b - (b - a)(1 - g), otherwise a + (b - a) g, which
%   keeps the result exact at both neighbours. A NaN in x, or an empty x, gives NaN.
%   Theory: docs/01_theory.md, section 1.10.
arguments
    x double
    p double {mustBeInRange(p, 0, 1)}
end
x = sort(x(:));
n = numel(x);
q = nan(size(p));
if n == 0 || any(isnan(x))
    return
end
h = (n - 1) * p;
below = floor(h);
g = h - below;
% At (or, by rounding, past) the last position both neighbours are the last value.
last = h >= n - 1;
below(last) = n - 1;
g(last) = 0;
above = min(below + 1, n - 1);
a = reshape(x(below + 1), size(p));
b = reshape(x(above + 1), size(p));
d = b - a;
q = a + d .* g;
fromUpper = g >= 0.5;
q(fromUpper) = b(fromUpper) - d(fromUpper) .* (1 - g(fromUpper));
end
