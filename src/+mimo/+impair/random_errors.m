function err = random_errors(rs, arr, opts)
%RANDOM_ERRORS  Random errors for every physical antenna of a MIMO array.
%   err = mimo.impair.random_errors(rs, arr, 'gainDbStd', s, 'phaseDegStd', p, ...
%       'couplingDb', c, 'positionStd', x, 'transmit', true)
%   draws, from the RandStream rs, errors for the layout arr (mimo.array.load_layout):
%     gainDbStd, phaseDegStd  gain-phase errors (dB, degrees) of every receiver and, with
%                             transmit, every transmitter (default 0: none)
%     couplingDb              receiver coupling levels (dB) at 1, 2, ... spacings, with
%                             random phases ([] default: none); transmit coupling stays []
%     positionStd             horizontal position errors (units of half a wavelength) of
%                             every receiver and, with transmit, every transmitter
%   Draw order: receiver gains, transmitter gains, coupling, receiver shifts, transmitter
%   shifts. Returns a struct as mimo.impair.array_errors.
%   Theory: docs/01_theory.md, section 1.11.
arguments
    rs
    arr struct
    opts.gainDbStd (1, 1) double = 0
    opts.phaseDegStd (1, 1) double = 0
    opts.couplingDb double = []
    opts.positionStd (1, 1) double = 0
    opts.transmit (1, 1) logical = true
end
err = mimo.impair.array_errors();
if opts.gainDbStd ~= 0 || opts.phaseDegStd ~= 0
    err.rxGain = mimo.impair.random_gain_phase(rs, arr.nRx, opts.gainDbStd, opts.phaseDegStd);
    if opts.transmit
        err.txGain = mimo.impair.random_gain_phase(rs, arr.nTx, opts.gainDbStd, ...
            opts.phaseDegStd);
    end
end
if ~isempty(opts.couplingDb)
    err.rxCoupling = mimo.impair.random_coupling_coeffs(rs, opts.couplingDb);
end
if opts.positionStd ~= 0
    err.rxShift = opts.positionStd * randn(rs, arr.nRx, 1);
    if opts.transmit
        err.txShift = opts.positionStd * randn(rs, arr.nTx, 1);
    end
end
end
