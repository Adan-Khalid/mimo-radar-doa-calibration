function C = chain_candidates()
%CHAIN_CANDIDATES  The calibration chains compared on the tuning days, simplest first.
%   C = mimo.real.chain_candidates() returns a table with one row per chain:
%     name        none, tdm, gains_structured, gains, gains_structured+scale, tdm+gains
%     tdm         undo the TDM motion phase from the measured Doppler
%     gains       '' (none), 'structured' (transmit kron receive) or 'per_channel'
%     scale       fit an angle scale after the angle FFT
%     complexity  0 for the simplest chain, then 1, 2, ... in this order; a more complex
%                 chain is chosen only if it beats a simpler one by a set margin
%   Theory: docs/01_theory.md, section 1.16.
name = {'none'; 'tdm'; 'gains_structured'; 'gains'; 'gains_structured+scale'; 'tdm+gains'};
tdm = [false; true; false; false; false; true];
gains = {''; ''; 'structured'; 'per_channel'; 'structured'; 'per_channel'};
scale = [false; false; false; false; true; false];
complexity = (0:numel(name) - 1).';
C = table(name, tdm, gains, scale, complexity);
end
