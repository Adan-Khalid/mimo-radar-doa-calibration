function off = parabolic_offset(left, centre, right)
%PARABOLIC_OFFSET  Peak offset in bins (-0.5 to 0.5) of a parabola through three values.
%   off = mimo.frontend.parabolic_offset(left, centre, right), arrays of one size (values
%   in dB). For a peak at the centre bin, the top of the parabola through the three points
%   lies 0.5 (left - right) / (left - 2 centre + right) bins from it. Where the curvature is
%   not negative (no peak) the offset is 0; the offset is clipped to +-0.5 bins.
%   Theory: docs/01_theory.md, section 1.1.
denom = left - 2 * centre + right;
off = zeros(size(denom));
ok = denom < 0;
off(ok) = 0.5 * (left(ok) - right(ok)) ./ denom(ok);
off(isnan(off)) = 0;
off = min(max(off, -0.5), 0.5);
end
