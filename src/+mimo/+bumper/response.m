function V = response(positions, theta, b, centre)
%RESPONSE  One-way response of an array behind a bumper (simplified ray model).
%   V = mimo.bumper.response(positions, theta, b) for antenna positions (M x 1 or M x 2,
%   units of half a wavelength; only x is used), angles theta (radians) and a bumper struct
%   b (mimo.bumper.load_bumper) returns M x numel(theta). Positions are taken relative to
%   their mean, the point at distance b.distanceM from the wall.
%   V = mimo.bumper.response(positions, theta, b, centre) uses another centre ([] for the
%   mean), so that several arrays can share one.
%   Model, for every angle theta:
%   - direct path: the ray to antenna m crosses the wall at x_m + D tan(theta), where the
%     wall is tilted by alpha_m = tilt + atan(hit / radius) (just tilt for a flat wall);
%     the antenna gets that slab's insertion transmission at incidence theta - alpha_m
%     (mimo.bumper.insertion_transmission). A flat wall gives every antenna the same factor.
%   - bounces: the wave reflects off the array face (b.faceReflection), then off the
%     wall's inner face (layers met from the inside, at incidence theta + (2k - 1) tilt),
%     and returns as a plane wave from theta + 2 k tilt, with the extra path phase
%     exp(-1j 2 k0 D cos(theta + (2k - 1) tilt)), for k = 1, ..., b.roundTrips; the bounces
%     stop once an incidence or arrival angle reaches 90 degrees.
%   Theory: docs/01_theory.md, section 1.13.
arguments
    positions double
    theta double
    b struct
    centre double = []
end
[x, ~] = mimo.array.xz(positions);
if isempty(centre)
    centre = mean(x);
end
x = x - centre;
c0 = 299792458;
lam = c0 / b.freqHz;
k0 = 2 * pi / lam;
xm = x * lam / 2;                                   % metres
th = theta(:).';
alpha0 = deg2rad(b.tiltDeg);
D = b.distanceM;
inner = b.layers(end:-1:1);
% Direct path, M x numel(theta).
if isfinite(b.curvatureRadiusM)
    alpha = alpha0 + atan((xm + D * tan(th)) / b.curvatureRadiusM);
else
    alpha = alpha0;
end
tr = mimo.bumper.insertion_transmission(b.layers, th - alpha, b.freqHz, 'pol', b.pol);
V = tr .* exp(1j * pi * x * sin(th));
% Bounces between the array face and the inner wall (flat wall with the centre tilt).
amp = mimo.bumper.insertion_transmission(b.layers, th - alpha0, b.freqHz, 'pol', b.pol);
active = true(size(th));
for k = 1:b.roundTrips
    inc = th + (2 * k - 1) * alpha0;
    active = active & abs(inc) < pi / 2;
    if ~any(active)
        break
    end
    rIn = mimo.bumper.slab_rt(inner, inc(active), b.freqHz, 'pol', b.pol);
    amp(active) = amp(active) .* b.faceReflection .* rIn .* ...
        exp(-2j * k0 * D * cos(inc(active)));
    arrival = th + 2 * k * alpha0;
    active = active & abs(arrival) < pi / 2;
    V(:, active) = V(:, active) + amp(active) .* exp(1j * pi * x * sin(arrival(active)));
end
end
