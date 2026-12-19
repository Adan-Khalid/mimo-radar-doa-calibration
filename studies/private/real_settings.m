function s = real_settings(mode)
%REAL_SETTINGS  Fixed numbers of the studies on the recordings, in one place.
%   s = real_settings(mode) returns a struct for mode 'quick' or 'full':
%     seed                 base seed (2026). Every bootstrap and every pair draw uses its
%                          own stream, trial_stream(seed + offset, 1), with the offset named
%                          in the study that uses it
%     nBoot                resamples of every recording bootstrap: 2000 ('full'), 200
%                          ('quick')
%     shifts               assumed distances between the two transmitters for the geometry
%                          check (half wavelengths)
%     classes              road-user classes reported on their own: class code, name in
%                          the tables, name in the figures
%     errorEdgesDeg        bins of label azimuth for the error against angle (10 degrees,
%                          -50 to 50)
%     pairMinSnrDb         detections that may form a two-object pair: SNR at least 20 dB
%     pairSeparationsDeg   label separations of the two-object pairs
%     pairTolDeg           a pair belongs to a separation when its label separation is
%                          within this of it
%     pairsPerSeparation   pairs per separation: 100 ('full'), 10 ('quick', trials_for)
%     pairTries            at most pairTries draws per pair wanted
%     demoCandidates       candidate pairs drawn per separation for the demo pairs
%     heroSepDeg           separation of the hero example
%     mismatch             the receiver check: minSnrDb, maxAbsAzDeg (the detections used)
%                          and c1SpanRad (criterion C1), fixed before it was run
%     quantiles            the 401 probabilities of the error quantile table
%     rowsPerJob           snapshots per estimation job: 500 ('full'), 50 ('quick')
%     quickRowStep         the quick run scores every 10th row (a dry run of the code)
%   These numbers were fixed before the test days were scored. The calibration choices
%   themselves are in configs/frozen_choices.json.
arguments
    mode (1, :) char {mustBeMember(mode, {'quick', 'full'})}
end
full = strcmp(mode, 'full');
s = struct();
s.seed = 2026;
s.nBoot = 200;
if full
    s.nBoot = 2000;
end
s.shifts = 1:6;
s.classes = {0, 'pedestrian', 'Pedestrian'; 80, 'cyclist', 'Cyclist'; 2, 'car', 'Car'};
s.errorEdgesDeg = -50:10:50;
s.pairMinSnrDb = 20;
s.pairSeparationsDeg = [2, 4, 6, 8, 10, 12, 14, 16, 20];
s.pairTolDeg = 1;
s.pairsPerSeparation = trials_for(mode, 100);
s.pairTries = 200;
s.demoCandidates = 60;
s.heroSepDeg = 10;
s.mismatch = struct('minSnrDb', 20, 'maxAbsAzDeg', 40, 'c1SpanRad', 0.15);
s.quantiles = (0:400) / 400;
s.rowsPerJob = 50;
if full
    s.rowsPerJob = 500;
end
s.quickRowStep = 10;
end
