function ok = is_image(file)
%IS_IMAGE  True when file exists, is not empty and reads as an image of at least 2 x 2.
ok = false;
info = dir(file);
if isempty(info) || info.bytes == 0
    return
end
try
    img = imread(file);
    ok = size(img, 1) >= 2 && size(img, 2) >= 2;
catch
    ok = false;
end
end
