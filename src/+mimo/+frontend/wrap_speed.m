function dv = wrap_speed(dv, vMax)
%WRAP_SPEED  Speed difference folded into [-vMax, vMax): the Doppler FFT cannot tell these apart.
%   dv = mimo.frontend.wrap_speed(dv, vMax) = mod(dv + vMax, 2 vMax) - vMax. vMax = Inf
%   means no folding (dv is returned unchanged).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    dv double
    vMax (1, 1) double
end
if isfinite(vMax)
    dv = mod(dv + vMax, 2 * vMax) - vMax;
end
end
