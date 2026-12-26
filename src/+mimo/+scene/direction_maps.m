function maps = direction_maps(adc, settings, radar, chain, opts)
%DIRECTION_MAPS  Power over range and direction in one radar frame: angle FFT and SBL.
%   maps = mimo.scene.direction_maps(adc, settings, radar, chain) for one raw frame
%   (mimo.frontend.read_frame), the front-end settings, the radar settings and a calibration
%   chain (mimo.real.make_chain). The range and Doppler FFT turn the frame into cells with
%   one value per virtual antenna. In every cell that moves and is strong enough, the chain
%   is applied and both methods get the same snapshot: the Bartlett spectrum (the angle
%   FFT) and the SBL spectrum with a learned noise power. The spectra of the cells at one
%   range are added.
%   Options (name-value):
%     'rangeM'      [lowest, highest] range kept, metres ([0, Inf])
%     'staticBins'  Doppler bins at most this far from zero speed are left out (3)
%     'threshold'   smallest cell power, as a multiple of the median cell power (30)
%     'targets'     number of targets SBL assumes when it learns the noise power (2)
%     'stepDeg'     step of the angle grid, degrees (0.5)
%   maps is a struct: rangeM (column), angleDeg (row, -90 to 90), fft and sbl (range x
%   angle, linear power), cells (number of cells used).
%   Theory: docs/01_theory.md, sections 1.1, 1.5, 1.9 and 1.16.
arguments
    adc double
    settings struct
    radar struct
    chain struct
    opts.rangeM (1, 2) double = [0, Inf]
    opts.staticBins (1, 1) double {mustBeInteger, mustBeNonnegative} = 3
    opts.threshold (1, 1) double {mustBePositive} = 30
    opts.targets (1, 1) double {mustBeInteger, mustBePositive} = 2
    opts.stepDeg (1, 1) double {mustBePositive} = 0.5
end
[V, power] = mimo.frontend.range_doppler(adc, settings);
[nRange, nDoppler, nVirtual] = size(V);
rangeM = mimo.frontend.range_axis(radar, 'nFft', nRange);
cycles = mimo.frontend.doppler_cycles(nDoppler);
keep = rangeM >= opts.rangeM(1) & rangeM <= opts.rangeM(2);
moving = abs(cycles) * nDoppler > opts.staticBins + 0.5;
[iRange, iDoppler] = find(keep & moving & power > opts.threshold * median(power(:)));
cells = numel(iRange);
flat = reshape(V, [], nVirtual);
X = flat(iRange(:) + (iDoppler(:) - 1) * nRange, :).';
if cells > 0
    X = mimo.real.apply_chain(chain, X, reshape(cycles(iDoppler), 1, []));
end
grid = mimo.doa.grid_rad('stepDeg', opts.stepDeg);
manifold = mimo.array.ideal_manifold(mimo.array.ula(nVirtual));
[powerFft, powerSbl] = deal(zeros(nRange, numel(grid)));
for i = 1:cells
    r = iRange(i);
    powerFft(r, :) = powerFft(r, :) + mimo.doa.bartlett_spectrum(X(:, i), manifold, grid);
    res = mimo.doa.sbl(X(:, i), opts.targets, 'grid', grid, 'refine', false);
    powerSbl(r, :) = powerSbl(r, :) + res.spectrum;
end
maps = struct('rangeM', rangeM(keep), 'angleDeg', grid * (180 / pi), ...
    'fft', powerFft(keep, :), 'sbl', powerSbl(keep, :), 'cells', cells);
end
