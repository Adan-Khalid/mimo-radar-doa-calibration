function scene = read_scene(folder)
%READ_SCENE  The recorded moment that studies/real_scene.m saved, for drawing.
%   scene = mimo.scene.read_scene(folder) reads scene.json, scene_maps.csv and
%   scene_camera.png and returns a struct: info (the content of scene.json), camera (the
%   picture), rangeM (column), angleDeg (row), fft and sbl (range x angle, dB relative to
%   the strongest point of each map; -Inf where a map holds no power).
arguments
    folder (1, :) char
end
scene = struct('info', mimo.util.read_json(fullfile(folder, 'scene.json')), ...
    'camera', imread(fullfile(folder, 'scene_camera.png')));
T = mimo.report.read_table(fullfile(folder, 'scene_maps.csv'));
[scene.rangeM, ~, row] = unique(T.range_m);
[angleDeg, ~, column] = unique(T.direction_deg);
scene.angleDeg = angleDeg.';
for name = {'fft', 'sbl'}
    p = accumarray([row, column], T.([name{1}, '_power']));
    scene.(name{1}) = 10 * log10(p / max(p(:)));
end
end
