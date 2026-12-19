function [lo, hi] = cluster_bootstrap(rs, values, groups, stat, opts)
%CLUSTER_BOOTSTRAP  Percentile interval for a statistic, resampling whole groups.
%   [lo, hi] = mimo.eval.cluster_bootstrap(rs, values, groups, stat) gives the interval for
%   stat(values) when the items come in groups (for example detections from one
%   recording, which share the scene, the object and the label quality). groups has one
%   label per item (numbers, strings or a cell array of character vectors); values is a
%   vector with one value per item, or a matrix or table with one row per item. Every
%   resample draws as many groups as there are, with replacement, from the RandStream rs
%   (randi over the sorted unique labels), joins their items in the order drawn (each
%   group's items in their original order) and evaluates stat on them. The interval is
%   the (1 - level) / 2 and 1 - (1 - level) / 2 quantiles of the nBoot values
%   (mimo.eval.quantile).
%   Options: 'nBoot' (2000), 'level' (0.95).
%   Theory: docs/01_theory.md, section 1.10.
arguments
    rs (1, 1) RandStream
    values
    groups
    stat (1, 1) function_handle
    opts.nBoot (1, 1) double {mustBeInteger, mustBePositive} = 2000
    opts.level (1, 1) double = 0.95
end
[names, ~, groupOf] = unique(groups(:));
nGroups = numel(names);
members = cell(1, nGroups);
for i = 1:nGroups
    members{i} = find(groupOf == i);
end
out = zeros(opts.nBoot, 1);
for b = 1:opts.nBoot
    pick = randi(rs, nGroups, 1, nGroups);
    idx = vertcat(members{pick});
    out(b) = stat(take_items(values, idx));
end
a = (1 - opts.level) / 2;
lo = mimo.eval.quantile(out, a);
hi = mimo.eval.quantile(out, 1 - a);
end

function v = take_items(values, idx)
% Items idx of a vector, or rows idx of a matrix or table.
if isvector(values) && ~istable(values)
    v = values(idx);
else
    v = values(idx, :);
end
end
