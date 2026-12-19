function mask = peak_grouping(power, mask)
%PEAK_GROUPING  Keep only detections that are the largest cell of their 3 x 3 neighbourhood.
%   mask = mimo.frontend.peak_grouping(power, mask). One target spreads over a few
%   neighbouring cells; keeping the local maximum (mimo.frontend.local_maxima) turns that
%   blob into one detection.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    power double
    mask logical
end
mask = mask & mimo.frontend.local_maxima(power);
end
