function speeds = label_speeds(labels, framePeriodS, opts)
%LABEL_SPEEDS  Radial and ground speed of labelled objects from their labelled positions.
%   speeds = mimo.frontend.label_speeds(labels, framePeriodS) with labels a table of every
%   labelled object of a recording, columns frame, uid, px, py (one row per object and
%   frame), returns a table with columns frame, uid, radial_speed_mps, ground_speed_mps
%   for every (frame, uid) whose speed can be fitted, sorted by uid, then frame.
%   For object uid at frame k: straight lines are fitted by least squares to px, py and the
%   range hypot(px, py) against time over the frames k - halfWindow to k + halfWindow where
%   the object appears; it needs at least 2 halfWindow of these 2 halfWindow + 1 frames. A
%   fit smooths the label noise far better than a difference of two frames. The slopes are
%   the radial speed (of the range) and the ground speed hypot(vx, vy). An identifier
%   that appears twice in a frame is left out of that frame, and a fitted ground speed
%   above maxGroundSpeed is a label jump, not motion, so it is dropped.
%   Options: 'halfWindow' (5 frames), 'maxGroundSpeed' (20 m/s).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    labels table
    framePeriodS (1, 1) double
    opts.halfWindow (1, 1) double = 5
    opts.maxGroundSpeed (1, 1) double = 20
end
out = zeros(0, 4);
if height(labels) > 0
    [~, ~, group] = unique([labels.frame, labels.uid], 'rows');
    count = accumarray(group, 1);
    keep = count(group) == 1;
    frame = labels.frame(keep);
    uid = labels.uid(keep);
    px = labels.px(keep);
    py = labels.py(keep);
    ids = unique(uid);
    parts = cell(numel(ids), 1);
    for i = 1:numel(ids)
        sel = find(uid == ids(i));
        [f, order] = sort(frame(sel));
        parts{i} = track_speeds(ids(i), f, px(sel(order)), py(sel(order)), framePeriodS, opts);
    end
    out = vertcat(out, parts{:});
end
speeds = array2table(out, 'VariableNames', ...
    {'frame', 'uid', 'radial_speed_mps', 'ground_speed_mps'});
end

function out = track_speeds(id, f, x, y, framePeriodS, opts)
% Rows [frame uid radial ground] of one object track (frames f sorted, each once).
out = zeros(numel(f), 4);
nOut = 0;
for j = 1:numel(f)
    win = f >= f(j) - opts.halfWindow & f <= f(j) + opts.halfWindow;
    if nnz(win) < 2 * opts.halfWindow
        continue
    end
    t = (f(win) - f(j)) * framePeriodS;
    vx = slope(t, x(win));
    vy = slope(t, y(win));
    vr = slope(t, hypot(x(win), y(win)));
    ground = hypot(vx, vy);
    if ground > opts.maxGroundSpeed
        continue
    end
    nOut = nOut + 1;
    out(nOut, :) = [f(j), id, vr, ground];
end
out = out(1:nOut, :);
end

function s = slope(t, y)
% Least-squares slope of the line y = c + s t.
tc = t - mean(t);
s = sum(tc .* (y - mean(y))) / sum(tc.^2);
end
