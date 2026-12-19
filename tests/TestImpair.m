classdef TestImpair < matlab.unittest.TestCase
    %TESTIMPAIR  Gain-phase, coupling and position errors of the physical antennas (section 1.11).

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function coupling_is_symmetric_toeplitz_with_unit_diagonal(tc)
            c = [0.1 + 0.05j, 0.02j];
            C = mimo.impair.toeplitz_coupling(6, c);
            tc.verifySize(C, [6, 6]);
            tc.verifyEqual(C, C.', 'AbsTol', 0);
            tc.verifyFalse(isequal(C, C'));          % symmetric, not Hermitian
            tc.verifyLessThan(TestImpair.max_abs_diff(diag(C), ones(6, 1)), 1e-15);
            tc.verifyEqual(diag(C, 1), repmat(c(1), 5, 1));
            tc.verifyEqual(diag(C, -2), repmat(c(2), 4, 1));
            [i, j] = ndgrid(1:6, 1:6);
            tc.verifyLessThan(max(abs(C(abs(i - j) > 2))), 1e-15);
        end

        function coupling_beyond_the_array_is_ignored(tc)
            tc.verifyEqual(mimo.impair.toeplitz_coupling(2, [0.1, 0.2, 0.3]), [1, 0.1; 0.1, 1]);
            tc.verifyEqual(mimo.impair.toeplitz_coupling(1, 0.5), 1);
            tc.verifyEqual(mimo.impair.toeplitz_coupling(3, []), eye(3));
        end

        function virtual_matrix_is_the_kronecker_product(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            rs = RandStream('mrg32k3a', 'Seed', 1);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 20, ...
                'couplingDb', [-15, -21]);
            err.txCoupling = mimo.impair.random_coupling_coeffs(rs, -18);
            T = diag(err.txGain) * mimo.impair.toeplitz_coupling(3, err.txCoupling);
            R = diag(err.rxGain) * mimo.impair.toeplitz_coupling(4, err.rxCoupling);
            Phi = mimo.impair.virtual_matrix(arr, err);
            tc.verifySize(Phi, [12, 12]);
            % Element by element: virtual antenna (t - 1) nRx + r against (u - 1) nRx + s.
            for t = 1:3
                for r = 1:4
                    for u = 1:3
                        for s = 1:4
                            tc.verifyLessThan(abs(Phi((t - 1) * 4 + r, (u - 1) * 4 + s) - ...
                                T(t, u) * R(r, s)), 1e-15);
                        end
                    end
                end
            end
        end

        function response_is_the_matrix_times_the_ideal_response(tc)
            arr = mimo.array.load_layout('uw_2x4');
            rs = RandStream('mrg32k3a', 'Seed', 2);
            err = mimo.impair.random_errors(rs, arr, 'gainDbStd', 1, 'phaseDegStd', 10, ...
                'couplingDb', -15);
            th = deg2rad([-20, 33, 61]);
            tc.verifyEqual(mimo.impair.response(arr, th, err), ...
                mimo.impair.virtual_matrix(arr, err) * mimo.array.steering(arr.virtual, th), ...
                'AbsTol', 1e-12);
        end

        function no_errors_give_the_ideal_array(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            th = deg2rad([-30, 5, 40]);
            A = mimo.array.steering(arr.virtual, th);
            tc.verifyEqual(mimo.impair.response(arr, th, mimo.impair.array_errors()), A, ...
                'AbsTol', 1e-12);
            tc.verifyEqual(mimo.impair.response(arr, th), A);
            tc.verifyLessThan(TestImpair.max_abs_diff(mimo.impair.virtual_matrix(arr, ...
                mimo.impair.array_errors()), eye(12)), 1e-15);
        end

        function common_receiver_shift_is_a_common_phase(tc)
            % Moving every receiver by delta multiplies every antenna by exp(1j pi delta u).
            arr = mimo.array.load_layout('uw_2x4');
            delta = 0.3;
            th = deg2rad([-40, 0, 25]);
            err = mimo.impair.array_errors('rxShift', delta * ones(4, 1));
            tc.verifyEqual(mimo.impair.response(arr, th, err), ...
                mimo.array.steering(arr.virtual, th) .* exp(1j * pi * delta * sin(th)), ...
                'AbsTol', 1e-12);
        end

        function random_errors_follow_the_requested_levels(tc)
            arr = mimo.array.load_layout('uw_2x4');
            err = mimo.impair.random_errors(RandStream('mrg32k3a', 'Seed', 3), arr, ...
                'couplingDb', [-20, -26]);
            tc.verifyEqual(abs(err.rxCoupling), 10.^([-20; -26] / 20), 'RelTol', 1e-12);
            tc.verifyEmpty(err.txCoupling);
            tc.verifyEmpty(err.rxGain);
            tc.verifyEmpty(err.rxShift);
            err = mimo.impair.random_errors(RandStream('mrg32k3a', 'Seed', 3), arr, ...
                'gainDbStd', 1, 'positionStd', 0.05, 'transmit', false);
            tc.verifySize(err.rxGain, [4, 1]);
            tc.verifySize(err.rxShift, [4, 1]);
            tc.verifyEmpty(err.txGain);
            tc.verifyEmpty(err.txShift);
            tc.verifyEqual(angle(err.rxGain), zeros(4, 1), 'AbsTol', 1e-15);
            % Same seed, same draws.
            again = mimo.impair.random_errors(RandStream('mrg32k3a', 'Seed', 3), arr, ...
                'gainDbStd', 1, 'positionStd', 0.05, 'transmit', false);
            tc.verifyEqual(again, err);
        end

        function unstructured_gains_have_one_value_per_antenna(tc)
            g = mimo.impair.unstructured_gains(RandStream('mrg32k3a', 'Seed', 4), 8, 0, 20);
            tc.verifySize(g, [8, 1]);
            tc.verifyEqual(abs(g), ones(8, 1), 'AbsTol', 1e-15);
        end

    end

    methods (Static)

        function d = max_abs_diff(a, b)
            % Largest absolute difference, for values that may be stored as complex or as real.
            d = max(abs(a(:) - b(:)));
        end

    end
end
