function [X, S] = snapshots(rs, A, nSnapshots, snrDb, opts)
%SNAPSHOTS  Array snapshots X = A S + W with unit-power white noise W.
%   [X, S] = mimo.signal.snapshots(rs, A, nSnapshots, snrDb) takes the response matrix A
%   (antennas x sources), draws the waveforms S with mimo.signal.source_signals and then
%   the noise with mimo.signal.complex_noise, both from the RandStream rs, and returns the
%   snapshots X (antennas x nSnapshots) and S (sources x nSnapshots).
%   Options 'correlation' and 'deterministic' are passed to mimo.signal.source_signals.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    rs (1, 1) RandStream
    A double
    nSnapshots (1, 1) double {mustBeInteger, mustBeNonnegative}
    snrDb double
    opts.correlation (1, 1) double = 0
    opts.deterministic (1, 1) logical = false
end
S = mimo.signal.source_signals(rs, size(A, 2), nSnapshots, snrDb, ...
    'correlation', opts.correlation, 'deterministic', opts.deterministic);
X = A * S + mimo.signal.complex_noise(rs, [size(A, 1), nSnapshots]);
end
