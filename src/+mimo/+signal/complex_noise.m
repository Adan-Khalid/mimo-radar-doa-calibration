function n = complex_noise(rs, sz, opts)
%COMPLEX_NOISE  Circular complex Gaussian noise with mean power E|n|^2 = power.
%   n = mimo.signal.complex_noise(rs, sz) draws an array of size sz (a size vector such as
%   [M, N]; a scalar n gives an n x 1 column) from the RandStream rs. Real and imaginary
%   parts are independent Gaussians of variance 1/2 each, so the power is 1. The real parts
%   are drawn first, then the imaginary parts.
%   n = mimo.signal.complex_noise(rs, sz, 'power', p) scales the power to p.
%   Theory: docs/01_theory.md, section 1.4.
arguments
    rs (1, 1) RandStream
    sz (1, :) double {mustBeInteger, mustBeNonnegative}
    opts.power (1, 1) double {mustBeNonnegative} = 1
end
if isscalar(sz)
    sz = [sz, 1];
end
n = sqrt(opts.power / 2) * (randn(rs, sz) + 1j * randn(rs, sz));
end
