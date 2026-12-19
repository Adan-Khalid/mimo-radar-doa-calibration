function s = source_signals(rs, nSources, nSnapshots, snrDb, opts)
%SOURCE_SIGNALS  Source waveforms, one row per source and one column per snapshot.
%   s = mimo.signal.source_signals(rs, nSources, nSnapshots, snrDb) draws circular complex
%   Gaussian waveforms (the stochastic model) from the RandStream rs. snrDb is one value or
%   one per source: the power of each source in dB over unit noise, per antenna and per
%   snapshot.
%   s = mimo.signal.source_signals(..., 'correlation', rho) gives every pair of sources the
%   correlation coefficient rho (real or complex; |rho| = 1 is fully coherent, and then all
%   sources share one waveform, source i + 1 rotated by angle(rho) * i).
%   s = mimo.signal.source_signals(..., 'deterministic', true) gives constant-modulus
%   waveforms with uniformly random phases (one draw per snapshot), the usual model for a
%   single snapshot. It does not allow correlated sources.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    rs (1, 1) RandStream
    nSources (1, 1) double {mustBeInteger, mustBeNonnegative}
    nSnapshots (1, 1) double {mustBeInteger, mustBeNonnegative}
    snrDb double
    opts.correlation (1, 1) double = 0
    opts.deterministic (1, 1) logical = false
end
if isscalar(snrDb)
    snrDb = repmat(snrDb, nSources, 1);
elseif numel(snrDb) ~= nSources
    error('mimo:signal:badSnr', 'snrDb needs one value or one per source (%d)', nSources);
end
p = 10.^(snrDb(:) / 10);
rho = opts.correlation;
if nSources == 0
    s = zeros(0, nSnapshots);
elseif opts.deterministic
    if nSources > 1 && abs(rho) > 0
        error('mimo:signal:correlatedDeterministic', ...
            'correlated sources need the stochastic model');
    end
    s = exp(2j * pi * rand(rs, nSources, nSnapshots));
elseif nSources > 1 && abs(abs(rho) - 1) <= 1e-8 + 1e-5
    % A fully coherent covariance is singular, so it has no Cholesky factor: every source
    % gets the same waveform, rotated by the phase of rho per source.
    base = mimo.signal.complex_noise(rs, [1, nSnapshots]);
    s = exp(1j * angle(rho) * (0:nSources - 1).') .* base;
else
    % Unit diagonal, rho everywhere else; chol reads the lower triangle only, so a complex
    % rho is taken as the Hermitian matrix with rho below the diagonal.
    c = repmat(complex(rho), nSources, nSources);
    c(1:nSources + 1:end) = 1;
    s = chol(c, 'lower') * mimo.signal.complex_noise(rs, [nSources, nSnapshots]);
end
s = sqrt(p) .* s;
end
