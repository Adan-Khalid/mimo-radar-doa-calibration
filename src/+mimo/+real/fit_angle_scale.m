function s = fit_angle_scale(est, theta, opts)
%FIT_ANGLE_SCALE  Angle scale s with sin(estimate) = s sin(label), by least median error.
%   s = mimo.real.fit_angle_scale(est, theta) for estimated and labelled azimuths (radians,
%   same length) returns the grid value of s that minimises the median of
%   |mimo.real.scale_angles(est, s) - theta| (the first one on ties). The median keeps
%   wrong label matches and sidelobe picks from steering the fit. One factor cannot tell
%   an effective element spacing, a cover or the label geometry apart; it is applied after
%   any estimator.
%   Option 'scales' (default 0.80 to 1.20 in steps of 0.001, 401 values: wide enough for
%   any spacing or cover error of this array, with a step far below the angle noise).
%   Theory: docs/01_theory.md, section 1.16.
arguments
    est double
    theta double
    opts.scales double = []
end
scales = opts.scales(:);
if isempty(scales)
    scales = 0.80 + (0:400).' * 0.001;
end
est = est(:);
theta = theta(:);
cost = zeros(numel(scales), 1);
for i = 1:numel(scales)
    cost(i) = median(abs(mimo.real.scale_angles(est, scales(i)) - theta));
end
[~, i] = min(cost);
s = scales(i);
end
