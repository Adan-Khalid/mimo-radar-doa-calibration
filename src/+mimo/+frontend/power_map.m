function p = power_map(rdCube)
%POWER_MAP  Non-coherent sum of |x|^2 over all channels: the range x Doppler power map.
%   p = mimo.frontend.power_map(rdCube) sums over every dimension after the second, so it
%   takes range x Doppler x RX x TX or range x Doppler x virtual antennas.
%   Theory: docs/01_theory.md, section 1.1.
sz = size(rdCube);
p = sum(abs(reshape(rdCube, sz(1), sz(2), [])).^2, 3);
end
