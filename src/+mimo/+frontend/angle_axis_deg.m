function az = angle_axis_deg(nFft, opts)
%ANGLE_AXIS_DEG  Azimuth in degrees of each shifted angle-FFT bin, as a row.
%   az = mimo.frontend.angle_axis_deg(nFft) is mimo.frontend.bin_to_azimuth_deg(1:nFft,
%   nFft): asin of the phase step per antenna over the spacing, clipped to +-90 degrees.
%   Option 'spacingWavelengths' (default 0.5). Positive azimuth is towards +x.
%   Theory: docs/01_theory.md, section 1.5.
arguments
    nFft (1, 1) double {mustBeInteger, mustBePositive}
    opts.spacingWavelengths (1, 1) double = 0.5
end
u = mimo.frontend.doppler_cycles(nFft) / opts.spacingWavelengths;
u(u > 1) = 1;
u(u < -1) = -1;
az = asin(u) * (180 / pi);
end
