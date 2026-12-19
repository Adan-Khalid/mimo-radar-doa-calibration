function [points, rdVirtual, power, noise, mask] = process_frame(adc, radar, settings, opts)
%PROCESS_FRAME  The front end for one frame: raw ADC samples in, points out.
%   [points, rdVirtual, power, noise, mask] = mimo.frontend.process_frame(adc, radar,
%   settings) with adc samples x loops x RX x TX (mimo.frontend.read_frame), radar from
%   mimo.frontend.radar_config and settings from mimo.frontend.load_settings:
%     1. range and Doppler FFT on the virtual array, power map (mimo.frontend.range_doppler)
%     2. OS-CFAR on the power map with K = radar.nVirtual channels
%        (mimo.frontend.os_cfar_2d); with peak grouping on, the order statistic is computed
%        only at the local maxima, which gives the same points
%     3. detections closer than settings.minRangeM are dropped
%     4. peak grouping (mimo.frontend.peak_grouping), when settings.peakGrouping
%     5. points (mimo.frontend.detections_to_points)
%   Outputs: points (table), rdVirtual (range x Doppler x virtual antennas), power, noise
%   (CFAR noise level, NaN where it was not computed) and mask (final detections), the
%   last three range bins x Doppler bins.
%   Option 'frame' (default 0): frame number written into the points.
%   Only settings.cfar = 'os' is implemented.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    adc
    radar struct
    settings struct
    opts.frame (1, 1) double = 0
end
[rdVirtual, power] = mimo.frontend.range_doppler(adc, settings);
switch lower(char(settings.cfar))
    case 'os'
        candidates = [];
        if settings.peakGrouping
            candidates = mimo.frontend.local_maxima(power);
        end
        [mask, ~, noise] = mimo.frontend.os_cfar_2d(power, 'guard', settings.guard, ...
            'train', settings.train, 'pfa', settings.pfa, 'nChannels', radar.nVirtual, ...
            'rankFraction', settings.osRankFraction, 'candidates', candidates);
    otherwise
        error('mimo:frontend:cfar', 'CFAR ''%s'' is not implemented, use os', ...
            char(settings.cfar));
end
r = mimo.frontend.range_axis(radar, 'nFft', size(power, 1));
mask(r < settings.minRangeM, :) = false;
if settings.peakGrouping
    mask = mimo.frontend.peak_grouping(power, mask);
end
points = mimo.frontend.detections_to_points(rdVirtual, power, noise, mask, radar, ...
    'angleNfft', settings.angleNfft, 'angleWindow', settings.angleWindow, ...
    'tdmCorrection', settings.tdmCorrection, 'interpolate', settings.interpolate, ...
    'frame', opts.frame, 'couplingCorrection', settings.couplingCorrection, ...
    'tx2PhaseOffsetRad', settings.tx2PhaseOffsetRad);
end
