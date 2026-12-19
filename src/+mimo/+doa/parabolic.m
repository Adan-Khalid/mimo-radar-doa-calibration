function t = parabolic(grid, pDb, i)
%PARABOLIC  Vertex of the parabola through three neighbouring grid values.
%   t = mimo.doa.parabolic(grid, pDb, i) fits a parabola through the values pDb (dB) at
%   grid points i - 1, i and i + 1 (i 1-based, uniform grid) and returns the angle of its
%   vertex. The shift from grid(i) is limited to half a grid step, and it is zero when the
%   three values do not bend down. At either end of the grid it returns grid(i).
%   Theory: docs/01_theory.md, section 1.5.
n = numel(grid);
if i <= 1 || i >= n
    t = grid(i);
    return
end
a = pDb(i - 1);
b = pDb(i);
c = pDb(i + 1);
denom = a - 2 * b + c;
if denom < 0
    off = 0.5 * (a - c) / denom;
else
    off = 0;
end
t = grid(i) + min(max(off, -0.5), 0.5) * (grid(2) - grid(1));
end
