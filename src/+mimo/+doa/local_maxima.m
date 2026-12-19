function idx = local_maxima(p)
%LOCAL_MAXIMA  Indices of the local maxima of a sampled spectrum.
%   idx = mimo.doa.local_maxima(p) returns the 1-based indices (a row) of the samples that
%   are above their left neighbour and not below their right one. The two ends are
%   compared with -Inf, so an end sample can be a maximum, and a flat top counts once, at
%   its first sample.
%   Theory: docs/01_theory.md, section 1.5.
p = double(p(:).');
left = [-Inf, p(1:end - 1)];
right = [p(2:end), -Inf];
idx = find(p > left & p >= right);
end
