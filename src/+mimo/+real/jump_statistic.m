function jump = jump_statistic(X, opts)
%JUMP_STATISTIC  Phase jump between the two transmitters' halves of the line, per snapshot.
%   jump = mimo.real.jump_statistic(X) for snapshots X (virtual antennas x n) returns a row
%   of n phases (radians): with psi the phase of the summed steps between neighbouring
%   antennas inside each transmitter's half,
%       jump = angle( X(nRx + 1, :) conj(X(nRx, :)) exp(-j psi) ),
%   the step from the last antenna of the first half to the first of the second, measured
%   against the step inside the halves. Zero for an ideal array without motion phase; it
%   holds the second transmitter's offset plus the phase of receiver 1 minus receiver nRx.
%   Option 'nRx' (default 4).
%   Theory: docs/01_theory.md, sections 1.3 and 1.16.
arguments
    X double
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
n = opts.nRx;
steps = [X(2:n, :) .* conj(X(1:n - 1, :)); X(n + 2:end, :) .* conj(X(n + 1:end - 1, :))];
psi = angle(sum(steps, 1));
jump = angle(X(n + 1, :) .* conj(X(n, :)) .* exp(-1j * psi));
end
