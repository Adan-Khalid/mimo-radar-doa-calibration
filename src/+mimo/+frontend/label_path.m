function file = label_path(seqDir, frame)
%LABEL_PATH  Label file of one frame: <seqDir>/text_labels/<frame, 10 digits>.csv.
%   file = mimo.frontend.label_path(seqDir, frame), for example frame 3 ->
%   text_labels/0000000003.csv.
arguments
    seqDir {mustBeTextScalar}
    frame (1, 1) double {mustBeInteger, mustBeNonnegative}
end
file = fullfile(seqDir, 'text_labels', sprintf('%010d.csv', frame));
end
