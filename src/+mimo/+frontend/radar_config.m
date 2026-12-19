function radar = radar_config(file)
%RADAR_CONFIG  Chirp, frame and antenna settings of the recordings, with the derived limits.
%   radar = mimo.frontend.radar_config() reads configs/radar.json.
%   radar = mimo.frontend.radar_config(file) reads another JSON file with the same keys.
%   Fields from the file (SI units):
%     startFrequencyHz, slopeHzPerS, adcSamples, sampleRateHz, complexSamples,
%     chirpDurationS (one chirp of one transmitter), loops, framePeriodS, nTx, nRx,
%     rxSpacingWavelengths, c (speed of light), bandwidthHz (NaN when the file has no
%     bandwidth_hz; no derived value uses it)
%   Derived fields:
%     samplingTimeS        adcSamples / sampleRateHz
%     sampledBandwidthHz   slopeHzPerS * samplingTimeS (sets the range resolution)
%     centerFrequencyHz    startFrequencyHz + sampledBandwidthHz / 2 (sampling assumed to
%                          start with the ramp)
%     wavelengthM          c / centerFrequencyHz
%     chirpRepetitionS     nTx * chirpDurationS (between two chirps of one transmitter)
%     nVirtual             nTx * nRx
%     rangeResolutionM     c / (2 sampledBandwidthHz)
%     maxBeatFrequencyHz   sampleRateHz for complex samples, sampleRateHz / 2 for real ones
%     maxRangeM            c maxBeatFrequencyHz / (2 slopeHzPerS)
%     speedResolutionMps   wavelengthM / (2 loops chirpRepetitionS)
%     maxSpeedMps          wavelengthM / (4 chirpRepetitionS)
%     angleResolutionDeg   1 / (nVirtual rxSpacingWavelengths) radians, in degrees
%     maxAngleDeg          asin(min(1, 1 / (2 rxSpacingWavelengths))), in degrees
%     activeTimeS          loops nTx chirpDurationS (chirp time per frame)
%     dutyCycle            activeTimeS / framePeriodS
%     frameBytes           raw bytes per frame with 16-bit I and Q words
%     frameShape           [adcSamples loops nRx nTx], the stored order of one frame
%   Theory: docs/01_theory.md, section 1.1.
arguments
    file {mustBeTextScalar} = fullfile(mimo.util.repo_root(), 'configs', 'radar.json')
end
j = mimo.util.read_json(file);
radar = struct();
radar.startFrequencyHz = double(j.start_frequency_hz);
radar.bandwidthHz = NaN;
if isfield(j, 'bandwidth_hz')
    radar.bandwidthHz = double(j.bandwidth_hz);
end
radar.slopeHzPerS = double(j.slope_hz_per_s);
radar.chirpDurationS = double(j.chirp_duration_s);
radar.adcSamples = double(j.adc_samples);
radar.sampleRateHz = double(j.sample_rate_hz);
radar.complexSamples = logical(j.complex_samples);
radar.loops = double(j.loops);
radar.framePeriodS = double(j.frame_period_s);
radar.nTx = double(j.n_tx);
radar.nRx = double(j.n_rx);
radar.rxSpacingWavelengths = double(j.rx_spacing_wavelengths);
radar.c = 299792458;
if isfield(j, 'speed_of_light_m_per_s')
    radar.c = double(j.speed_of_light_m_per_s);
end

% Sampling and sweep
radar.samplingTimeS = radar.adcSamples / radar.sampleRateHz;
radar.sampledBandwidthHz = radar.slopeHzPerS * radar.samplingTimeS;
radar.centerFrequencyHz = radar.startFrequencyHz + 0.5 * radar.sampledBandwidthHz;
radar.wavelengthM = radar.c / radar.centerFrequencyHz;
radar.chirpRepetitionS = radar.nTx * radar.chirpDurationS;
radar.nVirtual = radar.nTx * radar.nRx;

% Range
radar.rangeResolutionM = radar.c / (2 * radar.sampledBandwidthHz);
if radar.complexSamples
    radar.maxBeatFrequencyHz = radar.sampleRateHz;
else
    radar.maxBeatFrequencyHz = 0.5 * radar.sampleRateHz;
end
radar.maxRangeM = radar.c * radar.maxBeatFrequencyHz / (2 * radar.slopeHzPerS);

% Speed
radar.speedResolutionMps = radar.wavelengthM / (2 * radar.loops * radar.chirpRepetitionS);
radar.maxSpeedMps = radar.wavelengthM / (4 * radar.chirpRepetitionS);

% Angle
radar.angleResolutionDeg = (1 / (radar.nVirtual * radar.rxSpacingWavelengths)) * (180 / pi);
radar.maxAngleDeg = asin(min(1, 0.5 / radar.rxSpacingWavelengths)) * (180 / pi);

% Timing and data
radar.activeTimeS = radar.loops * radar.nTx * radar.chirpDurationS;
radar.dutyCycle = radar.activeTimeS / radar.framePeriodS;
words = 1;
if radar.complexSamples
    words = 2;
end
radar.frameBytes = radar.adcSamples * radar.loops * radar.nRx * radar.nTx * words * 2;
radar.frameShape = [radar.adcSamples, radar.loops, radar.nRx, radar.nTx];
if isfield(j, 'frame_shape') && ~isequal(double(j.frame_shape(:).'), radar.frameShape)
    error('mimo:frontend:frameShape', ...
        'frame_shape %s in %s does not match [adc_samples loops n_rx n_tx] = %s', ...
        mat2str(j.frame_shape(:).'), file, mat2str(radar.frameShape));
end
end
