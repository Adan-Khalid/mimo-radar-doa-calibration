function c = fit_residual(positions, thetaCal, V, opts)
%FIT_RESIDUAL  Full calibration matrix, then the ratio it leaves over modelled in angle.
%   c = mimo.calib.fit_residual(positions, thetaCal, V) with V (M x P) the responses
%   measured at the angles thetaCal (radians). First mimo.calib.global_matrix from all
%   angles; then the ratios of the corrected responses, mimo.calib.ratios(Phi \ V, A), are
%   interpolated in angle:
%     'method', 'gp' (default)   Gaussian-process regression of the real and imaginary parts
%                                of ratio - 1 (zero prior mean), RBF kernel
%                                s2 exp(-(theta - theta')^2 / (2 l^2)) plus noise; s2 is
%                                the mean square of the data, the length scale l and the
%                                noise ratio maximise the summed log marginal likelihood
%                                over a grid (l from 0.5 to 60 degrees)
%     'method', 'fourier'        mimo.calib.fourier_series_fit with 'maxOrder' (default 60)
%   Returns a struct:
%     name      'global+gp' or 'global+fourier'
%     Phi       the calibration matrix; correct is X -> Phi \ X
%     gp: thetaCal, alpha (P x 2M), ell (radians), s2; fourier: order, period, coef
%     ratio     handle theta -> modelled ratios (M x numel(theta))
%     manifold  handle theta -> mimo.calib.normalise_columns(steering .* ratio)
%   Theory: docs/01_theory.md, section 1.14.
arguments
    positions double
    thetaCal double
    V double
    opts.method {mustBeMember(opts.method, {'gp', 'fourier'})} = 'gp'
    opts.maxOrder (1, 1) double {mustBeInteger, mustBeNonnegative} = 60
end
c = mimo.calib.fit_global(positions, thetaCal, V);
c.method = char(opts.method);
c.name = ['global+', c.method];
A = mimo.array.steering(positions, thetaCal);
R = mimo.calib.ratios(mimo.calib.apply_matrix(V, c.Phi), A) - 1;   % residual around 1
p = c.positions;
if strcmp(c.method, 'fourier')
    model = mimo.calib.fourier_series_fit(thetaCal, R + 1, 'maxOrder', opts.maxOrder);
    c.order = model.order;
    c.period = model.period;
    c.coef = model.coef;
    ratio = @(theta) (mimo.calib.fourier_basis(theta, model.order, model.period) * model.coef).';
else
    th = thetaCal(:);
    Yr = [real(R).', imag(R).'];                                   % P x 2M
    lengthScales = deg2rad([0.5, 0.75, 1, 1.5, 2, 3, 5, 8, 12, 18, 27, 40, 60]);
    noiseRatios = [1e-4, 1e-3, 1e-2, 1e-1, 0.3];
    [alpha, ell, s2] = gp_fit(th, Yr, lengthScales, noiseRatios);
    c.thetaCal = th.';
    c.alpha = alpha;
    c.ell = ell;
    c.s2 = s2;
    ratio = @(theta) gp_ratio(theta, th, alpha, ell, s2);
end
c.ratio = ratio;
c.manifold = @(theta) mimo.calib.normalise_columns(mimo.array.steering(p, theta) .* ratio(theta));
end

function [alpha, ell, s2] = gp_fit(x, Y, lengthScales, noiseRatios)
% Gaussian-process regression of the columns of Y (real, P x n) on x (P x 1). Returns the
% weights alpha = K^-1 Y of the best (length scale, noise ratio) by the summed log marginal
% likelihood; the first best is kept on ties. Kernels that are not positive definite are
% skipped.
s2 = max(mean(Y.^2, 'all'), 1e-12);
d2 = (x - x.').^2;
n = numel(x);
bestLl = -Inf;
alpha = [];
ell = NaN;
for lenScale = lengthScales
    K0 = s2 * exp(-0.5 * d2 / lenScale^2);
    for nr = noiseRatios
        [U, flag] = chol(K0 + nr * s2 * eye(n));       % K = U' U, U upper triangular
        if flag ~= 0
            continue
        end
        a = U \ (U' \ Y);
        ll = -0.5 * sum(Y .* a, 'all') - size(Y, 2) * sum(log(diag(U)));
        if isempty(alpha) || ll > bestLl
            bestLl = ll;
            alpha = a;
            ell = lenScale;
        end
    end
end
end

function Q = gp_ratio(theta, x, alpha, ell, s2)
% Posterior mean of the residual at the angles theta, back to complex ratios around 1.
k = s2 * exp(-0.5 * (theta(:) - x.').^2 / ell^2);              % numel(theta) x P
mu = k * alpha;                                                     % numel(theta) x 2M
m = size(mu, 2) / 2;
Q = 1 + (mu(:, 1:m) + 1j * mu(:, m + 1:end)).';
end
