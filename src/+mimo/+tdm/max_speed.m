function v = max_speed(nTx, tChirp, wavelength)
%MAX_SPEED  Largest unambiguous radial speed of a TDM-MIMO radar.
%   v = mimo.tdm.max_speed(nTx, tChirp, wavelength) is wavelength / (4 T), with T the loop
%   time mimo.tdm.loop_time(nTx, tChirp): the Doppler phase step per loop stays within
%   plus or minus pi. Units: seconds and metres in, metres per second out.
%   Theory: docs/01_theory.md, sections 1.1 and 1.3.
v = wavelength / (4 * mimo.tdm.loop_time(nTx, tChirp));
end
