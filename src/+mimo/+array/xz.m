function [x, z] = xz(positions)
%XZ  Horizontal and vertical positions as columns.
%   [x, z] = mimo.array.xz(positions) accepts M x 2 positions [x z], or a column (or a
%   row longer than 2) of x positions with z = 0. A 1 x 2 row is one antenna [x z].
p = double(positions);
if isvector(p) && size(p, 2) ~= 2
    x = p(:);
    z = zeros(size(x));
else
    x = p(:, 1);
    z = p(:, 2);
end
end
