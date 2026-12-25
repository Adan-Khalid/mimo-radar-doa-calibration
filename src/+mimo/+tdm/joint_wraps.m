function [theta, wraps] = joint_wraps(X, arr, fMeasured, k)
%JOINT_WRAPS  Angles and Doppler wrap counts of the targets in one cell, estimated together.
%   [theta, wraps] = mimo.tdm.joint_wraps(X, arr, fMeasured, k) corrects the virtual-array
%   data X (nVirtual x snapshots, or one column) with the measured Doppler fMeasured
%   (cycles per loop) and fits k targets (1 or 2) by maximum likelihood (mimo.doa.ml),
%   each with its own azimuth and its own wrap count m = 0, ..., nTx - 1: a target whose
%   true Doppler is fMeasured + m keeps the motion phase of m cycles on the later
%   transmitters. Targets that share a range-Doppler cell but not a speed therefore need
%   no common correction, which mimo.tdm.correct_with_hypotheses assumes.
%   theta (1 x k, radians) is ascending and wraps(i) belongs to theta(i). Only m modulo
%   nTx matters. The targets are assumed at zero elevation.
%   Theory: docs/01_theory.md, sections 1.3 and 1.17.
manifolds = cell(1, arr.nTx);
for m = 1:arr.nTx
    ph = mimo.tdm.motion_phasor(arr, m - 1);
    manifolds{m} = @(th) mimo.array.steering(arr.virtual, th) .* ph;
end
r = mimo.doa.ml(mimo.tdm.correct(X, arr, fMeasured), k, 'manifold', manifolds);
theta = r.angles;
wraps = r.info.hypotheses - 1;
end
