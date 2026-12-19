function Phi = coupling_structured(Y, A, nTx, nRx, opts)
%COUPLING_STRUCTURED  Gains and banded Toeplitz coupling of the physical arrays from pilots.
%   Phi = mimo.calib.coupling_structured(Y, A, nTx, nRx) with Y (M x P) the pilot snapshots
%   and A (M x P) the ideal steering vectors at the pilot angles, M = nTx nRx. Fits
%       Phi = (G_tx C_tx) kron (G_rx C_rx)
%   (mimo.calib.structured_matrix) by nonlinear least squares. Unknowns: the gains
%   gTx(2:end) and gRx(2:end) (the first of each is 1), and the coupling coefficients cTx
%   (bandTx of them) and cRx (bandRx), split into real and imaginary parts. For given
%   unknowns the pilot amplitudes have a closed form (least squares of y_p on Phi a_p), so
%   they are solved inside the residual (variable projection). Start: the transmit and
%   receive gains of mimo.calib.kron_rank_one(mimo.calib.gain_phase(Y, A)), no coupling.
%   Solver: Levenberg-Marquardt with a forward-difference Jacobian.
%   Phi = mimo.calib.coupling_structured(..., 'bandTx', bt, 'bandRx', br) sets the number of
%   coupling coefficients (defaults 0 and 1).
%   Theory: docs/01_theory.md, section 1.12.
arguments
    Y double
    A double
    nTx (1, 1) double {mustBeInteger, mustBePositive}
    nRx (1, 1) double {mustBeInteger, mustBePositive}
    opts.bandTx (1, 1) double {mustBeInteger, mustBeNonnegative} = 0
    opts.bandRx (1, 1) double {mustBeInteger, mustBeNonnegative} = 1
end
[gTx0, gRx0] = mimo.calib.kron_rank_one(mimo.calib.gain_phase(Y, A), nTx, nRx);
gRx0 = gRx0 / gRx0(1);
sizes = [nTx - 1, opts.bandTx, nRx - 1, opts.bandRx];
z0 = [gTx0(2:end); zeros(opts.bandTx, 1); gRx0(2:end); zeros(opts.bandRx, 1)];
p0 = [real(z0); imag(z0)];
fun = @(p) pilot_residual(p, sizes, Y, A);
p = levenberg_marquardt(fun, p0, 1e-8, 100 * numel(p0));
[gTx, cTx, gRx, cRx] = unpack(p, sizes);
Phi = mimo.calib.structured_matrix(gTx, cTx, gRx, cRx);
end

function [gTx, cTx, gRx, cRx] = unpack(p, sizes)
% Parameter vector [real; imag] -> gains (first entry 1) and coupling coefficients.
h = numel(p) / 2;
z = p(1:h) + 1j * p(h + 1:end);
edges = [0, cumsum(sizes)];
part = @(i) z(edges(i) + 1:edges(i + 1));
gTx = [1; part(1)];
cTx = part(2);
gRx = [1; part(3)];
cRx = part(4);
end

function r = pilot_residual(p, sizes, Y, A)
% Pilot misfit with the amplitudes projected out, as one real vector.
[gTx, cTx, gRx, cRx] = unpack(p, sizes);
B = mimo.calib.structured_matrix(gTx, cTx, gRx, cRx) * A;
d = sum(conj(B) .* Y, 1) ./ max(sum(abs(B).^2, 1), 1e-300);
E = Y - B .* d;
r = [real(E(:)); imag(E(:))];
end

function p = levenberg_marquardt(fun, p, tol, maxEval)
% Minimise sum(fun(p).^2). Damped Gauss-Newton steps (J'J + mu D^2) dp = -J'r, with D the
% largest column norms of J seen so far (scale invariance) and mu adapted by the gain
% ratio of each step. Stops when the angle between the residual and every column of J is
% within tol (gradient test), after a step that reduced the sum of squares by a relative
% amount within tol (actual and predicted) or that was within tol of the parameters
% (scaled by D), when a step that small cannot reduce the sum of squares any more, or
% after maxEval evaluations of fun (Jacobian evaluations not counted). A small final step
% is still taken: near the minimum it is a Gauss-Newton step with quadratic convergence.
r = fun(p);
s = r' * r;
nEval = 1;
mu = 1e-3;
nu = 2;
d = [];
while nEval < maxEval
    J = fd_jacobian(fun, p, r);
    colNorm = vecnorm(J, 2, 1).';
    rNorm = norm(r);
    if rNorm == 0 || max(abs(J' * r) ./ max(colNorm * rNorm, realmin)) <= tol
        return
    end
    if isempty(d)
        d = colNorm;
        d(d == 0) = 1;
    else
        d = max(d, colNorm);
    end
    H = J' * J;
    g = J' * r;
    accepted = false;
    while ~accepted && nEval < maxEval
        dp = -(H + mu * diag(d.^2)) \ g;
        rNew = fun(p + dp);
        nEval = nEval + 1;
        sNew = rNew' * rNew;
        predicted = -2 * (g' * dp) - dp' * H * dp;
        actual = s - sNew;
        if actual > 0 && predicted > 0
            accepted = true;
            rho = actual / predicted;
            mu = mu * max(1 / 3, 1 - (2 * rho - 1)^3);
            nu = 2;
        elseif norm(d .* dp) <= tol * (norm(d .* p) + tol)
            return
        else
            mu = mu * nu;
            nu = 2 * nu;
        end
    end
    if ~accepted
        return
    end
    small = (actual <= tol * s && predicted <= tol * s) || ...
        norm(d .* dp) <= tol * (norm(d .* p) + tol);
    p = p + dp;
    r = rNew;
    s = sNew;
    if small
        return
    end
end
end

function J = fd_jacobian(fun, p, r)
% Forward differences, step sqrt(eps) max(1, |p_j|) with the sign of p_j.
n = numel(p);
J = zeros(numel(r), n);
for j = 1:n
    h = sqrt(eps) * max(1, abs(p(j)));
    if p(j) < 0
        h = -h;
    end
    q = p;
    q(j) = p(j) + h;
    h = q(j) - p(j);        % the step actually taken in floating point
    J(:, j) = (fun(q) - r) / h;
end
end
