function files = real_extract(mode, outRoot, part, action)
%REAL_EXTRACT  One snapshot per labelled road user in every recording of the split days.
%   files = real_extract('full', outRoot, 'all') runs the front end over every recording
%   of the tuning and test days (mimo.frontend.run_extraction with its defaults: one job
%   per recording, a cache file per finished recording, so an interrupted run continues)
%   and merges the recordings into the snapshot file data/export/mimo_snapshots.mat
%   (export_file of configs/real.json, under the repository, not under outRoot). It
%   writes outRoot/real/extraction.csv, one row per recording: recording, split, rows
%   (snapshots), frames (processed), seconds (of the job; NaN when the recording came
%   from the cache) and source ('cache' or 'run').
%   files = real_extract(mode, outRoot, 'all', 'list') returns the absolute paths of
%   extraction.csv and of the snapshot file, and computes nothing.
%   The step runs in 'full' mode only: the quick run uses the snapshot file as it is.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    mode {mustBeMember(mode, {'quick', 'full'})}
    outRoot {mustBeTextScalar}
    part {mustBeTextScalar}
    action {mustBeMember(action, {'run', 'list'})} = 'run'
end
if ~strcmp(char(part), 'all')
    error('real_extract:unknownPart', 'unknown part ''%s'', choose from: all', char(part));
end
[listOnly, files] = list_or_run(char(outRoot), 'real', 'extraction.csv', char(action));
files{end + 1} = real_snapshot_file();
if listOnly
    return
end
if ~strcmp(char(mode), 'full')
    error('real_extract:mode', ['real_extract runs in full mode only; the quick run uses ', ...
        'data/export/mimo_snapshots.mat as it is']);
end
if isempty(which('mimo.util.config'))
    addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))), 'src'));
end
t0 = tic;
summary = mimo.frontend.run_extraction();
T = summary(:, {'recording', 'split', 'rows', 'frames', 'seconds', 'source'});
mimo.report.write_table(T, files{1});
if ~isfile(files{2})
    error('real_extract:noExport', 'the front end wrote no snapshot file');
end
fprintf(['real_extract: real/extraction.csv, %d recordings, %d snapshots ', ...
    '(%d tuning, %d test), in %.1f min\n'], height(T), sum(T.rows), ...
    sum(T.rows(strcmp(T.split, 'tuning'))), sum(T.rows(strcmp(T.split, 'test'))), ...
    toc(t0) / 60);
end
