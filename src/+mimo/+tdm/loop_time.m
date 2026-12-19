function t = loop_time(nTx, tChirp)
%LOOP_TIME  Duration of one TDM loop: every transmitter fires once.
%   t = mimo.tdm.loop_time(nTx, tChirp) is nTx * tChirp (seconds), for nTx transmitters
%   fired one after another, tChirp apart.
%   Theory: docs/01_theory.md, section 1.3.
t = nTx * tChirp;
end
