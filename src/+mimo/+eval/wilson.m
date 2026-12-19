function [lo, hi] = wilson(k, n, opts)
%WILSON  Wilson score interval for a probability estimated as k / n.
%   [lo, hi] = mimo.eval.wilson(k, n) returns the interval
%       (p + z^2 / (2n) -+ z sqrt(p (1 - p) / n + z^2 / (4 n^2))) / (1 + z^2 / n),
%   p = k / n, z = 1.96 (95 %). It stays inside [0, 1] near 0 and 1. k and n may be
%   arrays of compatible sizes; n = 0 gives NaN.
%   [lo, hi] = mimo.eval.wilson(k, n, 'z', z) sets z.
%   Theory: docs/01_theory.md, section 1.10.
arguments
    k double
    n double
    opts.z (1, 1) double = 1.96
end
z = opts.z;
p = k ./ n;
den = 1 + z^2 ./ n;
centre = (p + z^2 ./ (2 * n)) ./ den;
half = z * sqrt(p .* (1 - p) ./ n + z^2 ./ (4 * n.^2)) ./ den;
lo = centre - half;
hi = centre + half;
none = false(size(lo)) | (n == 0);
lo(none) = NaN;
hi(none) = NaN;
end
