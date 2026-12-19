function w = get_window(name, n)
%GET_WINDOW  Periodic window of length n, as a column.
%   w = mimo.frontend.get_window(name, n) with name
%     'rect' (or 'none', 'boxcar')   ones
%     'hann'                         w(k + 1) = 0.5 - 0.5 cos(2 pi k / n), k = 0, ..., n - 1
%   The periodic Hann window is the symmetric one of length n + 1 without its last sample;
%   it suits the FFT, whose bins are periodic. Every FFT that uses a window divides by
%   sum(w), so a tone keeps its amplitude in its bin. A window of length 1 is 1.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    name {mustBeTextScalar}
    n (1, 1) double {mustBeInteger, mustBeNonnegative}
end
k = (0:n - 1).';
switch lower(char(name))
    case {'rect', 'none', 'boxcar'}
        w = ones(n, 1);
    case 'hann'
        w = 0.5 - 0.5 * cos(2 * pi * k / n);
        if n == 1
            w = 1;
        end
    otherwise
        error('mimo:frontend:unknownWindow', 'unknown window ''%s'', choose rect or hann', ...
            char(name));
end
end
