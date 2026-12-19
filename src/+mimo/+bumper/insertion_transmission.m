function tr = insertion_transmission(layers, theta, freqHz, opts)
%INSERTION_TRANSMISSION  Transmission through a layer stack relative to free space.
%   tr = mimo.bumper.insertion_transmission(layers, theta, freqHz) is
%   t exp(1j k0 d cos(theta)), with t from mimo.bumper.slab_rt and d the total thickness:
%   the field behind the stack over the field the same plane wave would have there with no
%   stack. Same size as theta (radians). Option 'pol', 'TE' (default) or 'TM'.
%   Theory: docs/01_theory.md, section 1.13.
arguments
    layers struct
    theta double
    freqHz (1, 1) double
    opts.pol {mustBeMember(opts.pol, {'TE', 'TM'})} = 'TE'
end
c0 = 299792458;
[~, t] = mimo.bumper.slab_rt(layers, theta, freqHz, 'pol', opts.pol);
d = sum([layers.thicknessM]);
tr = t .* exp(1j * 2 * pi * freqHz / c0 * d * cos(theta));
end
