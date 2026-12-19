function lm = local_maxima(power)
%LOCAL_MAXIMA  Cells that are the largest of their 3 x 3 neighbourhood.
%   lm = mimo.frontend.local_maxima(power) for a range x Doppler map: lm(i, j) is true when
%   power(i, j) >= every neighbour (ties count as maxima). The Doppler axis wraps around;
%   the range axis is mirrored about the edge cells, so an edge cell is compared with its
%   one inner neighbour row only (mimo.frontend.pad_index).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    power double
end
[nR, nD] = size(power);
P = power(mimo.frontend.pad_index(nR, 1, 'mirror'), mimo.frontend.pad_index(nD, 1, 'wrap'));
m = -inf(nR, nD);
for dr = 0:2
    for dd = 0:2
        m = max(m, P(1 + dr:nR + dr, 1 + dd:nD + dd));
    end
end
lm = power >= m;
end
