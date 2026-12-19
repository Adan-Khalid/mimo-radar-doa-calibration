function L = layer(epsR, thicknessM)
%LAYER  One dielectric layer of a bumper, as a struct.
%   L = mimo.bumper.layer(epsR, thicknessM) with relative permittivity epsR (complex,
%   eps' - 1j eps'' for a lossy layer with time dependence exp(1j w t)) and thickness in
%   metres. Several layers form a struct array, ordered as the wave meets them.
%   Theory: docs/01_theory.md, section 1.13.
L = struct('epsR', complex(double(epsR)), 'thicknessM', double(thicknessM));
end
