classdef TestTdm < matlab.unittest.TestCase
    %TESTTDM  Motion phase of time-division MIMO and its correction (section 1.3).

    properties (Constant)
        Tchirp = 60e-6
        Wavelength = 3.9e-3
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function doppler_at_the_largest_speed_is_half_a_cycle(tc)
            vmax = mimo.tdm.max_speed(2, tc.Tchirp, tc.Wavelength);
            tc.verifyEqual(mimo.tdm.loop_time(2, tc.Tchirp), 120e-6, 'RelTol', 1e-15);
            tc.verifyEqual(vmax, tc.Wavelength / (4 * 120e-6), 'RelTol', 1e-15);
            tc.verifyEqual(mimo.tdm.doppler_cycles(vmax, 2, tc.Tchirp, tc.Wavelength), 0.5, ...
                'RelTol', 1e-14);
        end

        function wrap_folds_into_minus_half_to_half(tc)
            f = [-0.5, 0.49, 0.5, 1.3, -1.3, 2.0];
            tc.verifyEqual(mimo.tdm.wrap_cycles(f), [-0.5, 0.49, -0.5, 0.3, -0.3, 0], ...
                'AbsTol', 1e-12);
        end

        function motion_phase_is_four_pi_v_t_over_lambda(tc)
            arr = mimo.array.load_layout('uw_2x4');
            v = 1.0;
            ph = angle(mimo.tdm.motion_phasor(arr, ...
                mimo.tdm.doppler_cycles(v, 2, tc.Tchirp, tc.Wavelength)));
            tc.verifySize(ph, [8, 1]);
            tc.verifyEqual(ph(1:4), zeros(4, 1), 'AbsTol', 1e-15);
            tc.verifyEqual(ph(5:8), repmat(4 * pi * v * tc.Tchirp / tc.Wavelength, 4, 1), ...
                'AbsTol', 1e-12);
        end

        function correction_undoes_the_motion_phase_exactly(tc)
            for name = ["uw_2x4", "awr1843_3x4"]
                arr = mimo.array.load_layout(name);
                a = mimo.array.steering(arr.virtual, deg2rad(17));
                vmax = mimo.tdm.max_speed(arr.nTx, tc.Tchirp, tc.Wavelength);
                for v = [-0.9, 0.3, 0.95] * vmax
                    f = mimo.tdm.doppler_cycles(v, arr.nTx, tc.Tchirp, tc.Wavelength);
                    x = a .* mimo.tdm.motion_phasor(arr, f);
                    y = mimo.tdm.correct(x, arr, mimo.tdm.wrap_cycles(f));
                    tc.verifyEqual(y, a, 'AbsTol', 1e-12);
                end
                % Several snapshots at once.
                X = [a, 2 * a] .* mimo.tdm.motion_phasor(arr, 0.3);
                tc.verifyEqual(mimo.tdm.correct(X, arr, 0.3), [a, 2 * a], 'AbsTol', 1e-12);
            end
        end

        function one_wrap_leaves_pi_on_the_second_of_two_blocks(tc)
            arr = mimo.array.load_layout('uw_2x4');
            a = mimo.array.steering(arr.virtual, 0.2);
            fTrue = 1.3;
            y = mimo.tdm.correct(a .* mimo.tdm.motion_phasor(arr, fTrue), arr, ...
                mimo.tdm.wrap_cycles(fTrue));
            tc.verifyEqual(y(1:4), a(1:4), 'AbsTol', 1e-12);
            tc.verifyEqual(y(5:8), -a(5:8), 'AbsTol', 1e-12);
        end

        function one_wrap_leaves_steps_of_two_pi_over_three_on_three_blocks(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            a = mimo.array.steering(arr.virtual, -0.1);
            fTrue = 1.2;
            y = mimo.tdm.correct(a .* mimo.tdm.motion_phasor(arr, fTrue), arr, ...
                mimo.tdm.wrap_cycles(fTrue));
            tc.verifyEqual(y ./ a, exp(2j * pi * (arr.txOf - 1) / 3), 'AbsTol', 1e-12);
        end

        function joint_wraps_finds_the_angle_and_wrap_of_each_target(tc)
            % Two noise-free targets in one cell, with every combination of wrap counts.
            th = deg2rad([-3, 6]);
            f0 = 0.2;
            for name = {'uw_2x4', 'awr1843_3x4'}
                arr = mimo.array.load_layout(name{1});
                A = mimo.array.steering(arr.virtual, th);
                for m1 = 0:arr.nTx - 1
                    for m2 = 0:arr.nTx - 1
                        x = [A(:, 1) .* mimo.tdm.motion_phasor(arr, f0 + m1), ...
                            A(:, 2) .* mimo.tdm.motion_phasor(arr, f0 + m2)] * [1; 0.8j];
                        [est, m] = mimo.tdm.joint_wraps(x, arr, f0, 2);
                        tc.verifyEqual(est, th, 'AbsTol', deg2rad(1e-3));
                        tc.verifyEqual(m, [m1, m2]);
                    end
                end
            end
        end

        function hypotheses_pick_the_right_wrap(tc)
            grid = mimo.doa.grid_rad('stepDeg', 0.25, 'limitDeg', 90);
            % Two transmitters, one wrap.
            arr = mimo.array.load_layout('uw_2x4');
            a = mimo.array.steering(arr.virtual, deg2rad(10));
            fTrue = 1.3;
            x = a .* mimo.tdm.motion_phasor(arr, fTrue);
            [y, m] = mimo.tdm.correct_with_hypotheses(x, arr, mimo.tdm.wrap_cycles(fTrue), grid);
            tc.verifyEqual(m, 1);
            tc.verifyEqual(y, a, 'AbsTol', 1e-12);
            % Three transmitters, two wraps.
            arr = mimo.array.load_layout('awr1843_3x4');
            a = mimo.array.steering(arr.virtual, deg2rad(10));
            fTrue = 2.2;
            x = a .* mimo.tdm.motion_phasor(arr, fTrue);
            [y, m] = mimo.tdm.correct_with_hypotheses(x, arr, mimo.tdm.wrap_cycles(fTrue), grid);
            tc.verifyEqual(m, 2);
            tc.verifyEqual(y, a, 'AbsTol', 1e-12);
        end

    end
end
