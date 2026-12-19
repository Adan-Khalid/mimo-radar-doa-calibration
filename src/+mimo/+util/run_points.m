function out = run_points(fn, jobs, opts)
%RUN_POINTS  Evaluate a function on every job, spread over background threads if allowed.
%   out = mimo.util.run_points(fn, jobs) returns a 1 x n cell with out{i} = fn(job i),
%   where jobs is a cell array or a struct array. When mimo.util.workers() is above 1, the
%   jobs run on MATLAB's background pool (thread workers, part of base MATLAB); otherwise
%   they run here, one after another. A job that fails on a thread worker (for example
%   because it calls a function thread workers do not support) is run again here, and so
%   are all jobs not finished yet; a job that also fails here raises its error.
%   Every job must draw its random numbers from its own stream, so the results do not
%   depend on where or in which order the jobs run.
%   Options (name-value):
%     'label'   text that starts each progress line
%     'onDone'  handle called here as onDone(i, out{i}) as soon as job i has finished,
%               for example to write and checkpoint its file
arguments
    fn (1, 1) function_handle
    jobs
    opts.label (1, :) char = 'jobs'
    opts.onDone = []
end
n = numel(jobs);
out = cell(1, n);
done = false(1, n);
t0 = tic;
futures = {};
if mimo.util.workers() > 1 && n > 1
    try
        pool = backgroundPool;
        futures = cell(1, n);
        for i = 1:n
            futures{i} = parfeval(pool, fn, 1, job_of(jobs, i));
        end
    catch err
        cancel_all(futures);
        futures = {};
        fprintf('%s: background threads not available (%s), running here\n', opts.label, ...
            err.message);
    end
end
if ~isempty(futures)
    stopper = onCleanup(@() cancel_all(futures));
    useThreads = true;
    while useThreads && ~all(done)
        progressed = false;
        for i = find(~done)
            if ~strcmp(futures{i}.State, 'finished')
                continue
            end
            if isempty(futures{i}.Error)
                out{i} = fetchOutputs(futures{i});
            else
                fprintf('%s: job %d failed on a background thread (%s), running here\n', ...
                    opts.label, i, futures{i}.Error.message);
                useThreads = false;
                out{i} = fn(job_of(jobs, i));
            end
            done(i) = true;
            progressed = true;
            report_done(opts, i, out{i}, sum(done), n, t0);
        end
        if ~progressed
            pause(0.25);
        end
    end
    cancel_all(futures(~done));
    delete(stopper);
end
for i = find(~done)
    out{i} = fn(job_of(jobs, i));
    done(i) = true;
    report_done(opts, i, out{i}, sum(done), n, t0);
end
end

function report_done(opts, i, value, nDone, n, t0)
if ~isempty(opts.onDone)
    opts.onDone(i, value);
end
fprintf('%s: %d of %d done, %.0f s\n', opts.label, nDone, n, toc(t0));
end

function job = job_of(jobs, i)
if iscell(jobs)
    job = jobs{i};
else
    job = jobs(i);
end
end

function cancel_all(futures)
for i = 1:numel(futures)
    if ~isempty(futures{i}) && ~strcmp(futures{i}.State, 'finished')
        cancel(futures{i});
    end
end
end
