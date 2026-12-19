function points = detections_to_points(rdVirtual, power, noise, mask, radar, opts)
%DETECTIONS_TO_POINTS  Points with range, speed, azimuth and position from CFAR detections.
%   points = mimo.frontend.detections_to_points(rdVirtual, power, noise, mask, radar)
%     rdVirtual   range bins x Doppler bins x virtual antennas, Doppler axis shifted
%     power, noise, mask   range bins x Doppler bins (mimo.frontend.os_cfar_2d)
%     radar       mimo.frontend.radar_config()
%   returns a table with one row per detection, ordered by range bin, then Doppler bin:
%     frame, range_m, azimuth_deg, speed_mps, x_m, y_m, snr_db, range_bin, doppler_bin
%   range_bin and doppler_bin are 1-based indices into the maps (0-based bin = index - 1).
%   For each detection, a parabola through the neighbouring cells (in dB) refines range and
%   speed (cells on the first or last range bin are not refined in range; Doppler wraps
%   around), the virtual-array values of the cell go through the zero-padded angle FFT,
%   and a parabola refines the angle peak. x_m = range sin(azimuth), y_m = range
%   cos(azimuth); snr_db = 10 log10(power / noise).
%   Options (name-value):
%     'angleNfft' (64), 'angleWindow' ('rect')   angle FFT (mimo.frontend.angle_fft)
%     'tdmCorrection' (false)   undo the TDM motion phase with the measured Doppler
%                               (mimo.frontend.tdm_phasor) before the angle FFT
%     'interpolate' (true)      parabolic refinement of range, speed and angle
%     'frame' (0)               frame number written into the table
%     'couplingCorrection' (false)  remove the range shift speed fc / S caused by the
%                                   target's own Doppler frequency (about 3.7 mm per m/s)
%     'tx2PhaseOffsetRad' (0)   fixed phase of the second transmitter's half of the virtual
%                               array, removed before the angle FFT
%   Theory: docs/01_theory.md, sections 1.1 and 1.3.
arguments
    rdVirtual
    power double
    noise double
    mask logical
    radar struct
    opts.angleNfft (1, 1) double {mustBeInteger, mustBePositive} = 64
    opts.angleWindow {mustBeTextScalar} = 'rect'
    opts.tdmCorrection (1, 1) logical = false
    opts.interpolate (1, 1) logical = true
    opts.frame (1, 1) double = 0
    opts.couplingCorrection (1, 1) logical = false
    opts.tx2PhaseOffsetRad (1, 1) double = 0
end
names = {'frame', 'range_m', 'azimuth_deg', 'speed_mps', 'x_m', 'y_m', 'snr_db', ...
    'range_bin', 'doppler_bin'};
[nR, nD, nV] = size(rdVirtual);
[di, ri] = find(mask.');   % row-major order: by range bin, then Doppler bin
nDet = numel(ri);
if nDet == 0
    points = array2table(zeros(0, numel(names)), 'VariableNames', names);
    return
end

logp = 10 * log10(power + 1e-12);
at = sub2ind([nR, nD], ri, di);
if opts.interpolate
    up = sub2ind([nR, nD], max(ri - 1, 1), di);
    down = sub2ind([nR, nD], min(ri + 1, nR), di);
    dr = mimo.frontend.parabolic_offset(logp(up), logp(at), logp(down));
    dr(ri == 1 | ri == nR) = 0;
    left = sub2ind([nR, nD], ri, mod(di - 2, nD) + 1);
    right = sub2ind([nR, nD], ri, mod(di, nD) + 1);
    dd = mimo.frontend.parabolic_offset(logp(left), logp(at), logp(right));
else
    dr = zeros(nDet, 1);
    dd = zeros(nDet, 1);
end

rangeBinM = radar.c * radar.sampleRateHz / (2 * radar.slopeHzPerS * nR);
rangeM = (ri - 1 + dr) * rangeBinM;
cycles = (di - 1 + dd - floor(nD / 2)) / nD;
speed = cycles * radar.wavelengthM / (2 * radar.chirpRepetitionS);
if opts.couplingCorrection
    rangeM = rangeM - speed * radar.centerFrequencyHz / radar.slopeHzPerS;
end

cube = reshape(rdVirtual, nR * nD, nV);
vec = cube(at, :);
if opts.tdmCorrection
    vec = vec .* mimo.frontend.tdm_phasor(cycles, radar.nTx, radar.nRx);
end
if opts.tx2PhaseOffsetRad ~= 0
    vec(:, radar.nRx + 1:end) = vec(:, radar.nRx + 1:end) * exp(-1j * opts.tx2PhaseOffsetRad);
end
spec = 10 * log10(abs(mimo.frontend.angle_fft(vec, 'nFft', opts.angleNfft, ...
    'window', opts.angleWindow)).^2 + 1e-12);
[~, peakBin] = max(spec, [], 2);
if opts.interpolate
    rows = (1:nDet).';
    sl = spec(sub2ind(size(spec), rows, mod(peakBin - 2, opts.angleNfft) + 1));
    sc = spec(sub2ind(size(spec), rows, peakBin));
    sr = spec(sub2ind(size(spec), rows, mod(peakBin, opts.angleNfft) + 1));
    da = mimo.frontend.parabolic_offset(sl, sc, sr);
else
    da = zeros(nDet, 1);
end
az = mimo.frontend.bin_to_azimuth_deg(peakBin + da, opts.angleNfft, ...
    'spacingWavelengths', radar.rxSpacingWavelengths);

noiseAt = noise(at);
noiseAt(noiseAt < 1e-12) = 1e-12;
snr = 10 * log10(power(at) ./ noiseAt);
azRad = az * (pi / 180);
points = table(repmat(opts.frame, nDet, 1), rangeM, az, speed, rangeM .* sin(azRad), ...
    rangeM .* cos(azRad), snr, ri, di, 'VariableNames', names);
end
