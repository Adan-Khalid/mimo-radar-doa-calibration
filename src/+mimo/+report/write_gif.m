function write_gif(frames, file, delays)
%WRITE_GIF  Join PNG frames into an animated GIF that loops.
%   mimo.report.write_gif(frames, file, delays) reads the PNG files in the cell array
%   frames (all the same size), maps each to a 256-colour palette and writes an animated
%   GIF; delays (seconds) is a scalar or one value per frame.
n = numel(frames);
if isscalar(delays)
    delays = repmat(delays, 1, n);
end
if isfile(file)
    delete(file);
end
first = imread(frames{1});
for i = 1:n
    img = imread(frames{i});
    if ~isequal(size(img), size(first))
        error('mimo:report:frameSize', 'frame %d has another size than frame 1', i);
    end
    [ind, map] = rgb2ind(img(:, :, 1:3), 256, 'nodither');
    if i == 1
        imwrite(ind, map, file, 'gif', 'LoopCount', Inf, 'DelayTime', delays(i));
    else
        imwrite(ind, map, file, 'gif', 'WriteMode', 'append', 'DelayTime', delays(i));
    end
end
end
