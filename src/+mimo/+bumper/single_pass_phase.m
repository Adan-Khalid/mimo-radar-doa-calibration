function ph = single_pass_phase(epsR, thicknessM, freqHz)
%SINGLE_PASS_PHASE  Excess phase of one pass through a slab at normal incidence (radians).
%   ph = mimo.bumper.single_pass_phase(epsR, thicknessM, freqHz) is -k0 d (n - 1), with
%   n = sqrt(epsR): the extra delay of the wave inside the slab against free space,
%   ignoring the reflections at its faces. About -153 degrees for 2.92 mm of polypropylene
%   (epsR 2.47) at 76.5 GHz.
%   Theory: docs/01_theory.md, section 1.13.
c0 = 299792458;
ph = -2 * pi * freqHz / c0 * thicknessM * (sqrt(epsR) - 1);
end
