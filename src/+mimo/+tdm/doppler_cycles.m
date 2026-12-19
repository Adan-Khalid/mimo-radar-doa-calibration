function f = doppler_cycles(speed, nTx, tChirp, wavelength)
%DOPPLER_CYCLES  True Doppler in cycles per loop (not wrapped).
%   f = mimo.tdm.doppler_cycles(speed, nTx, tChirp, wavelength) is 2 v T / wavelength for
%   radial speed v (any shape, metres per second) and loop time T. The Doppler FFT sees only
%   mimo.tdm.wrap_cycles(f).
%   Theory: docs/01_theory.md, sections 1.1 and 1.3.
f = 2 * speed * mimo.tdm.loop_time(nTx, tChirp) / wavelength;
end
