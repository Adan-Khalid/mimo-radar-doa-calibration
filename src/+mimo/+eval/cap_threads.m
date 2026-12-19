function previous = cap_threads(n)
%CAP_THREADS  Limit the computational threads of this MATLAB session.
%   mimo.eval.cap_threads(n) sets the number of threads used for the numerical work
%   (matrix products, eigenvalues) to n (default 2), so long studies leave room on a
%   shared machine. previous = mimo.eval.cap_threads(n) also returns the earlier setting,
%   so it can be restored with maxNumCompThreads(previous).
arguments
    n (1, 1) double {mustBeInteger, mustBePositive} = 2
end
previous = maxNumCompThreads(n);
end
