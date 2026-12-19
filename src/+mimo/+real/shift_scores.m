function scores = shift_scores(X, theta, shifts, opts)
%SHIFT_SCORES  How well each assumed distance between the transmitters explains the block phase.
%   scores = mimo.real.shift_scores(X, theta, shifts) returns, for every candidate distance
%   shifts(i) (half wavelengths), the mean resultant length of the residual block phase
%   mimo.real.block_phase(X, theta, shifts(i)); scores has the size of shifts. The true
%   distance leaves a constant residual, so its score is near 1.
%   Option 'nRx' (default 4).
%   Theory: docs/01_theory.md, section 1.16.
arguments
    X double
    theta double
    shifts double
    opts.nRx (1, 1) double {mustBeInteger, mustBePositive} = 4
end
scores = zeros(size(shifts));
for i = 1:numel(shifts)
    scores(i) = mimo.real.resultant(mimo.real.block_phase(X, theta, shifts(i), 'nRx', opts.nRx));
end
end
