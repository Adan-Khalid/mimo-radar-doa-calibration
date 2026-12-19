function c = fit_global(positions, thetaCal, V)
%FIT_GLOBAL  One full calibration matrix from responses at all calibration angles.
%   c = mimo.calib.fit_global(positions, thetaCal, V) with V (M x P) the responses measured
%   at the angles thetaCal (radians), fitted with mimo.calib.global_matrix. Returns a
%   struct:
%     name      'global'
%     Phi       the M x M calibration matrix
%     correct   handle X -> Phi \ X
%     manifold  the ideal manifold
%   Theory: docs/01_theory.md, sections 1.12 and 1.14.
c = mimo.calib.fit_ideal(positions);
c.name = 'global';
c.Phi = mimo.calib.global_matrix(V, mimo.array.steering(positions, thetaCal));
Phi = c.Phi;
c.correct = @(X) mimo.calib.apply_matrix(X, Phi);
end
