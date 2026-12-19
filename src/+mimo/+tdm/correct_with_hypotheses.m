function [best, bestM] = correct_with_hypotheses(X, arr, fMeasured, grid)
%CORRECT_WITH_HYPOTHESES  Motion correction that also tries the possible Doppler wraps.
%   [Y, m] = mimo.tdm.correct_with_hypotheses(X, arr, fMeasured, grid) corrects the
%   virtual-array data X (nVirtual x snapshots, or one column) with the Doppler
%   fMeasured + m for every wrap count m = 0, ..., nTx - 1, and keeps the correction whose
%   beam (the largest |a(theta)' * y|^2 over the angles grid, radians, and the snapshots) is
%   highest. Y is that corrected data and m its wrap count (a count, not an index: 0 means
%   the measured Doppler itself). Only m modulo nTx matters, because exp(1j 2 pi m t / nTx)
%   repeats with period nTx in m.
%   Theory: docs/01_theory.md, section 1.3.
A = mimo.array.steering(arr.virtual, grid);
best = [];
bestM = 0;
bestP = -Inf;
for m = 0:arr.nTx - 1
    y = mimo.tdm.correct(X, arr, fMeasured + m);
    p = max(abs(A' * y).^2, [], 'all');
    if p > bestP
        best = y;
        bestM = m;
        bestP = p;
    end
end
end
