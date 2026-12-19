function c = fit_gain(positions, thetaCal, V)
%FIT_GAIN  Per-antenna gain-phase calibration from responses at known angles.
%   c = mimo.calib.fit_gain(positions, thetaCal, V) with V (M x P) the responses measured
%   at the angles thetaCal (radians). Fitted with mimo.calib.gain_phase; one angle at 0
%   degrees is the usual production (boresight-only) calibration. Returns a struct:
%     name      'gain'
%     g         the gains (column, first antenna 1)
%     correct   handle X -> mimo.calib.apply_gains(X, g)
%     manifold  the ideal manifold (a gain is the same at every angle)
%   Theory: docs/01_theory.md, sections 1.12 and 1.14.
c = mimo.calib.fit_ideal(positions);
c.name = 'gain';
c.g = mimo.calib.gain_phase(V, mimo.array.steering(positions, thetaCal));
g = c.g;
c.correct = @(X) mimo.calib.apply_gains(X, g);
end
