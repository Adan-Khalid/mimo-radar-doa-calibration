function model = fourier_series_fit(thetaCal, R, opts)
%FOURIER_SERIES_FIT  Fourier series in angle fitted to every antenna's response ratio.
%   model = mimo.calib.fourier_series_fit(thetaCal, R) fits row m of R (M x P, ratios at
%   the P calibration angles thetaCal, radians) with sum_n c_n exp(1j 2 pi n theta / T),
%   |n| <= order, by ridge-regularised least squares (ridge weight ridge P). The period T is
%   twice the calibrated sector (at least 20 degrees), so the series describes the sector
%   without forcing its two ends to meet. Returns a struct with order, period and coef
%   ((2 order + 1) x M); the fitted ratio at angles theta is
%       (mimo.calib.fourier_basis(theta, model.order, model.period) * model.coef).'
%   Options (name-value):
%     maxOrder   highest order allowed (default 60)
%     ridge      ridge weight per calibration angle (default 1e-6)
%     orderRule  'max' (default): the highest order the angles support,
%                min(maxOrder, floor((P - 1) / 2)), as many modes as samples;
%                'loo': the order with the smallest leave-one-out error (closed form for a
%                linear smoother), the first one on ties
%   Theory: docs/01_theory.md, section 1.14.
arguments
    thetaCal double
    R double
    opts.maxOrder (1, 1) double {mustBeInteger, mustBeNonnegative} = 60
    opts.ridge (1, 1) double {mustBeNonnegative} = 1e-6
    opts.orderRule {mustBeMember(opts.orderRule, {'max', 'loo'})} = 'max'
end
th = thetaCal(:);
nCal = numel(th);
period = 2 * max(max(th) - min(th), deg2rad(10));
top = min(opts.maxOrder, floor((nCal - 1) / 2));
model = struct('order', top, 'period', period, 'coef', []);
if strcmp(opts.orderRule, 'max')
    [~, ~, model.coef] = solve_order(th, R, top, period, opts.ridge);
    return
end
bestScore = Inf;
for order = 0:top
    [B, lhs, coef] = solve_order(th, R, order, period, opts.ridge);
    h = real(sum(B .* (lhs \ B').', 2));          % leverages, diag of B lhs^-1 B'
    loo = (R.' - B * coef) ./ max(1 - h, 1e-6);
    score = sum(abs(loo).^2, 'all');
    if score < bestScore
        bestScore = score;
        model.order = order;
        model.coef = coef;
    end
end
end

function [B, lhs, coef] = solve_order(th, R, order, period, ridge)
% Ridge least squares of the ratios on the modes up to the given order.
B = mimo.calib.fourier_basis(th, order, period);
lhs = B' * B + ridge * numel(th) * eye(size(B, 2));
coef = lhs \ (B' * R.');
end
