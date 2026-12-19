function ang = find_peaks(grid, spectrum, k, opts)
%FIND_PEAKS  Angles of the k largest local maxima of a spectrum on a grid.
%   ang = mimo.doa.find_peaks(grid, spectrum, k) takes the local maxima of spectrum on the
%   uniform grid (radians; see mimo.doa.local_maxima), keeps the k largest and refines
%   each one by the vertex of a parabola through the three grid values in dB
%   (mimo.doa.parabolic). It returns the angles as a sorted row; fewer than k angles when
%   the spectrum has fewer local maxima.
%   ang = mimo.doa.find_peaks(grid, spectrum, k, 'refine', f), with f a vectorised handle
%   theta -> spectrum values (the method's own spectrum), refines each peak instead by
%   maximising f over a continuous angle within one grid step on either side (inside the
%   grid), with fminbnd and a tolerance of 1e-10 rad. One peak finder serves every grid
%   method, so differences between methods come from their spectra.
%   Theory: docs/01_theory.md, section 1.5.
arguments
    grid double
    spectrum double
    k (1, 1) double {mustBeInteger, mustBeNonnegative}
    opts.refine = []
end
grid = grid(:).';
p = double(spectrum(:).');
idx = mimo.doa.local_maxima(p);
if isempty(idx)
    ang = zeros(1, 0);
    return
end
% Largest first; among equal values the earlier index comes first.
[~, order] = sort(p(idx), 'descend');
top = idx(order(1:min(k, numel(order))));
step = grid(2) - grid(1);
ang = zeros(1, numel(top));
f = opts.refine;
if isempty(f)
    pDb = 10 * log10(max(p, 1e-300, 'includenan'));
    for j = 1:numel(top)
        ang(j) = mimo.doa.parabolic(grid, pDb, top(j));
    end
else
    searchOpts = optimset('TolX', 1e-10, 'Display', 'off');
    for j = 1:numel(top)
        i = top(j);
        lo = max(grid(i) - step, grid(1));
        hi = min(grid(i) + step, grid(end));
        ang(j) = fminbnd(@(t) -f(t), lo, hi, searchOpts);
    end
end
ang = sort(ang);
end
