function file = save_exact(fig, file, widthPx, heightPx)
%SAVE_EXACT  Save a figure as a PNG of an exact pixel size (GIF frames, social preview).
%   mimo.report.save_exact(fig, file, widthPx, heightPx) exports the whole figure at the
%   resolution that gives widthPx, then checks the size. A result within one pixel per
%   side is fitted to the exact size by cropping or repeating the last row or column; any
%   other size, or a figure whose aspect ratio is more than 1 % off, is an error: the
%   figure must be drawn at the right shape, never stretched.
file = char(file);
fig.Units = 'pixels';
pos = fig.Position;
want = widthPx / heightPx;
if abs(pos(3) / pos(4) - want) > 0.01 * want
    error('mimo:report:aspect', ...
        'figure is %d x %d px, which does not have the aspect of %d x %d', ...
        round(pos(3)), round(pos(4)), widthPx, heightPx);
end
ppi = get(groot, 'ScreenPixelsPerInch');
res = widthPx * ppi / pos(3);
folder = fileparts(file);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
if isfile(file)
    delete(file);
end
drawnow;
exportgraphics(fig, file, 'Resolution', res, 'Padding', 'figure');
if ~mimo.report.is_image(file)
    error('mimo:report:emptyFigure', 'export of %s gave no image', file);
end
img = imread(file);
[h, w, ~] = size(img);
if h == heightPx && w == widthPx
    return
end
if abs(h - heightPx) > 1 || abs(w - widthPx) > 1
    error('mimo:report:size', '%s came out %d x %d instead of %d x %d', file, w, h, ...
        widthPx, heightPx);
end
imwrite(fit_one_pixel(img, heightPx, widthPx), file);
end

function out = fit_one_pixel(img, heightPx, widthPx)
% Crop or repeat the last row or column; the size is at most one pixel off per side.
out = img(1:min(end, heightPx), 1:min(end, widthPx), :);
if size(out, 1) < heightPx
    out(end + 1, :, :) = out(end, :, :);
end
if size(out, 2) < widthPx
    out(:, end + 1, :) = out(:, end, :);
end
end
