function idx = pad_index(n, h, kind)
%PAD_INDEX  Indices that extend an axis of length n by h cells on each side.
%   idx = mimo.frontend.pad_index(n, h, 'mirror') reflects about the edge cells without
%   repeating them (period 2 (n - 1)), used on the range axis:
%       a b c d  ->  c b | a b c d | c b
%   idx = mimo.frontend.pad_index(n, h, 'wrap') repeats the axis, used on the Doppler axis,
%   which is periodic (+v_max meets -v_max):
%       a b c d  ->  c d | a b c d | a b
%   idx is a row of n + 2 h indices (1-based): x(idx) is the extended axis. h may exceed
%   n; an axis of length 1 is repeated.
arguments
    n (1, 1) double {mustBeInteger, mustBePositive}
    h (1, 1) double {mustBeInteger, mustBeNonnegative}
    kind {mustBeTextScalar}
end
pos = -h:n - 1 + h;
switch lower(char(kind))
    case 'mirror'
        if n == 1
            idx = ones(size(pos));
        else
            period = 2 * (n - 1);
            m = mod(pos, period);
            back = m >= n;
            m(back) = period - m(back);
            idx = m + 1;
        end
    case 'wrap'
        idx = mod(pos, n) + 1;
    otherwise
        error('mimo:frontend:padKind', 'unknown padding ''%s'', choose mirror or wrap', ...
            char(kind));
end
end
