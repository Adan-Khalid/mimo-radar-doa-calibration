function S = dark_style()
%DARK_STYLE  The dark theme of the pictures that show the recorded moment.
%   S = mimo.report.dark_style() has the fields of mimo.report.figure_style that the shared
%   drawing functions use (surface, text, tick, muted, light, grid, dpi), the colours of the
%   baseline (base), of the method in focus (accent) and of one more method (second), and
%   heat, a 256-colour map from black over purple and orange to pale yellow for the power
%   maps (lighter means stronger, so it also reads in greyscale).
S.surface = hex('#0d1117');
S.text = hex('#f0f3f6');
S.tick = hex('#9aa7b4');
S.muted = hex('#6e7a87');
S.light = hex('#3a444f');
S.grid = hex('#222a33');
S.accent = hex('#f2a33a');
S.second = hex('#2f9e8f');
S.base = hex('#9aa7b4');
S.dpi = 150;
stops = {'#000004', '#1b0c41', '#4a0c6b', '#781c6d', '#a52c60', '#cf4446', '#ed6925', ...
    '#fb9b06', '#f7d13d', '#fcffa4'};
colours = cell2mat(cellfun(@hex, stops.', 'UniformOutput', false));
S.heat = interp1(linspace(0, 1, numel(stops)), colours, linspace(0, 1, 256));
end

function c = hex(s)
c = sscanf(s(2:end), '%2x').' / 255;
end
