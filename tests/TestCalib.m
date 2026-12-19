classdef TestCalib < matlab.unittest.TestCase
    %TESTCALIB  Pilot calibration (section 1.12) and angle-dependent calibration (section 1.14).

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function noiseless_pilots_give_the_gains_up_to_a_common_factor(tc)
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 1);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1.5, 'phaseDegStd', 20);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 3);
            g = mimo.calib.gain_phase(Y, A);
            gTrue = diag(Phi);
            tc.verifySize(g, [8, 1]);
            tc.verifyLessThan(TestCalib.max_abs_diff(g, gTrue / gTrue(1)), 1e-12);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, diag(g)), 1e-12);
        end

        function structured_fit_gives_transmit_and_receive_gains(tc)
            % One pilot is enough for the 3 + 4 physical gains of the board layout.
            arr = mimo.array.load_layout('awr1843_3x4');
            rs = RandStream('mrg32k3a', 'Seed', 2);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 15);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 1);
            [gTx, gRx] = mimo.calib.kron_rank_one(mimo.calib.gain_phase(Y, A), 3, 4);
            tc.verifySize(gTx, [3, 1]);
            tc.verifySize(gRx, [4, 1]);
            tc.verifyLessThan(TestCalib.max_abs_diff(gTx, err.txGain / err.txGain(1)), 1e-12);
            tc.verifyLessThan(TestCalib.max_abs_diff(gRx, err.rxGain / err.rxGain(1)), 1e-12);
            g = mimo.calib.gain_phase_structured(Y, A, 3, 4);
            tc.verifyLessThan(TestCalib.max_abs_diff(g, kron(gTx, gRx)), 1e-12);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, diag(g)), 1e-12);
        end

        function coupling_fit_recovers_gains_and_coupling(tc)
            % Receiver coupling at one spacing on the 2 x 4 line.
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 3);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 15, ...
                'couplingDb', -12);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 6);
            est = mimo.calib.coupling_structured(Y, A, 2, 4, 'bandTx', 0, 'bandRx', 1);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, est), 1e-8);
            % The fit fixes the first transmit and receive gains at 1, so it is Phi / Phi(1, 1).
            tc.verifyLessThan(TestCalib.max_abs_diff(est, Phi / Phi(1, 1)), 1e-8);
            % Transmit and receive coupling, two coefficients for the receivers, board layout.
            arr = mimo.array.load_layout('awr1843_3x4');
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 20, ...
                'couplingDb', [-20, -26]);
            err.txCoupling = mimo.impair.random_coupling_coeffs(rs, -15);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 8);
            est = mimo.calib.coupling_structured(Y, A, 3, 4, 'bandTx', 1, 'bandRx', 2);
            tc.verifyLessThan(TestCalib.max_abs_diff(est, Phi / Phi(1, 1)), 1e-8);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, est), 1e-8);
        end

        function full_matrix_is_exact_with_enough_noiseless_pilots(tc)
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 4);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 15, ...
                'couplingDb', [-12, -20]);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 16);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, mimo.calib.global_matrix(Y, A)), ...
                1e-6);
        end

        function gains_alone_cannot_remove_coupling(tc)
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 5);
            err = mimo.impair.random_errors(rs, arr, 'couplingDb', -10);
            Phi = mimo.impair.virtual_matrix(arr, err);
            [Y, A] = TestCalib.pilots(rs, arr, Phi, 10);
            tc.verifyGreaterThan(mimo.calib.calibrated_error(Phi, ...
                diag(mimo.calib.gain_phase(Y, A))), 0.05);
        end

        function score_ignores_a_common_factor_and_corrections_invert(tc)
            rs = RandStream('mrg32k3a', 'Seed', 6);
            Phi = eye(8) + 0.05 * (randn(rs, 8) + 1j * randn(rs, 8));
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, (2 - 1j) * Phi), 1e-13);
            tc.verifyGreaterThan(mimo.calib.calibrated_error(Phi, eye(8)), 0.1);
            X = randn(rs, 8, 3) + 1j * randn(rs, 8, 3);
            Z = mimo.calib.apply_matrix(Phi * X, Phi);
            tc.verifyLessThan(TestCalib.max_abs_diff(Z, X), 1e-12);
            g = exp(1j * (1:8).');
            tc.verifyLessThan(TestCalib.max_abs_diff(mimo.calib.apply_gains(g .* X, g), X), 1e-15);
            tc.verifyLessThan(TestCalib.max_abs_diff(mimo.calib.apply_gains(g .* X(:, 1), g.'), ...
                X(:, 1)), 1e-15);
        end

        function normalised_columns_have_norm_sqrt_m(tc)
            A = mimo.array.steering(mimo.array.ula(8), deg2rad([0, 30])) .* [2, 0.5];
            tc.verifyEqual(vecnorm(mimo.calib.normalise_columns(A), 2, 1), sqrt(8) * [1, 1], ...
                'RelTol', 1e-14);
        end

        function table_reproduces_the_responses_at_the_calibration_angles(tc)
            arr = mimo.array.load_layout('uw_2x4');
            b = mimo.bumper.load_bumper('default', [], 'tiltDeg', 5);
            th = deg2rad(linspace(-60, 60, 25));
            V = mimo.bumper.virtual_response(arr, th, b);
            c = mimo.calib.fit_table(arr.virtual, th, V);
            tc.verifyEqual(c.name, 'table');
            M = c.manifold(th);
            tc.verifyEqual(TestCalib.column_cosines(M, V), ones(1, 25), 'AbsTol', 1e-12);
            R = mimo.calib.ratios(V, mimo.array.steering(arr.virtual, th));
            tc.verifyLessThan(TestCalib.max_abs_diff(c.ratio(th), R), 1e-12);
            % Held at the end values outside the calibrated sector.
            tc.verifyLessThan(TestCalib.max_abs_diff(c.ratio(deg2rad(75)), R(:, end)), 1e-12);
            tc.verifyEqual(c.correct(V), V);
        end

        function fourier_series_reproduces_a_smooth_response(tc)
            % A ratio inside the span of the series (mode 2 of the period 240 degrees, with a
            % zero mean over antennas so the per-angle normalisation leaves it unchanged).
            pos = mimo.array.ula(8);
            w = 0.1 * exp(1j * (1:8).');
            w = w - mean(w);
            th = deg2rad(linspace(-60, 60, 21));
            V = mimo.array.steering(pos, th) .* (1 + w * exp(3j * th)) .* exp(1j * (1:21));
            c = mimo.calib.fit_fourier(pos, th, V);
            tc.verifyEqual(c.order, 10);
            R = mimo.calib.ratios(V, mimo.array.steering(pos, th));
            tc.verifyLessThan(TestCalib.max_abs_diff(c.ratio(th), R), 1e-3);
            tc.verifyEqual(TestCalib.column_cosines(c.manifold(th), V), ones(1, 21), ...
                'AbsTol', 1e-8);
            tq = deg2rad(-57.5:5:57.5);
            tc.verifyLessThan(TestCalib.max_abs_diff(c.ratio(tq), 1 + w * exp(3j * tq)), 5e-3);
            tc.verifyEqual(vecnorm(c.manifold(tq), 2, 1), sqrt(8) * ones(size(tq)), ...
                'RelTol', 1e-12);
        end

        function fourier_order_rules(tc)
            pos = mimo.array.ula(8);
            th = deg2rad(linspace(-60, 60, 21));
            V = mimo.array.steering(pos, th);
            tc.verifyEqual(mimo.calib.fit_fourier(pos, th, V).order, 10);
            tc.verifyEqual(mimo.calib.fit_fourier(pos, th, V, 'maxOrder', 4).order, 4);
            % An ideal array has a constant ratio: leave-one-out keeps order 0.
            tc.verifyEqual(mimo.calib.fit_fourier(pos, th, V, 'orderRule', 'loo').order, 0);
            tc.verifyEqual(mimo.calib.fit_method('fourier_loo', pos, th, V).order, 0);
        end

        function full_matrix_and_residual_for_an_angle_independent_error(tc)
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 7);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 20, ...
                'couplingDb', -20);
            Phi = mimo.impair.virtual_matrix(arr, err);
            th = deg2rad(linspace(-60, 60, 31));
            V = Phi * mimo.array.steering(arr.virtual, th) .* exp(2j * pi * rand(rs, 1, 31));
            c = mimo.calib.fit_method('global', arr.virtual, th, V);
            tc.verifyLessThan(mimo.calib.calibrated_error(Phi, c.Phi), 1e-6);
            % The residual left by the full matrix is flat: the GP ratio stays at 1.
            c = mimo.calib.fit_method('global+gp', arr.virtual, th, V);
            tc.verifyEqual(c.name, 'global+gp');
            Q = c.ratio(deg2rad([-33.3, 7.7, 41.1]));
            tc.verifyLessThan(TestCalib.max_abs_diff(Q, 1), 1e-6);
            tc.verifyGreaterThan(c.ell, 0);
        end

        function methods_by_name(tc)
            arr = mimo.array.load_layout('uw_2x4');
            b = mimo.bumper.load_bumper('default', [], 'tiltDeg', 10);
            th = deg2rad(linspace(-60, 60, 17));
            V = mimo.bumper.virtual_response(arr, th, b);
            V0 = mimo.bumper.virtual_response(arr, 0, b);
            names = {'none', 'boresight', 'global', 'table', 'fourier', 'fourier_loo', ...
                'global+gp', 'global+fourier'};
            tq = deg2rad([-41.3, 2.2, 37.9]);
            X = mimo.bumper.virtual_response(arr, tq, b);
            for i = 1:numel(names)
                if strcmp(names{i}, 'boresight')
                    c = mimo.calib.fit_method(names{i}, arr.virtual, 0, V0);
                else
                    c = mimo.calib.fit_method(names{i}, arr.virtual, th, V);
                end
                tc.verifyEqual(c.name, names{i});
                tc.verifySize(c.manifold(tq), [8, 3]);
                tc.verifySize(c.correct(X), [8, 3]);
            end
            c = mimo.calib.fit_method('boresight', arr.virtual, 0, V0);
            g = V0 ./ mimo.array.steering(arr.virtual, 0);
            tc.verifyLessThan(TestCalib.max_abs_diff(c.g, g / g(1)), 1e-12);
            tc.verifyError(@() mimo.calib.fit_method('magic', arr.virtual, th, V), ...
                'mimo:calib:unknownMethod');
        end

    end

    methods (Static)

        function [Y, A] = pilots(rs, arr, Phi, n)
            % Noiseless pilots at n angles spread over +-50 degrees, random complex amplitudes.
            A = mimo.array.steering(arr.virtual, deg2rad(linspace(-50, 50, n)));
            d = exp(2j * pi * rand(rs, 1, n)) .* (1 + rand(rs, 1, n));
            Y = Phi * A .* d;
        end

        function c = column_cosines(M, V)
            % |m' v| / (|m| |v|) for every column pair: 1 when the columns point the same way.
            c = abs(sum(conj(M) .* V, 1)) ./ (vecnorm(M, 2, 1) .* vecnorm(V, 2, 1));
        end

        function d = max_abs_diff(a, b)
            % Largest absolute difference, for values that may be stored as complex or as real.
            d = max(abs(a(:) - b(:)));
        end

    end
end
