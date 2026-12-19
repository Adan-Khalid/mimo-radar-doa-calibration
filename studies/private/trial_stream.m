function rs = trial_stream(seed, index)
%TRIAL_STREAM  Random stream for one trial: its own substream of one seeded generator.
%   rs = trial_stream(seed, index) returns an mrg32k3a stream with the given seed, set to
%   substream index (1, 2, ...). Substreams do not overlap, so trial i draws the same
%   numbers whether or not other trials run, and a run can be split or resumed.
arguments
    seed (1, 1) double {mustBeInteger, mustBeNonnegative}
    index (1, 1) double {mustBeInteger, mustBePositive}
end
rs = RandStream('mrg32k3a', 'Seed', seed);
rs.Substream = index;
end
