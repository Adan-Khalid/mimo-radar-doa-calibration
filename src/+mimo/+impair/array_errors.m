function err = array_errors(opts)
%ARRAY_ERRORS  Errors of the physical antennas of a MIMO array, as a struct.
%   err = mimo.impair.array_errors() has no error of any kind.
%   err = mimo.impair.array_errors('rxGain', g, 'rxCoupling', c, ...) sets some of
%     txGain, rxGain          complex gain of every transmitter or receiver (column)
%     txCoupling, rxCoupling  coupling coefficients at a distance of 1, 2, ... spacings
%     txShift, rxShift        horizontal position errors, units of half a wavelength
%   An empty field ([], the default) means no error of that kind.
%   Theory: docs/01_theory.md, section 1.11.
arguments
    opts.txGain double = []
    opts.rxGain double = []
    opts.txCoupling double = []
    opts.rxCoupling double = []
    opts.txShift double = []
    opts.rxShift double = []
end
err = struct('txGain', opts.txGain(:), 'rxGain', opts.rxGain(:), ...
    'txCoupling', opts.txCoupling(:), 'rxCoupling', opts.rxCoupling(:), ...
    'txShift', opts.txShift(:), 'rxShift', opts.rxShift(:));
end
