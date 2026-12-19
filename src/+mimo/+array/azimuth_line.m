function idx = azimuth_line(arr)
%AZIMUTH_LINE  Virtual antennas at elevation 0, sorted by horizontal position.
%   idx = mimo.array.azimuth_line(arr) returns their indices (column, 1-based); ties keep
%   the transmitter-major order.
v = arr.virtual;
on = find(abs(v(:, 2)) < 1e-9);
[~, order] = sort(v(on, 1));
idx = on(order);
end
