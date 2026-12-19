function c = fit_ideal(positions)
%FIT_IDEAL  No calibration: the data as measured and the ideal manifold.
%   c = mimo.calib.fit_ideal(positions) for antenna positions (M x 1 or M x 2, units of
%   half a wavelength) returns a calibration struct:
%     name      'none'
%     correct   handle X -> X
%     manifold  handle theta -> mimo.array.steering(positions, theta)
%   Theory: docs/01_theory.md, section 1.14.
c = struct();
c.name = 'none';
c.positions = double(positions);
c.correct = @(X) X;
c.manifold = mimo.array.ideal_manifold(positions);
end
