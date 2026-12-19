function theta = scale_angles(theta, s)
%SCALE_ANGLES  Undo an angle scale: theta -> asin(sin(theta) / s), clipped to +-90 degrees.
%   theta = mimo.real.scale_angles(theta, s) inverts sin(estimate) = s sin(true). s = 1
%   returns theta unchanged.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    theta double
    s (1, 1) double
end
if s == 1
    return
end
u = sin(theta) / s;
u(u > 1) = 1;
u(u < -1) = -1;
theta = asin(u);
end
