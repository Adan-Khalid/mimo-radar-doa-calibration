classdef TestBumper < matlab.unittest.TestCase
    %TESTBUMPER  Multilayer slab and the bumper ray model (section 1.13).

    properties (Constant)
        Frequency = 77e9
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function lossless_slab_conserves_energy(tc)
            layers = [mimo.bumper.layer(3.5, 30e-6); mimo.bumper.layer(43, 15e-6); ...
                mimo.bumper.layer(2.47, 2.9e-3)];
            th = deg2rad([0, 20, 45, 70]);
            for pol = ["TE", "TM"]
                [r, t] = mimo.bumper.slab_rt(layers, th, tc.Frequency, 'pol', pol);
                tc.verifySize(r, [1, 4]);
                tc.verifyEqual(abs(r).^2 + abs(t).^2, ones(1, 4), 'AbsTol', 1e-12);
            end
        end

        function lossy_slab_absorbs(tc)
            [r, t] = mimo.bumper.slab_rt(mimo.bumper.layer(2.47 - 0.05j, 2.9e-3), ...
                deg2rad([0; 30]), tc.Frequency);
            tc.verifySize(t, [2, 1]);
            tc.verifyLessThan(abs(r).^2 + abs(t).^2, 1);
        end

        function half_wave_slab_is_transparent_at_normal_incidence(tc)
            c0 = 299792458;
            d = c0 / tc.Frequency / (2 * sqrt(2.47));
            [r, t] = mimo.bumper.slab_rt(mimo.bumper.layer(2.47, d), 0, tc.Frequency);
            tc.verifyLessThan(abs(r), 1e-9);
            tc.verifyEqual(abs(t), 1, 'AbsTol', 1e-9);
        end

        function air_slab_has_unit_insertion_transmission(tc)
            tr = mimo.bumper.insertion_transmission(mimo.bumper.layer(1, 3e-3), ...
                deg2rad([0, 40]), tc.Frequency);
            tc.verifyEqual(real(tr), [1, 1], 'AbsTol', 1e-12);
            tc.verifyEqual(imag(tr), [0, 0], 'AbsTol', 1e-12);
        end

        function one_pass_through_the_plastic_is_minus_153_degrees(tc)
            % 2.92 mm of polypropylene (eps 2.47) at 76.5 GHz: -k0 d (n - 1) = -153.33 deg.
            ph = rad2deg(mimo.bumper.single_pass_phase(2.47, 2.92e-3, 76.5e9));
            tc.verifyEqual(ph, -153.3, 'AbsTol', 0.05);
        end

        function config_is_read_with_null_curvature_as_flat(tc)
            b = mimo.bumper.load_bumper();
            tc.verifyEqual(b.name, 'default');
            tc.verifyEqual(numel(b.layers), 3);
            tc.verifyEqual(b.layers(3).epsR, complex(2.47, -2.47 * 0.003), 'AbsTol', 1e-15);
            tc.verifyEqual(b.layers(3).thicknessM, 2.9e-3, 'RelTol', 1e-12);
            tc.verifyEqual(b.curvatureRadiusM, Inf);
            tc.verifyEqual(real(b.faceReflection), -0.6);
            tc.verifyEqual(b.pol, 'TE');
            b = mimo.bumper.load_bumper('unpainted', [], 'tilt_deg', 5, ...
                'curvatureRadiusM', 0.2);
            tc.verifyEqual(numel(b.layers), 1);
            tc.verifyEqual(b.tiltDeg, 5);
            tc.verifyEqual(b.curvatureRadiusM, 0.2);
            b = mimo.bumper.load_bumper('default', [], 'curvatureRadiusM', []);
            tc.verifyEqual(b.curvatureRadiusM, Inf);
            tc.verifyError(@() mimo.bumper.load_bumper('default', [], 'colour', 1), ...
                'mimo:bumper:badOverride');
            tc.verifyError(@() mimo.bumper.load_bumper('glass'), 'mimo:bumper:unknownBumper');
        end

        function untilted_flat_bumper_keeps_the_phase_differences(tc)
            % Bounces of an untilted wall come back from the same angle: every antenna gets
            % the same factor at a given angle, so the angle is not changed.
            arr = mimo.array.load_layout('uw_2x4');
            th = deg2rad(-80:5:80);
            b = mimo.bumper.load_bumper('default', [], 'tiltDeg', 0);
            q = mimo.bumper.virtual_response(arr, th, b) ./ mimo.array.steering(arr.virtual, th);
            tc.verifyLessThan(max(abs(q - q(1, :)), [], 'all'), 1e-12);
            % The bumper does change the level: the factor is not 1.
            tc.verifyGreaterThan(max(abs(abs(q(1, :)) - 1)), 1e-3);
        end

        function flat_bumper_without_bounces_has_no_angle_error_at_any_tilt(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            th = deg2rad(-50:10:50);
            for tilt = [0, 10]
                b = mimo.bumper.load_bumper('default', [], 'tiltDeg', tilt, 'faceReflection', 0);
                q = mimo.bumper.virtual_response(arr, th, b) ./ ...
                    mimo.array.steering(arr.virtual, th);
                tc.verifyLessThan(max(abs(q - q(1, :)), [], 'all'), 1e-12);
            end
        end

        function tilted_or_curved_bumper_changes_the_phase_differences(tc)
            arr = mimo.array.load_layout('uw_2x4');
            th = deg2rad(-50:10:50);
            for over = {{'tiltDeg', 5}, {'curvatureRadiusM', 0.2}}
                b = mimo.bumper.load_bumper('default', [], over{1}{:});
                q = mimo.bumper.virtual_response(arr, th, b) ./ ...
                    mimo.array.steering(arr.virtual, th);
                tc.verifyGreaterThan(max(abs(q ./ q(1, :) - 1), [], 'all'), 1e-3);
            end
        end

        function virtual_response_is_transmit_kron_receive(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            b = mimo.bumper.load_bumper('default', [], 'tiltDeg', 5, 'curvatureRadiusM', 0.5);
            th = deg2rad([-20, 15]);
            centre = mean([arr.tx(:, 1); arr.rx(:, 1)]);
            V = mimo.bumper.virtual_response(arr, th, b);
            tc.verifySize(V, [12, 2]);
            for j = 1:2
                expected = kron(mimo.bumper.response(arr.tx, th(j), b, centre), ...
                    mimo.bumper.response(arr.rx, th(j), b, centre));
                tc.verifyLessThan(max(abs(V(:, j) - expected)), 1e-14);
            end
        end

    end
end
