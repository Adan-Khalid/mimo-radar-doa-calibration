function c = fit_fourier(positions, thetaCal, V, opts)
%FIT_FOURIER  Calibration by a Fourier series in angle of every antenna's response ratio.
%   c = mimo.calib.fit_fourier(positions, thetaCal, V) with V (M x P) the responses
%   measured at the angles thetaCal (radians). The ratios v_m / a_m (mimo.calib.ratios) are
%   fitted with mimo.calib.fourier_series_fit; options 'maxOrder' (default 60), 'ridge'
%   (default 1e-6) and 'orderRule' ('max', the default, or 'loo') are passed on to it.
%   Returns a struct:
%     name      'fourier'
%     order, period, coef, maxOrder, ridge, orderRule   the fitted series and its settings
%     ratio     handle theta -> fitted ratios (M x numel(theta))
%     correct   handle X -> X (the series acts through the manifold)
%     manifold  handle theta -> mimo.calib.normalise_columns(steering .* ratio)
%   Theory: docs/01_theory.md, section 1.14.
arguments
    positions double
    thetaCal double
    V double
    opts.maxOrder (1, 1) double {mustBeInteger, mustBeNonnegative} = 60
    opts.ridge (1, 1) double {mustBeNonnegative} = 1e-6
    opts.orderRule {mustBeMember(opts.orderRule, {'max', 'loo'})} = 'max'
end
c = mimo.calib.fit_ideal(positions);
c.name = 'fourier';
R = mimo.calib.ratios(V, mimo.array.steering(positions, thetaCal));
model = mimo.calib.fourier_series_fit(thetaCal, R, 'maxOrder', opts.maxOrder, ...
    'ridge', opts.ridge, 'orderRule', opts.orderRule);
c.order = model.order;
c.period = model.period;
c.coef = model.coef;
c.maxOrder = opts.maxOrder;
c.ridge = opts.ridge;
c.orderRule = char(opts.orderRule);
ratio = @(theta) (mimo.calib.fourier_basis(theta, model.order, model.period) * model.coef).';
c.ratio = ratio;
p = c.positions;
c.manifold = @(theta) mimo.calib.normalise_columns(mimo.array.steering(p, theta) .* ratio(theta));
end
