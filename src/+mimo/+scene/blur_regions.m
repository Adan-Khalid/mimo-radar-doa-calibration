function out = blur_regions(img, regions, sigma)
%BLUR_REGIONS  Blur ellipses of an image, used on the faces in a camera picture.
%   out = mimo.scene.blur_regions(img, regions, sigma) for an 8-bit image (rows x columns x
%   channels) and one row per ellipse, [x, y, half-width, half-height] in pixels counted
%   from 0 at the top left corner. Inside an ellipse the image is replaced by its Gaussian
%   blur with standard deviation sigma pixels; the change fades out between 1 and 1.3 times
%   the half-widths, and the rest of the image stays as it is.
arguments
    img uint8
    regions (:, 4) double
    sigma (1, 1) double {mustBePositive}
end
[rows, columns, channels] = size(img);
t = -ceil(3 * sigma):ceil(3 * sigma);
k = exp(-t.^2 / (2 * sigma^2));
% Near the border only the weights that fall inside the image count, so divide by their sum.
total = conv2(k, k, ones(rows, columns), 'same');
[x, y] = meshgrid(0:columns - 1, 0:rows - 1);
weight = zeros(rows, columns);
for i = 1:size(regions, 1)
    e = regions(i, :);
    distance = hypot((x - e(1)) / e(3), (y - e(2)) / e(4));
    weight = max(weight, min(1, max(0, (1.3 - distance) / 0.3)));
end
out = img;
for c = 1:channels
    v = double(img(:, :, c));
    out(:, :, c) = uint8((1 - weight) .* v + weight .* conv2(k, k, v, 'same') ./ total);
end
end
