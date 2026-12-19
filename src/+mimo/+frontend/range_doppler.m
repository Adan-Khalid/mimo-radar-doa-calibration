function [rdVirtual, power] = range_doppler(adc, settings)
%RANGE_DOPPLER  Range and Doppler FFT of one frame, on the virtual array, and its power map.
%   [rdVirtual, power] = mimo.frontend.range_doppler(adc, settings) with adc samples x
%   loops x RX x TX (mimo.frontend.read_frame) and settings from
%   mimo.frontend.load_settings:
%     1. range FFT (settings.rangeWindow, settings.rangeNfft)
%     2. optional static clutter removal (settings.removeStatic): the mean over the loops
%        of every range bin and channel is subtracted, which removes zero Doppler
%     3. Doppler FFT (settings.dopplerWindow, settings.dopplerNfft), zero speed centred
%     4. virtual array (mimo.frontend.virtual_array)
%   rdVirtual is range bins x Doppler bins x virtual antennas, power the non-coherent sum
%   of |x|^2 over the virtual antennas (range bins x Doppler bins).
%   Theory: docs/01_theory.md, sections 1.1 and 1.2.
arguments
    adc
    settings struct
end
rc = mimo.frontend.range_fft(adc, 'window', settings.rangeWindow, 'nFft', settings.rangeNfft);
if settings.removeStatic
    rc = rc - mean(rc, 2);
end
rdVirtual = mimo.frontend.virtual_array(mimo.frontend.doppler_fft(rc, ...
    'window', settings.dopplerWindow, 'nFft', settings.dopplerNfft));
power = mimo.frontend.power_map(rdVirtual);
end
