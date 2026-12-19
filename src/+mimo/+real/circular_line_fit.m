function fit = circular_line_fit(psi, v, opts)
%CIRCULAR_LINE_FIT  Fit psi = c + s v (mod 2 pi) by maximising the mean resultant length.
%   fit = mimo.real.circular_line_fit(psi, v) for angles psi (radians) and values v of the
%   same length (for example the block phase against the labelled radial speed). For every
%   slope s of a grid, the residual angles psi - s v have a mean resultant length
%   (mimo.real.resultant); the slope with the largest one wins, and the intercept c is the
%   mean direction of its residuals (circular regression). Returns a struct:
%     slope, intercept, resultant      at the best slope
%     resultantAtZeroSlope             at the grid slope nearest zero (no motion phase)
%   Option 'slopes' (default -0.5 to 0.5 in steps of 0.0005, 2001 values).
%   Theory: docs/01_theory.md, section 1.16.
arguments
    psi double
    v double
    opts.slopes double = []
end
slopes = opts.slopes(:);
if isempty(slopes)
    slopes = (-1000:1000).' / 2000;
end
psi = psi(:).';
v = v(:).';
R = zeros(numel(slopes), 1);
chunk = 256;
for s = 1:chunk:numel(slopes)
    k = s:min(s + chunk - 1, numel(slopes));
    R(k) = abs(mean(exp(1j * (psi - slopes(k) .* v)), 2));
end
[best, i] = max(R);
[~, zero] = min(abs(slopes));
fit = struct('slope', slopes(i), 'intercept', angle(mean(exp(1j * (psi - slopes(i) * v)))), ...
    'resultant', best, 'resultantAtZeroSlope', R(zero));
end
