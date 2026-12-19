function R = ratios(V, A)
%RATIOS  Per-antenna response ratio v_m / a_m, normalised per angle by its antenna mean.
%   R = mimo.calib.ratios(V, A) for measured responses V and ideal steering vectors A (both
%   M x angles). Dividing by the mean over antennas removes the common complex factor of
%   each angle (the unknown amplitude of a calibration measurement), which carries no
%   direction information.
%   Theory: docs/01_theory.md, section 1.14.
R = V ./ A;
R = R ./ mean(R, 1);
end
