function [r, az] = label_range_azimuth(labels)
%LABEL_RANGE_AZIMUTH  Range (m) and azimuth (degrees) of labelled positions.
%   [r, az] = mimo.frontend.label_range_azimuth(labels) for a table with columns px
%   (lateral, positive towards +x) and py (forward): r = hypot(px, py) and
%   az = atan2(px, py) in degrees, positive towards +x like the radar's azimuth.
%   Theory: docs/01_theory.md, section 1.1.
arguments
    labels table
end
r = hypot(labels.px, labels.py);
az = atan2(labels.px, labels.py) * (180 / pi);
end
