function n = trials_for(mode, n)
%TRIALS_FOR  Number of Monte Carlo trials for a run mode.
%   n = trials_for(mode, n) keeps n in 'full' mode. In 'quick' mode it uses a tenth of n,
%   at least 10, so every sweep point is still computed and every figure can be drawn,
%   with wider intervals.
arguments
    mode (1, :) char {mustBeMember(mode, {'quick', 'full'})}
    n (1, 1) double {mustBeInteger, mustBePositive}
end
if strcmp(mode, 'quick')
    n = max(10, ceil(n / 10));
end
end
