classdef TestBounds < matlab.unittest.TestCase
    %TESTBOUNDS  Cramer-Rao bounds against closed forms (section 1.4).

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function deterministic_bound_equals_closed_form(tc)
            % One source of constant modulus, so the mean of |s|^2 is exactly the SNR.
            M = 8;
            N = 16;
            snr = 10^(15 / 10);
            S = sqrt(snr) * exp(2j * pi * (0:N - 1) / 7);
            for thDeg = [-40, 0, 25]
                th = thDeg * pi / 180;
                c = mimo.bounds.crb_deterministic(mimo.array.ula(M), th, S);
                v = mimo.bounds.crb_single_source_ula(M, th, snr, 'nSnapshots', N);
                tc.verifyEqual(c, v, 'RelTol', 1e-10);
            end
        end

        function closed_form_scales_as_the_theory_says(tc)
            v = @(m, snr, n) mimo.bounds.crb_single_source_ula(m, 0.2, snr, 'nSnapshots', n);
            tc.verifyEqual(v(8, 100, 1) / v(8, 100, 4), 4, 'RelTol', 1e-12);
            tc.verifyEqual(v(8, 100, 1) / v(8, 1000, 1), 10, 'RelTol', 1e-12);
            tc.verifyEqual(v(4, 100, 1) / v(8, 100, 1), (8 * 63) / (4 * 15), 'RelTol', 1e-12);
            tc.verifyEqual(mimo.bounds.crb_single_source_ula(8, 0, 1), ...
                6 / (pi^2 * 8 * 63), 'RelTol', 1e-12);
        end

        function stochastic_bound_for_one_source_is_exact(tc)
            % One source of power p: a^H R^-1 a = M / (sigma2 + p M), so the stochastic
            % bound is the deterministic one (with |s|^2 = p) times 1 + 1 / (M snr). It
            % approaches the deterministic bound as the SNR grows.
            M = 8;
            N = 16;
            th = 0.35;
            for snrDb = [0, 10, 20, 40]
                snr = 10^(snrDb / 10);
                d = mimo.bounds.crb_deterministic(mimo.array.ula(M), th, sqrt(snr) * ones(1, N));
                s = mimo.bounds.crb_stochastic(mimo.array.ula(M), th, snr, N);
                tc.verifyEqual(s / d, 1 + 1 / (M * snr), 'RelTol', 1e-10);
            end
        end

        function stochastic_bound_is_above_deterministic_for_two_sources(tc)
            % Orthogonal waveforms (two DFT bins) make S S^H / N = p I, the source
            % covariance of the stochastic bound. Then CRB_sto - CRB_det is positive
            % semidefinite and the two meet as the SNR grows.
            M = 8;
            N = 16;
            n = 0:N - 1;
            th = [-5, 7] * pi / 180;
            snrDb = [0, 20, 40, 60];
            ratio = zeros(size(snrDb));
            for i = 1:numel(snrDb)
                p = 10^(snrDb(i) / 10);
                S = sqrt(p) * [exp(2j * pi * n / N); exp(2j * pi * 5 * n / N)];
                d = mimo.bounds.crb_deterministic(mimo.array.ula(M), th, S);
                s = mimo.bounds.crb_stochastic(mimo.array.ula(M), th, p * eye(2), N);
                gap = eig((s - d + (s - d)') / 2);
                tc.verifyGreaterThanOrEqual(min(gap), -1e-9 * max(diag(d)));
                ratio(i) = max(diag(s) ./ diag(d));
            end
            tc.verifyGreaterThan(ratio(1:end - 1), ratio(2:end));
            tc.verifyLessThan(ratio(end) - 1, 1e-6);
        end

        function block_offsets_on_the_two_by_four_line(tc)
            % One source on the 2 x 4 virtual line (0..7, two transmitter blocks of four):
            % the variance grows by sum (x - mean x)^2 / sum within blocks = 42 / 10.
            arr = mimo.array.make_layout('line', [0; 4], [0; 1; 2; 3]);
            x = arr.virtual(:, 1);
            tc.verifyEqual(x.', 0:7);
            for th = [0, 0.3, -0.7]
                for S = {10 * exp(1j * 0.4), [3, 1j, -2]}
                    c = mimo.bounds.crb_block_offsets(x, th, S{1}, arr.txOf);
                    d = mimo.bounds.crb_deterministic(x, th, S{1});
                    tc.verifyEqual(c / d, 42 / 10, 'RelTol', 1e-9);
                    known = mimo.bounds.crb_block_offsets(x, th, S{1}, arr.txOf, ...
                        'knownOffsets', true);
                    tc.verifyEqual(known, d, 'RelTol', 1e-12);
                end
            end
        end

        function block_offsets_never_lower_the_bound(tc)
            x = (0:7).';
            th = [-0.2, 0.25];
            S = [10, 4j; -3, 8];
            c = mimo.bounds.crb_block_offsets(x, th, S, [1, 1, 1, 1, 2, 2, 2, 2]);
            d = mimo.bounds.crb_deterministic(x, th, S);
            % One eigenvalue is zero up to rounding (a direction the offsets do not affect).
            tc.verifyGreaterThanOrEqual(min(eig((c - d + (c - d)') / 2)), ...
                -1e-10 * max(diag(c)));
        end

    end
end
