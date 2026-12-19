classdef TestPartcal < matlab.unittest.TestCase
    %TESTPARTCAL  Virtual array with unknown transmitter-block phases (section 1.15).

    properties (TestParameter)
        Layout = {'uw_2x4', 'awr1843_3x4'}
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function offsets_are_applied_per_block_and_removed(tc)
            blocks = [1; 1; 2; 2; 3; 3];
            off = [0, 0.5, -2];
            tc.verifyLessThan(max(abs(mimo.partcal.block_phasor(blocks, off) - ...
                exp(1j * [0; 0; 0.5; 0.5; -2; -2]))), 1e-15);
            X = (1:6).' + 1j * (6:-1:1).' .* [1, 2];
            Y = mimo.partcal.apply_offsets(X, blocks, off);
            tc.verifyLessThan(max(abs(Y(5, :) - X(5, :) * exp(-2j))), 1e-14);
            tc.verifyLessThan(max(abs(mimo.partcal.remove_offsets(Y, blocks, off) - X), [], ...
                'all'), 1e-14);
        end

        function peak_offsets_recover_the_offsets_of_one_source(tc, Layout)
            arr = mimo.array.load_layout(Layout);
            rs = RandStream('mrg32k3a', 'Seed', 4);
            x = arr.virtual(:, 1);
            off = [0; 2 * pi * rand(rs, arr.nTx - 1, 1) - pi];
            th = deg2rad(21);
            X = mimo.partcal.apply_offsets(mimo.array.steering(x, th) * exp(2j * pi * rand(rs)), ...
                arr.txOf, off);
            [est, theta] = mimo.partcal.offsets_from_peak(X, x, arr.txOf);
            tc.verifySize(est, [arr.nTx, 1]);
            tc.verifyLessThan(max(abs(exp(1j * est) - exp(1j * off))), 1e-6);
            tc.verifyLessThan(abs(theta - th), 1e-6);
            % The best offsets turn the magnitude sum into the full-array beam.
            Bm = mimo.partcal.block_beams(X, x, arr.txOf, th);
            beam = abs(sum(exp(-1j * off) .* Bm(:, 1, 1)))^2;
            tc.verifyEqual(mimo.partcal.magnitude_sum(X, x, arr.txOf, th), beam, 'RelTol', 1e-12);
        end

        function shared_positions_give_the_offsets_for_two_sources(tc)
            arr = mimo.array.load_layout('awr1843_3x4');
            x = arr.virtual(:, 1);
            off = [0; 1.1; -2.3];
            X = mimo.partcal.apply_offsets(mimo.array.steering(x, deg2rad([-20, 4])) * ...
                [exp(0.3j); 0.7 * exp(-1.9j)], arr.txOf, off);
            est = mimo.partcal.offsets_from_overlap(X, x, arr.txOf);
            tc.verifySize(est, [3, 1]);
            tc.verifyLessThan(max(abs(exp(1j * est) - exp(1j * off))), 1e-12);
            % The 2 x 4 line has no shared positions.
            line = mimo.array.load_layout('uw_2x4');
            tc.verifyError(@() mimo.partcal.offsets_from_overlap(ones(8, 1), ...
                line.virtual(:, 1), line.txOf), 'mimo:partcal:noSharedPosition');
        end

        function rare_and_block_esprit_are_exact_without_noise(tc, Layout)
            arr = mimo.array.load_layout(Layout);
            rs = RandStream('mrg32k3a', 'Seed', 1);
            x = arr.virtual(:, 1);
            off = [0; 2 * pi * rand(rs, arr.nTx - 1, 1) - pi];
            th = deg2rad([-12, 3]);
            X = mimo.partcal.apply_offsets(mimo.array.steering(x, th) * ...
                exp(2j * pi * rand(rs, 2, 1)), arr.txOf, off);
            res = mimo.partcal.rare(X, 2, 'positions', x, 'blocks', arr.txOf);
            tc.verifySize(res.angles, [1, 2]);
            tc.verifyLessThan(max(abs(res.angles - th)), 1e-6);
            tc.verifySize(res.spectrum, size(res.grid));
            tc.verifyEqual(res.info.blocks, arr.nTx);
            res = mimo.partcal.esprit_in_blocks(X, 2, 'positions', x, 'blocks', arr.txOf);
            tc.verifySize(res.angles, [1, 2]);
            tc.verifyLessThan(max(abs(res.angles - th)), 1e-9);
        end

        function two_sources_twenty_degrees_apart_at_high_snr(tc, Layout)
            % One snapshot, 60 dB per antenna, random phase on every block after the first.
            arr = mimo.array.load_layout(Layout);
            rs = RandStream('mrg32k3a', 'Seed', 2);
            x = arr.virtual(:, 1);
            th = deg2rad([-8, 12]);
            for trial = 1:5
                off = [0; 2 * pi * rand(rs, arr.nTx - 1, 1) - pi];
                s = 1000 * exp(2j * pi * rand(rs, 2, 1));
                X = mimo.partcal.apply_offsets(mimo.array.steering(x, th) * s, arr.txOf, off);
                X = X + sqrt(0.5) * (randn(rs, arr.nVirtual, 1) + 1j * randn(rs, arr.nVirtual, 1));
                res = mimo.partcal.rare(X, 2, 'positions', x, 'blocks', arr.txOf);
                tc.verifySize(res.angles, [1, 2]);
                tc.verifyLessThan(max(abs(rad2deg(res.angles - th))), 0.15);
                res = mimo.partcal.esprit_in_blocks(X, 2, 'positions', x, 'blocks', arr.txOf);
                tc.verifyLessThan(max(abs(rad2deg(res.angles - th))), 0.15);
            end
        end

        function a_different_offset_per_source_is_allowed(tc)
            % Two objects in one cell whose speeds differ by a whole Doppler span: the second
            % block's phase differs by pi between them.
            arr = mimo.array.load_layout('uw_2x4');
            x = arr.virtual(:, 1);
            th = deg2rad([-5, 9]);
            perSource = [0, 0; 0.4, 0.4 + pi];                 % blocks x sources
            A = mimo.array.steering(x, th) .* exp(1j * perSource(arr.txOf, :));
            X = A * [exp(0.7j); exp(-2.1j)];
            res = mimo.partcal.rare(X, 2, 'positions', x, 'blocks', arr.txOf);
            tc.verifyLessThan(max(abs(res.angles - th)), 1e-6);
            res = mimo.partcal.esprit_in_blocks(X, 2, 'positions', x, 'blocks', arr.txOf);
            tc.verifyLessThan(max(abs(res.angles - th)), 1e-9);
            % Forward-backward averaging gives the same angles.
            res = mimo.partcal.esprit_in_blocks(X, 2, 'positions', x, 'blocks', arr.txOf, ...
                'fb', true);
            tc.verifyLessThan(max(abs(res.angles - th)), 1e-9);
        end

        function block_smoothing_needs_equal_uniform_blocks(tc)
            X = ones(8, 1);
            tc.verifyError(@() mimo.partcal.shifted_snapshots(X, [1; 1; 1; 2; 2; 2; 2; 2], 3), ...
                'mimo:partcal:badBlocks');
            tc.verifyError(@() mimo.partcal.shifted_snapshots(X, repelem([1; 2], 4), 3, ...
                'positions', [0; 1; 2; 4; 5; 6; 7; 8]), 'mimo:partcal:badBlocks');
            tc.verifyError(@() mimo.partcal.shifted_snapshots(X, repelem([1; 2], 4), 5), ...
                'mimo:partcal:badBlocks');
            % Columns by shift (0, then 1); rows by block, m antennas from each block.
            Y = mimo.partcal.shifted_snapshots((1:8).', repelem([1; 2], 4), 3);
            tc.verifyEqual(Y, [1, 2; 2, 3; 3, 4; 5, 6; 6, 7; 7, 8]);
            [p, b] = mimo.partcal.sub_array((0:7).', repelem([1; 2], 4), 3);
            tc.verifyEqual(p, [0; 1; 2; 4; 5; 6]);
            tc.verifyEqual(b, [1; 1; 1; 2; 2; 2]);
        end

    end
end
