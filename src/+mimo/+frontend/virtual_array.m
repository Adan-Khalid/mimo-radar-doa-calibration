function v = virtual_array(x)
%VIRTUAL_ARRAY  (..., RX, TX) -> (..., TX * RX): the virtual array, transmitter-major.
%   v = mimo.frontend.virtual_array(x) merges the last two dimensions of x (receivers, then
%   transmitters) into one: virtual antenna k = (t - 1) * nRx + r for transmitter t and
%   receiver r (1-based), so TX1 with RX1..RX4 comes first. MATLAB stores arrays column by
%   column, so the receiver index already varies fastest and a reshape gives this order.
%   A range x Doppler x RX x TX cube becomes range x Doppler x 8; an RX x TX matrix becomes
%   a column. x must keep its TX dimension (with one transmitter, x is already virtual).
%   Theory: docs/01_theory.md, section 1.2.
sz = size(x);
v = reshape(x, [sz(1:end - 2), sz(end - 1) * sz(end), 1]);
end
