function f = ideal_manifold(positions)
%IDEAL_MANIFOLD  Function handle theta -> steering matrix of an ideal array.
%   f = mimo.array.ideal_manifold(positions); A = f(theta) is
%   mimo.array.steering(positions, theta). Estimators that work on a grid take such a
%   handle, so a calibrated or measured array response can replace the ideal one.
p = double(positions);
f = @(theta) mimo.array.steering(p, theta);
end
