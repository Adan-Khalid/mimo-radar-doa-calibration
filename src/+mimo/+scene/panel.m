function ax = panel(fig, S, scene, what, position, opts)
%PANEL  One panel of the recorded moment: the camera picture or a map from above.
%   ax = mimo.scene.panel(fig, S, scene, what, position) draws what = 'camera', 'fft' or
%   'sbl' of a scene (mimo.scene.read_scene) in the style S (mimo.report.dark_style) at the
%   given place in the figure (normalised units; the panel should come out square). The
%   maps look down on the road with the radar below the panel: strong is bright, and the
%   weakest shown power is spanDb below the strongest. Dashed lines mark the directions of
%   the camera labels, broken off around the echoes so that they hide nothing.
%   Options: 'title' (default per panel), 'fontSize' (14 points), 'spanDb' (20).
arguments
    fig
    S struct
    scene struct
    what {mustBeMember(what, {'camera', 'fft', 'sbl'})}
    position (1, 4) double
    opts.title = []
    opts.fontSize (1, 1) double = 14
    opts.spanDb (1, 1) double = 20
end
names = struct('camera', 'Camera', 'fft', 'Angle FFT', 'sbl', 'SBL');
label = opts.title;
if isempty(label)
    label = names.(what);
end
ax = axes(fig, 'Position', position);
hold(ax, 'on');
if strcmp(what, 'camera')
    image(ax, scene.camera, 'Interpolation', 'bilinear');
    [rows, columns, ~] = size(scene.camera);
    set(ax, 'YDir', 'reverse', 'XLim', [0.5, columns + 0.5], 'YLim', [0.5, rows + 0.5]);
else
    draw_map(ax, S, scene, what, opts);
end
set(ax, 'XTick', [], 'YTick', [], 'XColor', 'none', 'YColor', 'none');
text(ax, 0.035, 0.955, label, 'Units', 'normalized', 'FontSize', opts.fontSize, ...
    'FontWeight', 'bold', 'Color', S.text, 'VerticalAlignment', 'top', 'Interpreter', 'none');
end

function draw_map(ax, S, scene, what, opts)
% The map as seen from above, range rings, and the labelled directions.
halfWidth = 3.7;  % metres to each side; the panel shows 7.4 m by 7.4 m
[a, r] = meshgrid(scene.angleDeg, scene.rangeM);
db = max(scene.(what), -opts.spanDb);
surface(ax, r .* sind(a), r .* cosd(a), zeros(size(a)), db, 'EdgeColor', 'none', ...
    'FaceColor', 'interp');
colormap(ax, S.heat);
set(ax, 'Color', S.heat(1, :), 'CLim', [-opts.spanDb, 0], 'XLim', [-halfWidth, halfWidth], ...
    'YLim', [6.3, 6.3 + 2 * halfWidth]);
arc = -40:40;
for ring = [8, 10, 12]
    plot(ax, ring * sind(arc), ring * cosd(arc), 'Color', [S.text, 0.22], 'LineWidth', 0.6);
    if ring ~= 10  % this ring runs through the echoes
        text(ax, 0, ring + 0.07, sprintf('%g m', ring), 'Color', S.tick, 'FontSize', ...
            0.6 * opts.fontSize, 'HorizontalAlignment', 'center', 'VerticalAlignment', ...
            'bottom', 'Interpreter', 'none');
    end
end
for i = 1:numel(scene.info.labels)
    d = scene.info.labels(i).direction_deg;
    for part = [0, 11.1; 8.9, 12.2]  % from and to, metres
        plot(ax, part * sind(d), part * cosd(d), '--', 'Color', S.text, 'LineWidth', 1);
    end
    text(ax, 12.65 * sind(d), 12.65 * cosd(d), sprintf('%+.0f%s', d, char(176)), 'Color', ...
        S.text, 'FontSize', 0.75 * opts.fontSize, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle', 'Interpreter', 'none');
end
end
