function g = grid_rad(opts)
%GRID_RAD  Uniform azimuth grid in radians, from -limitDeg to limitDeg degrees.
%   g = mimo.doa.grid_rad() is the row of azimuths -90, -89.9, ..., 90 degrees in radians.
%   g = mimo.doa.grid_rad('stepDeg', s, 'limitDeg', l) sets the step (0.1) and the limit
%   (90), both in degrees.
%   The points are start + i * d for i = 0, 1, ..., with start = -limitDeg and d the
%   first step as rounded in floating point, d = (start + s) - start, so a grid is the
%   same bit for bit wherever it is built. The end point is kept when the span is a whole
%   number of steps (a margin of 1e-9 degrees); for steps such as 0.1 the last point falls
%   about 1e-11 degrees short of the limit.
%   Theory: docs/01_theory.md, section 1.5.
arguments
    opts.stepDeg (1, 1) double {mustBePositive} = 0.1
    opts.limitDeg (1, 1) double = 90
end
start = -opts.limitDeg;
stop = opts.limitDeg + 1e-9;
n = ceil((stop - start) / opts.stepDeg);
d = (start + opts.stepDeg) - start;
deg = start + (0:n - 1) * d;
if n >= 2
    deg(2) = start + opts.stepDeg;
end
g = deg * (pi / 180);
end
