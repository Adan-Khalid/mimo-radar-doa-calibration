function Y = correct(X, arr, f)
%CORRECT  Remove the motion phase of a Doppler of f cycles per loop.
%   Y = mimo.tdm.correct(X, arr, f) multiplies the virtual-array data X (nVirtual x
%   snapshots, or one column) by the conjugate of mimo.tdm.motion_phasor(arr, f).
%   Theory: docs/01_theory.md, section 1.3.
Y = X .* conj(mimo.tdm.motion_phasor(arr, f));
end
