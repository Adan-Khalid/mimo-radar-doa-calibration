function c = fit_method(method, positions, thetaCal, V, opts)
%FIT_METHOD  Angle-dependent calibration chosen by name.
%   c = mimo.calib.fit_method(method, positions, thetaCal, V) fits the calibration named
%   method to the responses V (M x P) measured at the angles thetaCal (radians):
%     'none'            mimo.calib.fit_ideal (thetaCal and V unused)
%     'boresight'       mimo.calib.fit_gain; pass the measurement at 0 degrees only
%     'gain'            mimo.calib.fit_gain on all the angles given
%     'global'          mimo.calib.fit_global
%     'table'           mimo.calib.fit_table
%     'fourier'         mimo.calib.fit_fourier, highest supported order
%     'fourier_loo'     mimo.calib.fit_fourier, order by leave-one-out error
%     'global+gp'       mimo.calib.fit_residual, Gaussian-process residual
%     'global+fourier'  mimo.calib.fit_residual, Fourier residual
%   Options 'maxOrder' (default 60) and 'ridge' (default 1e-6) go to the Fourier fits. The
%   returned struct's name is set to method, so results carry the names used in tables.
%   Theory: docs/01_theory.md, section 1.14.
arguments
    method {mustBeTextScalar}
    positions double
    thetaCal double
    V double
    opts.maxOrder (1, 1) double {mustBeInteger, mustBeNonnegative} = 60
    opts.ridge (1, 1) double {mustBeNonnegative} = 1e-6
end
switch char(method)
    case 'none'
        c = mimo.calib.fit_ideal(positions);
    case {'boresight', 'gain'}
        c = mimo.calib.fit_gain(positions, thetaCal, V);
    case 'global'
        c = mimo.calib.fit_global(positions, thetaCal, V);
    case 'table'
        c = mimo.calib.fit_table(positions, thetaCal, V);
    case 'fourier'
        c = mimo.calib.fit_fourier(positions, thetaCal, V, 'maxOrder', opts.maxOrder, ...
            'ridge', opts.ridge, 'orderRule', 'max');
    case 'fourier_loo'
        c = mimo.calib.fit_fourier(positions, thetaCal, V, 'maxOrder', opts.maxOrder, ...
            'ridge', opts.ridge, 'orderRule', 'loo');
    case 'global+gp'
        c = mimo.calib.fit_residual(positions, thetaCal, V, 'method', 'gp');
    case 'global+fourier'
        c = mimo.calib.fit_residual(positions, thetaCal, V, 'method', 'fourier', ...
            'maxOrder', opts.maxOrder);
    otherwise
        error('mimo:calib:unknownMethod', ['unknown calibration ''%s'', choose from: ', ...
            'none, boresight, gain, global, table, fourier, fourier_loo, global+gp, ', ...
            'global+fourier'], char(method));
end
c.name = char(method);
end
