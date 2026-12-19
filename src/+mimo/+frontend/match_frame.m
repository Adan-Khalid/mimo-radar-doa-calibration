function rows = match_frame(points, labels, opts)
%MATCH_FRAME  Match the points of one frame to its labelled objects, one row per object.
%   rows = mimo.frontend.match_frame(points, labels) with points from
%   mimo.frontend.detections_to_points and labels from mimo.frontend.read_labels.
%   An object is detected when at least one point lies within the gate of its class
%   (metres around the labelled position). For a detected object:
%     range_m, azimuth_deg     power-weighted means over the points in the gate
%     speed_mps, snr_db, azimuth_strongest_deg   of the strongest point in the gate, among
%                              its moving points (|speed| >= movingPointMps) when the
%                              object itself moves radially (|radial| >= movingPointMps)
%                              and the gate holds a moving point
%     point                    index of that point in points (0 when not detected)
%   Speeds near +-vMax wrap, so they are not averaged; using the strongest point keeps weak
%   sidelobe points, which can have any speed, from matching by chance. When the labelled
%   radial speed is known, speed_matched says whether the point's speed is within
%   speedTolerance of it after folding by 2 vMax (mimo.frontend.wrap_speed).
%   Output columns: uid, cls, label_range_m, label_azimuth_deg, detected, n_points,
%   range_m, azimuth_deg, speed_mps, azimuth_strongest_deg, snr_db, speed_matched, point.
%   Options (name-value):
%     'gates'           struct with fields classes (class codes), metres (gate of each)
%                       and default (other classes); [] (default) for classes 0, 80, 1 ->
%                       1.5 m, 2 -> 2.5 m, 3 -> 2.0 m, 5, 7 -> 4.0 m, others 2.0 m (the
%                       values of configs/real.json)
%     'radial'          labelled radial speed of each object (NaN if unknown; [] for all
%                       unknown)
%     'vMax'            largest unambiguous speed (default Inf: no folding)
%     'speedTolerance'  m/s (default 0.5)
%     'movingPointMps'  speed from which a point or an object counts as moving (0.3)
%   Theory: docs/01_theory.md, section 1.1.
arguments
    points table
    labels table
    opts.gates = []
    opts.radial double = []
    opts.vMax (1, 1) double = Inf
    opts.speedTolerance (1, 1) double = 0.5
    opts.movingPointMps (1, 1) double = 0.3
end
gates = opts.gates;
if isempty(gates)
    gates = default_gates();
end
nLab = height(labels);
radial = opts.radial(:);
if isempty(radial)
    radial = nan(nLab, 1);
end
names = {'uid', 'cls', 'label_range_m', 'label_azimuth_deg', 'detected', 'n_points', ...
    'range_m', 'azimuth_deg', 'speed_mps', 'azimuth_strongest_deg', 'snr_db', ...
    'speed_matched', 'point'};
M = nan(nLab, numel(names));
M(:, 1) = labels.uid;
M(:, 2) = labels.cls;
[M(:, 3), M(:, 4)] = mimo.frontend.label_range_azimuth(labels);
M(:, [5, 6, 12, 13]) = 0;
if height(points) > 0
    w = 10.^(points.snr_db / 10);
    for i = 1:nLab
        gate = gate_of(gates, labels.cls(i));
        sel = find(hypot(points.x_m - labels.px(i), points.y_m - labels.py(i)) <= gate);
        if ~isempty(sel)
            M(i, 5:13) = object_values(points, w, sel, radial(i), opts);
        end
    end
end
rows = array2table(M, 'VariableNames', names);
rows.detected = logical(rows.detected);
rows.speed_matched = logical(rows.speed_matched);
end

function vals = object_values(points, w, sel, radial, opts)
% Columns detected .. point of one object whose gate holds the points sel.
v = points.speed_mps(sel);
snr = points.snr_db(sel);
moving = abs(v) >= opts.movingPointMps;
if isfinite(radial) && abs(radial) >= opts.movingPointMps && any(moving)
    cand = find(moving);
else
    cand = (1:numel(sel)).';
end
[~, b] = max(snr(cand));
best = cand(b);
ws = w(sel);
matched = false;
if isfinite(radial)
    matched = abs(mimo.frontend.wrap_speed(v(best) - radial, opts.vMax)) <= opts.speedTolerance;
end
vals = [1, numel(sel), sum(ws .* points.range_m(sel)) / sum(ws), ...
    sum(ws .* points.azimuth_deg(sel)) / sum(ws), v(best), points.azimuth_deg(sel(best)), ...
    snr(best), matched, sel(best)];
end

function g = gate_of(gates, cls)
g = gates.default;
k = find(gates.classes(:) == cls, 1);
if ~isempty(k)
    g = gates.metres(k);
end
end

function gates = default_gates()
gates = struct('classes', [0; 80; 1; 2; 3; 5; 7], 'metres', [1.5; 1.5; 1.5; 2.5; 2.0; 4.0; 4.0], ...
    'default', 2.0);
end
