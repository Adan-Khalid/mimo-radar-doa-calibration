function n = workers()
%WORKERS  Number of background threads the studies may use (1 means one job at a time).
%   n = mimo.util.workers() returns the value run_all set for this run, or 1 when it was
%   not set (for example when a study is called on its own).
n = getappdata(0, 'mimo_workers');
if isempty(n)
    n = 1;
end
end
