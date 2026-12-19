function [r, t] = slab_rt(layers, theta, freqHz, opts)
%SLAB_RT  Reflection and transmission of a stack of dielectric layers in air.
%   [r, t] = mimo.bumper.slab_rt(layers, theta, freqHz) for a struct array of layers
%   (mimo.bumper.layer, fields epsR and thicknessM, the first one met first), incidence
%   angles theta (radians from the wall normal, any shape) and frequency freqHz. r and t
%   (the size of theta) are the reflected and transmitted tangential electric fields over
%   the incident one, referenced to the two faces of the stack.
%   [r, t] = mimo.bumper.slab_rt(..., 'pol', 'TM') for TM polarisation (default 'TE').
%   Transfer-matrix method, time dependence exp(1j w t): layer i has the matrix
%       [cos(delta), 1j sin(delta) / eta; 1j eta sin(delta), cos(delta)],
%   delta = k0 n d cos(theta_i), eta = n cos(theta_i) (TE) or n / cos(theta_i) (TM), with
%   theta_i the angle inside the layer. The product over layers gives [B; C], and
%   r = (eta0 B - C) / (eta0 B + C), t = 2 eta0 / (eta0 B + C).
%   Theory: docs/01_theory.md, section 1.13.
arguments
    layers struct
    theta double
    freqHz (1, 1) double
    opts.pol {mustBeMember(opts.pol, {'TE', 'TM'})} = 'TE'
end
c0 = 299792458;
k0 = 2 * pi * freqHz / c0;
th = theta(:);
s0 = sin(th);
isTe = strcmp(opts.pol, 'TE');
if isTe
    etaA = cos(th);
else
    etaA = 1 ./ cos(th);
end
m11 = ones(size(th));
m12 = zeros(size(th));
m21 = zeros(size(th));
m22 = ones(size(th));
for i = 1:numel(layers)
    n = sqrt_lossy(layers(i).epsR);
    ci = sqrt_lossy(1 - (s0 / n).^2);          % cosine of the angle inside the layer
    if isTe
        eta = n * ci;
    else
        eta = n ./ ci;
    end
    dl = k0 * n * layers(i).thicknessM * ci;
    a11 = cos(dl);
    a12 = 1j * sin(dl) ./ eta;
    a21 = 1j * eta .* sin(dl);
    a22 = cos(dl);
    [m11, m12, m21, m22] = deal(m11 .* a11 + m12 .* a21, m11 .* a12 + m12 .* a22, ...
        m21 .* a11 + m22 .* a21, m21 .* a12 + m22 .* a22);
end
B = m11 + m12 .* etaA;
C = m21 + m22 .* etaA;
r = reshape((etaA .* B - C) ./ (etaA .* B + C), size(theta));
t = reshape(2 * etaA ./ (etaA .* B + C), size(theta));
end

function q = sqrt_lossy(z)
% Square root on the branch with imaginary part <= 0 (a lossy medium for exp(1j w t)).
q = sqrt(complex(z));
flip = imag(q) > 0;
q(flip) = -q(flip);
end
