function adc = read_frame(file)
%READ_FRAME  One recorded radar frame, as stored: samples x chirp loops x RX x TX.
%   adc = mimo.frontend.read_frame(file) reads the variable adcData of one radar_raw_frame
%   MAT file and returns it as complex double, in the stored order (128 x 255 x 4 x 2 for
%   the recordings: fast-time samples, chirp loops, receivers, transmitters).
%   Theory: docs/01_theory.md, section 1.1.
arguments
    file {mustBeTextScalar}
end
if ~isfile(file)
    error('mimo:frontend:noFile', 'frame file not found: %s', file);
end
s = load(file, 'adcData');
if ~isfield(s, 'adcData')
    error('mimo:frontend:badFrame', '%s: no variable adcData', file);
end
if ndims(s.adcData) ~= 4
    error('mimo:frontend:badFrame', '%s: expected a 4-D adcData array, got size %s', file, ...
        mat2str(size(s.adcData)));
end
adc = complex(double(s.adcData));
end
