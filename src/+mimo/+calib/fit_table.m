function c = fit_table(positions, thetaCal, V)
%FIT_TABLE  Lookup-table calibration: measured ratios interpolated linearly in angle.
%   c = mimo.calib.fit_table(positions, thetaCal, V) with V (M x P) the responses measured
%   at the distinct angles thetaCal (radians). Each antenna's ratio v_m / a_m
%   (mimo.calib.ratios) is interpolated linearly between the two nearest calibration
%   angles, and held at the end values outside them: a measured array manifold used as a
%   table. Returns a struct:
%     name      'table'
%     thetaCal  calibration angles, sorted (row)
%     R         ratios at those angles (M x P)
%     ratio     handle theta -> interpolated ratios (M x numel(theta))
%     correct   handle X -> X (the table acts through the manifold)
%     manifold  handle theta -> mimo.calib.normalise_columns(steering .* ratio)
%   Theory: docs/01_theory.md, section 1.14.
c = mimo.calib.fit_ideal(positions);
c.name = 'table';
[thetaSorted, order] = sort(thetaCal(:).');
R = mimo.calib.ratios(V, mimo.array.steering(positions, thetaCal));
R = R(:, order);
c.thetaCal = thetaSorted;
c.R = R;
ratio = @(theta) table_ratio(thetaSorted, R, theta);
c.ratio = ratio;
p = c.positions;
c.manifold = @(theta) mimo.calib.normalise_columns(mimo.array.steering(p, theta) .* ratio(theta));
end

function Q = table_ratio(thetaCal, R, theta)
% Linear interpolation of every row of R, constant beyond the first and last angle.
th = theta(:);
if numel(thetaCal) == 1
    Q = repmat(R, 1, numel(th));
    return
end
th = min(max(th, thetaCal(1)), thetaCal(end));
Q = interp1(thetaCal(:), R.', th, 'linear').';
end
