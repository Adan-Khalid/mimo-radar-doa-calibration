function [fig, tl] = new_figure(S, widthPx, heightPx, nRows, nCols)
%NEW_FIGURE  A figure of an exact size in screen pixels with a tiled layout.
%   [fig, tl] = mimo.report.new_figure(S, widthPx, heightPx, nRows, nCols) opens an
%   undocked figure (a docked figure ignores its Position, which would change the saved
%   size) on the style's surface colour, with a compact nRows x nCols tiled layout.
%   Saved at S.dpi with mimo.report.save_figure, a figure of widthPx screen pixels comes
%   out about widthPx * S.dpi / 96 pixels wide.
fig = figure('WindowStyle', 'normal', 'Units', 'pixels', 'Color', S.surface, ...
    'InvertHardcopy', 'off', 'Tag', 'mimo-figure');
fig.Position = [20, 20, widthPx, heightPx];
tl = tiledlayout(fig, nRows, nCols, 'TileSpacing', 'compact', 'Padding', 'compact');
end
