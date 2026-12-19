function Y = apply_chain(chain, X, dopplerCycles, opts)
%APPLY_CHAIN  Apply a calibration chain to snapshots, before the estimator.
%   Y = mimo.real.apply_chain(chain, X, dopplerCycles) for snapshots X (virtual antennas x
%   n) with measured Doppler dopplerCycles (cycles per loop, one per column, or one for
%   all) and a chain from mimo.real.make_chain or mimo.real.fit_chain:
%     1. when chain.tdm: Y = X .* conj(mimo.real.tdm_phasor(dopplerCycles, 'sign',
%        chain.tdmSign)), which removes the motion phase of the later transmitters
%     2. when the chain has gains: Y = Y ./ (chain.gainsRe + j chain.gainsIm)
%   The chain's angle scale acts after the estimator (mimo.real.map_angles).
%   Options: 'nTx' (2), 'nRx' (4).
%   Theory: docs/01_theory.md, sections 1.3 and 1.16.
arguments
    chain struct
    X double
    dopplerCycles double
    opts.nTx (1, 1) double {mustBeInteger, mustBePositive} = 2
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
Y = complex(X);
if chain.tdm
    Y = Y .* conj(mimo.real.tdm_phasor(dopplerCycles, 'nTx', opts.nTx, 'nRx', opts.nRx, ...
        'sign', chain.tdmSign));
end
if ~isempty(chain.gainsRe)
    Y = Y ./ (chain.gainsRe(:) + 1j * chain.gainsIm(:));
end
end
