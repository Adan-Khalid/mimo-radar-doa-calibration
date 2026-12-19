function n = n_training_cells(guard, train)
%N_TRAINING_CELLS  Number of CFAR training cells around one cell.
%   n = mimo.frontend.n_training_cells(guard, train) with [range Doppler] half-widths: the
%   (2 (guard + train) + 1)-wide window minus the (2 guard + 1)-wide guard block,
%   for example 21 x 13 - 5 x 5 = 248 for guard [2 2] and train [8 4].
%   Theory: docs/01_theory.md, section 1.1.
arguments
    guard double
    train double
end
outer = (2 * (guard(1) + train(1)) + 1) * (2 * (guard(2) + train(2)) + 1);
inner = (2 * guard(1) + 1) * (2 * guard(2) + 1);
n = outer - inner;
end
