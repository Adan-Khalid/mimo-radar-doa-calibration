function r = round_half_even(x)
%ROUND_HALF_EVEN  Round to the nearest integer, exact halves to the even neighbour.
%   r = mimo.frontend.round_half_even(x) differs from round only at exact halves:
%   2.5 -> 2, 3.5 -> 4, -2.5 -> -2. The rank of the OS-CFAR order statistic and the label
%   identifiers are rounded this way.
r = round(x);
tie = abs(x - fix(x)) == 0.5;
r(tie) = 2 * round(x(tie) / 2);
end
