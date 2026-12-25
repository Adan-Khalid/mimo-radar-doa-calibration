function res = ml(X, k, opts)
%ML  Deterministic maximum likelihood for one or two sources, searched jointly.
%   res = mimo.doa.ml(X, k) estimates k azimuths (1 or 2) from snapshots X (antennas x
%   snapshots). In white noise with unknown waveforms the most likely angles are those
%   whose steering vectors span the subspace that holds the most power of the data,
%       maximise  sum over snapshots of |P x|^2,   P = A (A^H A)^-1 A^H.
%   For two sources every pair of grid angles is scored in closed form, so the start does
%   not depend on a spectrum with two separate peaks; the best pair is then refined off
%   the grid by Gauss-Newton steps, each halved until the power grows. For one source on
%   an ideal array this is the angle FFT with peak refinement.
%   Options (name-value):
%     'positions'  as for mimo.doa.bartlett
%     'manifold'   handle theta -> steering matrix, or a cell row of handles: competing
%                  hypotheses for the array response of a source. Every source then gets
%                  its own angle and its own hypothesis (mimo.tdm.joint_wraps)
%     'grid'       azimuth grid (radians); default 32 M angles for M antennas, uniform in
%                  sin(theta), 1 / (16 M) apart: 1/32 of the beamwidth 2 / M, fine
%                  enough to start in the hill of the highest maximum
%   res is a struct: angles (1 x k, ascending, radians), grid (row), spectrum (row: the
%   largest power with one source at each grid angle), info.hypotheses (1 x k, the index
%   of the manifold of each angle) and info.power (the power reached).
%   Theory: docs/01_theory.md, section 1.17.
arguments
    X double
    k (1, 1) double {mustBeMember(k, [1, 2])}
    opts.positions double = []
    opts.manifold = []
    opts.grid double = []
end
m = size(X, 1);
manifolds = opts.manifold;
if isempty(manifolds)
    pos = opts.positions;
    if isempty(pos)
        pos = mimo.array.ula(m);
    end
    manifolds = mimo.array.ideal_manifold(pos);
end
if ~iscell(manifolds)
    manifolds = {manifolds};
end
thetaGrid = opts.grid;
if isempty(thetaGrid)
    thetaGrid = asin(((1:32 * m) - 0.5) / (16 * m) - 1);
end
thetaGrid = thetaGrid(:).';
nH = numel(manifolds);
A = cellfun(@(f) f(thetaGrid), manifolds, 'UniformOutput', false);
best = struct('power', -Inf, 'angles', nan(1, k), 'hyp', ones(1, k));
spectrum = -Inf(1, numel(thetaGrid));
for h1 = 1:nH
    if k == 1
        p = sum(abs(A{h1}' * X).^2, 2).' ./ sum(abs(A{h1}).^2, 1);
        [~, i] = max(p);
        spectrum = max(spectrum, p);
        best = keep_better(best, X, manifolds, thetaGrid(i), h1);
        continue
    end
    % The two sources can swap places, so each pair of hypotheses is met once.
    for h2 = h1:nH
        P = pair_power(X, A{h1}, A{h2});
        [~, q] = max(P(:));
        [i, j] = ind2sub(size(P), q);
        spectrum = max(spectrum, max(max(P, [], 2).', max(P, [], 1)));
        best = keep_better(best, X, manifolds, thetaGrid([i, j]), [h1, h2]);
    end
end
[ang, order] = sort(best.angles);
res = struct('angles', ang, 'grid', thetaGrid, 'spectrum', spectrum, 'info', ...
    struct('hypotheses', best.hyp(order), 'power', best.power));
end

function best = keep_better(best, X, manifolds, th, hyp)
% Refine the angles th under the hypotheses hyp and keep them if they hold more power.
[th, p] = refine(X, manifolds(hyp), th);
if p > best.power
    best = struct('power', p, 'angles', th, 'hyp', hyp);
end
end

function P = pair_power(X, A1, A2)
% Power of X in the span of every pair (column i of A1, column j of A2), from the 2 x 2
% normal equations; -Inf where the two columns are the same direction.
B1 = A1' * X;
B2 = A2' * X;
p1 = sum(abs(B1).^2, 2);
p2 = sum(abs(B2).^2, 2).';
n1 = sum(abs(A1).^2, 1).';
n2 = sum(abs(A2).^2, 1);
G = A1' * A2;
d = n1 .* n2 - abs(G).^2;
P = (n2 .* p1 + n1 .* p2 - 2 * real(conj(B1 * B2') .* G)) ./ d;
P(d < 1e-6 * n1 .* n2) = -Inf;
end

function [th, p] = refine(X, f, th)
% Gauss-Newton on the power of X in the span of the steering vectors f{i}(th(i)), with
% central differences of the manifold, so any array response will do.
h = 1e-6;
A = steer(f, th);
p = span_power(X, A);
for it = 1:50
    D = (steer(f, th + h) - steer(f, th - h)) / (2 * h);
    Ap = pinv(A);
    S = Ap * X;
    g = real(sum((D' * (X - A * S)) .* conj(S), 2));
    H = real((D' * (D - A * (Ap * D))) .* (S * S').');
    if ~(trace(H) > 0)
        break
    end
    step = ((H + 1e-9 * trace(H) * eye(numel(th))) \ g).';
    accepted = false;
    for halving = 0:12
        thNew = min(max(th + step / 2^halving, -pi / 2), pi / 2);
        ANew = steer(f, thNew);
        pNew = span_power(X, ANew);
        if pNew > p
            accepted = true;
            break
        end
    end
    if ~accepted
        break
    end
    moved = max(abs(thNew - th));
    [th, A, p] = deal(thNew, ANew, pNew);
    if moved < 1e-10
        break
    end
end
end

function A = steer(f, th)
% One column per source: the manifold f{i} at the angle th(i).
A = cell(1, numel(th));
for i = 1:numel(th)
    A{i} = f{i}(th(i));
end
A = [A{:}];
end

function p = span_power(X, A)
% Power of X in the span of the columns of A.
p = real(sum(conj(X) .* (A * (pinv(A) * X)), 'all'));
end
