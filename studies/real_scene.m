function files = real_scene(mode, outRoot, part, action)
%REAL_SCENE  One recorded moment for the README picture and the social preview.
%   real_scene(mode, outRoot, 'all') takes the frame named in configs/scene.json, on a
%   tuning day: two people walking side by side. It computes the power over range and
%   direction with the angle FFT and with SBL, both on the same calibrated snapshots
%   (mimo.scene.direction_maps with the frozen chain), and writes to outRoot/real:
%     scene_maps.csv    range_m, direction_deg, fft_power and sbl_power, each relative to
%                       its own largest value
%     scene_camera.png  the camera picture of the same frame number, cropped, with the
%                       faces blurred (mimo.scene.blur_regions)
%     scene.json        the recording, the settings, the labelled people, and the strongest
%                       directions of each map added over range
%   It is an illustration: no result, choice or score uses it, and a frame of a test day is
%   refused. Only the three files of that frame are read, or downloaded by byte range
%   (studies/private/scene_files.m).
%   files = real_scene(mode, outRoot, 'all', 'list') lists the outputs without running.
arguments
    mode (1, :) char = 'full' %#ok<INUSA>
    outRoot (1, :) char = fullfile(mimo.util.repo_root(), 'reports')
    part (1, :) char = 'all'
    action (1, :) char = 'run'
end
if ~strcmp(part, 'all')
    error('real_scene:part', 'real_scene has one part, ''all''');
end
[listOnly, files] = list_or_run(outRoot, 'real', ...
    {'scene_maps.csv', 'scene_camera.png', 'scene.json'}, action);
if listOnly
    return
end
cfg = mimo.util.config('scene');
if ~strcmp(mimo.frontend.split_of(cfg.recording), 'tuning')
    error('real_scene:split', '%s is not a recording of a tuning day', cfg.recording);
end
chain = real_frozen_chain(fullfile(outRoot, 'real', 'frozen_chain.json'), ...
    mimo.util.config('frozen_choices'));
[source, cleaner] = scene_files(cfg.recording, cfg.frame); %#ok<ASGLU>

settings = mimo.frontend.load_settings();
settings.rangeNfft = cfg.range_nfft;
maps = mimo.scene.direction_maps(mimo.frontend.read_frame(source.radar), settings, ...
    mimo.frontend.radar_config(), chain, 'rangeM', cfg.range_m(:).', ...
    'staticBins', cfg.static_bins, 'threshold', cfg.threshold, 'targets', cfg.targets, ...
    'stepDeg', cfg.step_deg);
if maps.cells == 0
    error('real_scene:empty', 'no moving cell is above the threshold');
end
shown = abs(maps.angleDeg) <= cfg.limit_deg + 1e-6;
[angleDeg, rangeM] = meshgrid(round(maps.angleDeg(shown), 6), round(maps.rangeM, 4));
relative = @(p) reshape(round(p(:, shown) / max(max(p(:, shown))), 6), [], 1);
T = table(rangeM(:), angleDeg(:), relative(maps.fft), relative(maps.sbl), ...
    'VariableNames', {'range_m', 'direction_deg', 'fft_power', 'sbl_power'});

img = mimo.scene.blur_regions(imread(source.camera), cfg.faces_px, cfg.face_blur_px);
c = cfg.crop_px;
img = img(c(2) + (1:c(4)), c(1) + (1:c(3)), :);

labels = mimo.frontend.read_labels(source.labels);
[labelRange, labelDirection] = mimo.frontend.label_range_azimuth(labels);
[~, order] = sort(labelDirection);
people = struct('class_code', num2cell(labels.cls(order)), 'range_m', ...
    num2cell(round(labelRange(order), 2)), 'direction_deg', ...
    num2cell(round(labelDirection(order), 2)));
info = struct('recording', cfg.recording, 'frame', cfg.frame, 'day', ...
    mimo.frontend.sequence_day(cfg.recording), 'split', 'tuning', 'use', ...
    'illustration only: no result, choice or score uses this frame', 'cells', maps.cells, ...
    'labels', people, 'fft_peaks', strongest(maps.angleDeg, sum(maps.fft, 1)), ...
    'sbl_peaks', strongest(maps.angleDeg, sum(maps.sbl, 1)), 'camera_source', ...
    ['Gao et al., Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection, ', ...
    'CC BY 4.0, cropped, faces blurred']);
mimo.report.write_table(T, files{1});
imwrite(img, files{2});
mimo.report.write_json(info, files{3});
fprintf('real_scene: %s frame %d, %d cells, labels at %s deg\n', cfg.recording, cfg.frame, ...
    maps.cells, strjoin(compose('%.1f', [people.direction_deg]), ' and '));
end

function peaks = strongest(angleDeg, power)
% The four largest local maxima of a spectrum: direction and level below the largest, dB.
k = mimo.doa.local_maxima(power);
[~, order] = sort(power(k), 'descend');
k = k(order(1:min(4, numel(order))));
peaks = struct('direction_deg', num2cell(round(angleDeg(k), 2)), 'level_db', ...
    num2cell(round(10 * log10(power(k) / max(power)), 1)));
end
