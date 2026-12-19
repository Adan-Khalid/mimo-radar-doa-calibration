classdef TestSignal < matlab.unittest.TestCase
    %TESTSIGNAL  Snapshots and source waveforms against their definitions (section 1.4).

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function noise_has_the_requested_power_and_size(tc)
            rs = RandStream('mrg32k3a', 'Seed', 1);
            n = mimo.signal.complex_noise(rs, [400, 500], 'power', 2.5);
            tc.verifySize(n, [400, 500]);
            % 2e5 samples: the relative standard error of each mean is below 0.5 %.
            tc.verifyEqual(mean(abs(n(:)).^2), 2.5, 'RelTol', 0.02);
            tc.verifyEqual(mean(real(n(:)).^2), 1.25, 'RelTol', 0.02);
            tc.verifyEqual(mean(imag(n(:)).^2), 1.25, 'RelTol', 0.02);
            tc.verifyEqual(mean(real(n(:)) .* imag(n(:))), 0, 'AbsTol', 0.02);
            tc.verifySize(mimo.signal.complex_noise(rs, 5), [5, 1]);
        end

        function deterministic_sources_have_constant_modulus(tc)
            rs = RandStream('mrg32k3a', 'Seed', 2);
            s = mimo.signal.source_signals(rs, 2, 50, [20, 6], 'deterministic', true);
            tc.verifySize(s, [2, 50]);
            tc.verifyEqual(abs(s), repmat(10.^([20; 6] / 20), 1, 50), 'RelTol', 1e-12);
        end

        function coherent_sources_share_one_waveform(tc)
            rs = RandStream('mrg32k3a', 'Seed', 3);
            rho = exp(1j * 0.7);
            s = mimo.signal.source_signals(rs, 3, 20, 10, 'correlation', rho);
            tc.verifySize(s, [3, 20]);
            tc.verifyEqual(s(2, :), rho * s(1, :), 'AbsTol', 1e-12);
            tc.verifyEqual(s(3, :), rho^2 * s(1, :), 'AbsTol', 1e-12);
        end

        function correlated_sources_have_the_requested_correlation(tc)
            rs = RandStream('mrg32k3a', 'Seed', 4);
            s = mimo.signal.source_signals(rs, 2, 200000, [0, 10], 'correlation', 0.5);
            P = s * s' / size(s, 2);
            tc.verifyEqual(real(diag(P)).', [1, 10], 'RelTol', 0.02);
            c = P(1, 2) / sqrt(real(P(1, 1) * P(2, 2)));
            % Standard error about 0.002.
            tc.verifyEqual(real(c), 0.5, 'AbsTol', 0.015);
            tc.verifyEqual(imag(c), 0, 'AbsTol', 0.015);
        end

        function snapshots_are_signal_plus_noise_in_draw_order(tc)
            A = mimo.array.steering(mimo.array.ula(4), [0.1, -0.3]);
            [X, S] = mimo.signal.snapshots(RandStream('mrg32k3a', 'Seed', 5), A, 6, [10, 0]);
            % The same stream drawn by hand: waveforms first, then the noise.
            rs = RandStream('mrg32k3a', 'Seed', 5);
            S2 = mimo.signal.source_signals(rs, 2, 6, [10, 0]);
            W = mimo.signal.complex_noise(rs, [4, 6]);
            tc.verifyEqual(S, S2);
            tc.verifyEqual(X, A * S2 + W, 'AbsTol', 1e-12);
        end

        function sample_covariance_matches_hand_values(tc)
            % X X^H = [2, 2 + j; 2 - j, 5], divided by N = 2.
            X = [1, 1j; 2, 1];
            R = mimo.signal.sample_covariance(X);
            tc.verifyEqual(R, [1, 1 + 0.5j; 1 - 0.5j, 2.5], 'AbsTol', 1e-15);
        end

        function correlated_deterministic_sources_are_refused(tc)
            rs = RandStream('mrg32k3a', 'Seed', 6);
            tc.verifyError(@() mimo.signal.source_signals(rs, 2, 4, 10, 'correlation', 0.3, ...
                'deterministic', true), 'mimo:signal:correlatedDeterministic');
        end

    end
end
