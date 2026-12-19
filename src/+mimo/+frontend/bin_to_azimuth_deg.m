function az = bin_to_azimuth_deg(bin, nFft, opts)
%BIN_TO_AZIMUTH_DEG  Azimuth in degrees of a (fractional) shifted angle-FFT bin.
%   az = mimo.frontend.bin_to_azimuth_deg(bin, nFft) for 1-based bins of
%   mimo.frontend.angle_fft: the phase step between antennas is
%   (bin - 1 - floor(nFft / 2)) / nFft cycles, which is spacing sin(azimuth), so
%       az = asin((bin - 1 - floor(nFft / 2)) / nFft / spacing), clipped to +-90 degrees.
%   The centre bin floor(nFft / 2) + 1 is 0 degrees; bin - 1 is the 0-based bin.
%   Option 'spacingWavelengths' (default 0.5): antenna spacing in wavelengths.
%   Positive azimuth is towards +x.
%   Theory: docs/01_theory.md, sections 1.1 and 1.5.
arguments
    bin double
    nFft (1, 1) double {mustBeInteger, mustBePositive}
    opts.spacingWavelengths (1, 1) double = 0.5
end
u = (bin - 1 - floor(nFft / 2)) / nFft / opts.spacingWavelengths;
u(u > 1) = 1;
u(u < -1) = -1;
az = asin(u) * (180 / pi);
end
