function theta = map_angles(chain, theta)
%MAP_ANGLES  Apply a chain's angle scale to any estimator's output (identity when not fitted).
%   theta = mimo.real.map_angles(chain, theta) is mimo.real.scale_angles(theta,
%   chain.angleScale), with theta in radians.
%   Theory: docs/01_theory.md, section 1.16.
arguments
    chain struct
    theta double
end
theta = mimo.real.scale_angles(theta, chain.angleScale);
end
