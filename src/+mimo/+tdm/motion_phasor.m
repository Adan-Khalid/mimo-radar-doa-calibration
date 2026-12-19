function ph = motion_phasor(arr, f)
%MOTION_PHASOR  Motion phase factor of every virtual antenna for a Doppler of f cycles.
%   ph = mimo.tdm.motion_phasor(arr, f) for a layout struct arr (mimo.array.load_layout)
%   and Doppler f (cycles per loop, a scalar) returns the nVirtual x 1 column
%       ph(k) = exp(1j * 2 * pi * f * (t - 1) / nTx),   t = arr.txOf(k),
%   so the first transmitter (t = 1, fired first in the loop) carries no motion phase.
%   Theory: docs/01_theory.md, section 1.3.
ph = exp(2j * pi * f * (arr.txOf(:) - 1) / arr.nTx);
end
