function [len, direction] = resultant(psi)
%RESULTANT  Mean resultant length and mean direction of angles.
%   [len, direction] = mimo.real.resultant(psi) with m = mean(exp(j psi)): len = |m| (1 for
%   equal angles, near 0 for angles spread around the circle) and direction = angle(m),
%   in radians.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    psi double
end
m = mean(exp(1j * psi(:)));
len = abs(m);
direction = angle(m);
end
