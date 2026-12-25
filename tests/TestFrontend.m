classdef TestFrontend < matlab.unittest.TestCase
    %TESTFRONTEND  FMCW front end on synthetic frames, labels and recordings (section 1.1).

    properties
        Radar
        Settings
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
            tc.Radar = mimo.frontend.radar_config();
            tc.Settings = mimo.frontend.load_settings();
        end

    end

    methods (Test)

        function radar_limits_match_hand_calculation(tc)
            r = tc.Radar;
            tc.verifyEqual(r.samplingTimeS, 32e-6, 'RelTol', 1e-12);
            tc.verifyEqual(r.sampledBandwidthHz, 672e6, 'RelTol', 1e-12);
            tc.verifyEqual(r.chirpRepetitionS, 120e-6, 'RelTol', 1e-12);
            tc.verifyEqual(r.rangeResolutionM, 0.2231, 'AbsTol', 1e-4);
            tc.verifyEqual(r.maxRangeM, 28.55, 'AbsTol', 0.01);
            tc.verifyEqual(r.maxRangeM, r.adcSamples * r.rangeResolutionM, 'RelTol', 1e-12);
            tc.verifyEqual(r.wavelengthM, 3.8765e-3, 'RelTol', 1e-4);
            tc.verifyEqual(r.maxSpeedMps, 8.076, 'AbsTol', 1e-3);
            tc.verifyEqual(r.speedResolutionMps, 0.06334, 'AbsTol', 1e-5);
            tc.verifyEqual(r.angleResolutionDeg, 14.32, 'AbsTol', 0.01);
            tc.verifyEqual(r.frameBytes, 1044480);
            tc.verifyEqual(r.nVirtual, 8);
        end

        function settings_file_has_the_final_values(tc)
            s = tc.Settings;
            tc.verifyEqual(s.guard, [2, 2]);
            tc.verifyEqual(s.train, [8, 4]);
            tc.verifyEqual(s.pfa, 1e-4);
            tc.verifyEqual(s.osRankFraction, 0.75);
            tc.verifyEmpty(s.rangeNfft);
            tc.verifyEqual(s.angleNfft, 64);
            tc.verifyTrue(s.couplingCorrection && s.peakGrouping && s.interpolate);
            tc.verifyFalse(s.removeStatic || s.tdmCorrection);
            tc.verifyEqual(mimo.frontend.n_training_cells(s.guard, s.train), 248);
        end

        function periodic_hann_window(tc)
            ref = [0; 0.146446609406726; 0.5; 0.853553390593274; 1; 0.853553390593274; ...
                0.5; 0.146446609406726];
            tc.verifyEqual(mimo.frontend.get_window('hann', 8), ref, 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.frontend.get_window('rect', 3), ones(3, 1));
            tc.verifyError(@() mimo.frontend.get_window('kaiser', 3), ...
                'mimo:frontend:unknownWindow');
        end

        function range_fft_keeps_tone_amplitude(tc)
            target = struct('rangeM', 40 * tc.Radar.rangeResolutionM, 'speedMps', 0, ...
                'azimuthDeg', 0, 'snrDb', 0);
            frame = simulate_frame(tc.Radar, target, 0, 1, false);
            for name = ["rect", "hann"]
                rc = mimo.frontend.range_fft(frame, 'window', name);
                tc.verifyEqual(abs(rc(41, 1, 1, 1)), 1, 'RelTol', 1e-3, char(name));
            end
        end

        function virtual_array_is_transmitter_major(tc)
            x = zeros(1, 1, 4, 2);
            x(1, 1, :, 1) = 0:3;
            x(1, 1, :, 2) = 4:7;
            tc.verifyEqual(reshape(mimo.frontend.virtual_array(x), 1, []), 0:7);
        end

        function target_lands_in_right_cells(tc)
            r = tc.Radar;
            target = struct('rangeM', 10, 'speedMps', 3, 'azimuthDeg', 0, 'snrDb', 0);
            frame = simulate_frame(r, target, 0, 1, false);
            [~, p] = mimo.frontend.range_doppler(frame, tc.Settings);
            [~, idx] = max(p(:));
            [ri, di] = ind2sub(size(p), idx);
            rAxis = mimo.frontend.range_axis(r);
            vAxis = mimo.frontend.speed_axis(r);
            tc.verifyLessThanOrEqual(abs(rAxis(ri) - 10), r.rangeResolutionM);
            tc.verifyLessThanOrEqual(abs(vAxis(di) - 3), r.speedResolutionMps);
            tc.verifyEqual(vAxis(floor(r.loops / 2) + 1), 0);
        end

        function angle_bins_and_sign(tc)
            tc.verifyEqual(mimo.frontend.bin_to_azimuth_deg(33, 64), 0);
            tc.verifyEqual(mimo.frontend.bin_to_azimuth_deg(1, 64), -90);
            ax = mimo.frontend.angle_axis_deg(64);
            tc.verifyEqual(mimo.frontend.bin_to_azimuth_deg(1:64, 64), ax, 'AbsTol', 1e-12);
            az = 20;
            x = exp(1j * pi * (0:7) * sind(az));
            spec = abs(mimo.frontend.angle_fft(x, 'nFft', 1024)).^2;
            [~, k] = max(spec);
            tc.verifyEqual(mimo.frontend.bin_to_azimuth_deg(k, 1024), az, 'AbsTol', 0.2);
        end

        function process_frame_finds_simulated_targets(tc)
            r = tc.Radar;
            targets = struct('rangeM', {7.3, 15.6}, 'speedMps', {-2, 3.1}, ...
                'azimuthDeg', {-20, 25}, 'snrDb', {-10, -10});
            frame = simulate_frame(r, targets, 1, 3, false);
            [pts, rdv, power, noise, mask] = mimo.frontend.process_frame(frame, r, ...
                tc.Settings, 'frame', 12);
            tc.verifySize(rdv, [128, 255, 8]);
            tc.verifySize(power, [128, 255]);
            tc.verifyEqual(size(noise), size(mask));
            tc.verifyEqual(height(pts), nnz(mask));
            tc.verifyTrue(all(pts.frame == 12));
            for i = 1:numel(targets)
                t = targets(i);
                rMid = t.rangeM + t.speedMps * r.activeTimeS / 2;
                [~, j] = min(hypot(pts.range_m - rMid, pts.speed_mps - t.speedMps));
                tc.verifyLessThan(abs(pts.range_m(j) - rMid), 0.05);
                tc.verifyLessThan(abs(pts.speed_mps(j) - t.speedMps), 0.02);
                tc.verifyLessThan(abs(pts.azimuth_deg(j) - t.azimuthDeg), 1.5);
                tc.verifyGreaterThan(pts.snr_db(j), 20);
                tc.verifyEqual(pts.x_m(j), pts.range_m(j) * sind(pts.azimuth_deg(j)), ...
                    'AbsTol', 1e-12);
            end
        end

        function tdm_correction_removes_the_motion_bias(tc)
            r = tc.Radar;
            target = struct('rangeM', 9, 'speedMps', 6, 'azimuthDeg', 0, 'snrDb', -10);
            frame = simulate_frame(r, target, 1, 4, true);
            s = tc.Settings;
            pts = mimo.frontend.process_frame(frame, r, s);
            [~, j] = max(pts.snr_db);
            biased = abs(pts.azimuth_deg(j));
            s.tdmCorrection = true;
            pts = mimo.frontend.process_frame(frame, r, s);
            [~, j] = max(pts.snr_db);
            tc.verifyGreaterThan(biased, 3);
            tc.verifyLessThan(abs(pts.azimuth_deg(j)), 1.5);
        end

        function os_factor_matches_closed_form(tc)
            alpha = mimo.frontend.os_cfar_alpha(24, 18, 1e-3);
            tc.verifyEqual(mimo.frontend.os_pfa_exponential(alpha, 24, 18), 1e-3, 'RelTol', 1e-6);
            tc.verifyEqual(mimo.frontend.os_pfa(alpha, 24, 18), 1e-3, 'RelTol', 1e-6);
            tc.verifyEqual(mimo.frontend.os_pfa(2.5, 40, 30), ...
                mimo.frontend.os_pfa_exponential(2.5, 40, 30), 'RelTol', 1e-6);
            % More channels: the noise varies less, so a smaller factor gives the same Pfa.
            alpha8 = mimo.frontend.os_cfar_alpha(248, 186, 1e-4, 'nChannels', 8);
            tc.verifyEqual(mimo.frontend.os_pfa(alpha8, 248, 186, 'nChannels', 8), 1e-4, ...
                'RelTol', 1e-6);
            tc.verifyLessThan(alpha8, mimo.frontend.os_cfar_alpha(248, 186, 1e-4));
        end

        function os_false_alarm_rate_on_gamma_noise(tc)
            stream = RandStream('mt19937ar', 'Seed', 3);
            k = 8;
            pfa = 1e-2;
            power = sum(-log(rand(stream, 128, 255, k)), 3);
            [mask, threshold, noise] = mimo.frontend.os_cfar_2d(power, 'pfa', pfa, ...
                'nChannels', k);
            inner = 11:118;   % the training window stays inside the map
            measured = mean(mask(inner, :), 'all');
            tc.verifyGreaterThan(measured, 0.7 * pfa);
            tc.verifyLessThan(measured, 1.3 * pfa);
            tc.verifyEqual(median(noise(:)), k, 'RelTol', 0.05);
            tc.verifyTrue(all(isfinite(threshold(:))));
            % Candidates: the same values where asked, nothing elsewhere.
            cand = mimo.frontend.local_maxima(power);
            [mask2, threshold2] = mimo.frontend.os_cfar_2d(power, 'pfa', pfa, ...
                'nChannels', k, 'candidates', cand);
            tc.verifyEqual(threshold2(cand), threshold(cand));
            tc.verifyTrue(all(isinf(threshold2(~cand))));
            tc.verifyEqual(mask2, mask & cand);
        end

        function padding_mirrors_range_and_wraps_doppler(tc)
            tc.verifyEqual(mimo.frontend.pad_index(4, 2, 'mirror'), [3, 2, 1, 2, 3, 4, 3, 2]);
            tc.verifyEqual(mimo.frontend.pad_index(4, 2, 'wrap'), [3, 4, 1, 2, 3, 4, 1, 2]);
            tc.verifyEqual(mimo.frontend.pad_index(1, 1, 'mirror'), [1, 1, 1]);
        end

        function local_maxima_wrap_in_doppler(tc)
            p = zeros(5, 6);
            p(3, 1) = 4;
            p(3, 6) = 5;   % neighbour of (3, 1) through the wrap
            p(1, 3) = 2;   % edge cell in range
            lm = mimo.frontend.local_maxima(p);
            tc.verifyFalse(lm(3, 1));
            tc.verifyTrue(lm(3, 6));
            tc.verifyTrue(lm(1, 3));
        end

        function local_maxima_match_brute_force(tc)
            stream = RandStream('mt19937ar', 'Seed', 5);
            p = -rand(stream, 6, 5);
            p(2, 2) = p(1, 2);   % a tie
            lm = mimo.frontend.local_maxima(p);
            [nR, nD] = size(p);
            for i = 1:nR
                for j = 1:nD
                    rows = i + (-1:1);
                    rows(rows < 1) = 2;          % mirrored about the first cell
                    rows(rows > nR) = nR - 1;    % and about the last
                    cols = mod(j - 2:j, nD) + 1;
                    tc.verifyEqual(lm(i, j), p(i, j) >= max(p(rows, cols), [], 'all'));
                end
            end
            tc.verifyEqual(mimo.frontend.peak_grouping(p, true(nR, nD)), lm);
        end

        function parabolic_offset_of_a_parabola(tc)
            x0 = 0.3;
            f = @(x) -(x - x0).^2;
            tc.verifyEqual(mimo.frontend.parabolic_offset(f(-1), f(0), f(1)), x0, 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.frontend.parabolic_offset(1, 0, 1), 0);
            tc.verifyEqual(mimo.frontend.parabolic_offset(0, 1, 1.9), 0.5);
        end

        function label_speeds_on_straight_tracks(tc)
            T = 0.1;
            k = (0:30).';
            n = numel(k);
            uid = [ones(n, 1); 2 * ones(n, 1)];
            px = [zeros(n, 1); -2 + 1.5 * k * T];
            py = [5 + 3 * k * T; 8 * ones(n, 1)];
            labels = table([k; k], uid, px, py, 'VariableNames', {'frame', 'uid', 'px', 'py'});
            labels(end + 1, :) = {15, 1, 0, 9};   % uid 1 doubled in frame 15
            s = mimo.frontend.label_speeds(labels, T);
            one = s(s.uid == 1, :);
            two = s(s.uid == 2, :);
            tc.verifyEqual(two.frame, (4:26).');
            tc.verifyEqual(one.frame, setdiff(4:26, 15).');
            tc.verifyEqual(one.radial_speed_mps, 3 * ones(height(one), 1), 'AbsTol', 1e-9);
            tc.verifyEqual(one.ground_speed_mps, 3 * ones(height(one), 1), 'AbsTol', 1e-9);
            tc.verifyEqual(two.ground_speed_mps, 1.5 * ones(height(two), 1), 'AbsTol', 1e-9);
        end

        function label_speeds_drop_label_jumps(tc)
            T = 1 / 30;
            k = (0:80).';
            py = 10 + zeros(size(k));
            py(k >= 40) = 20;
            labels = table(k, 7 * ones(size(k)), zeros(size(k)), py, ...
                'VariableNames', {'frame', 'uid', 'px', 'py'});
            s = mimo.frontend.label_speeds(labels, T);
            tc.verifyFalse(any(s.frame == 40));
            tc.verifyTrue(any(s.frame == 20));
            tc.verifyEqual(s.ground_speed_mps(s.frame == 20), 0, 'AbsTol', 1e-9);
        end

        function match_frame_gates_by_class(tc)
            pts = points_table([10, 0, 0, 20]);   % range, azimuth, speed, snr
            labels = label_table([0, 1.8, 10; 5, 1.8, 10; 9, 1.8, 10]);   % cls, px, py
            rows = mimo.frontend.match_frame(pts, labels);
            tc.verifyEqual(rows.detected, [false; true; true]);
            tc.verifyEqual(rows.n_points, [0; 1; 1]);
            tc.verifyEqual(rows.label_range_m(1), hypot(1.8, 10), 'AbsTol', 1e-12);
            gates = struct('classes', 0, 'metres', 2.0, 'default', 1.0);
            rows = mimo.frontend.match_frame(pts, labels, 'gates', gates);
            tc.verifyEqual(rows.detected, [true; false; false]);
        end

        function match_frame_takes_strongest_moving_point(tc)
            pts = points_table([10, 0, 0, 30; 10.3, 1, 2.1, 15]);
            labels = label_table([2, 0, 10]);
            rows = mimo.frontend.match_frame(pts, labels, 'radial', 2.0);
            tc.verifyEqual(rows.speed_mps, 2.1);
            tc.verifyEqual(rows.point, 2);
            tc.verifyTrue(rows.speed_matched);
            rows = mimo.frontend.match_frame(pts, labels);
            tc.verifyEqual(rows.speed_mps, 0);
            tc.verifyEqual(rows.snr_db, 30);
            tc.verifyFalse(rows.speed_matched);
            w = 10.^([30; 15] / 10);
            tc.verifyEqual(rows.range_m, sum(w .* [10; 10.3]) / sum(w), 'AbsTol', 1e-12);
            % Speeds near the largest speed fold over.
            pts = points_table([10, 0, -7.95, 20]);
            rows = mimo.frontend.match_frame(pts, labels, 'radial', 7.9, 'vMax', 8);
            tc.verifyTrue(rows.speed_matched);
            rows = mimo.frontend.match_frame(pts, labels, 'radial', 7.9);
            tc.verifyFalse(rows.speed_matched);
            tc.verifyEqual(mimo.frontend.wrap_speed([-15.85, 0.2, 9], 8), [0.15, 0.2, -7], ...
                'AbsTol', 1e-12);
        end

        function read_labels_from_text(tc)
            folder = tc.temp_folder();
            file = fullfile(folder, 'labels.csv');
            write_text(file, sprintf('12.00,80,0.5,9.25,1.7,0.6\r\n3,2,-1,4\r\n2.5,2,1,2,3,4\r\n'));
            T = mimo.frontend.read_labels(file);
            tc.verifyEqual(T.Properties.VariableNames, {'uid', 'cls', 'px', 'py', 'wid', 'len'});
            tc.verifyEqual(T.uid, [12; 2]);   % halves round to even
            tc.verifyEqual(T.cls, [80; 2]);
            tc.verifyEqual(T.py, [9.25; 2]);
            empty = fullfile(folder, 'empty.csv');
            write_text(empty, '');
            tc.verifyEqual(height(mimo.frontend.read_labels(empty)), 0);
            tc.verifyEqual(width(mimo.frontend.read_labels(empty)), 6);
            tc.verifyEqual(height(mimo.frontend.read_labels(fullfile(folder, 'none.csv'))), 0);
        end

        function read_frame_returns_complex_double(tc)
            folder = tc.temp_folder();
            adcData = single(complex(reshape(1:16, 2, 2, 2, 2), 1)); %#ok<NASGU>
            file = fullfile(folder, '000002.mat');
            save(file, 'adcData');
            adc = mimo.frontend.read_frame(file);
            tc.verifyClass(adc, 'double');
            tc.verifyFalse(isreal(adc));
            tc.verifyEqual(adc, complex(reshape(1:16, 2, 2, 2, 2), 1));
            adcData = zeros(2, 2, 2); %#ok<NASGU>
            save(fullfile(folder, 'flat.mat'), 'adcData');
            tc.verifyError(@() mimo.frontend.read_frame(fullfile(folder, 'flat.mat')), ...
                'mimo:frontend:badFrame');
            other = 1; %#ok<NASGU>
            save(fullfile(folder, 'other.mat'), 'other');
            % load warns about the missing variable before read_frame raises its own error.
            tc.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                'MATLAB:load:variableNotFound'));
            tc.verifyError(@() mimo.frontend.read_frame(fullfile(folder, 'other.mat')), ...
                'mimo:frontend:badFrame');
            tc.verifyError(@() mimo.frontend.read_frame(fullfile(folder, 'none.mat')), ...
                'mimo:frontend:noFile');
        end

        function frame_and_recording_listing(tc)
            root = tc.temp_folder();
            seq = fullfile(root, '2019_04_09_abc0');
            mkdir(fullfile(seq, 'radar_raw_frame'));
            for k = [10, 2, 3]
                write_text(fullfile(seq, 'radar_raw_frame', sprintf('%06d.mat', k)), '');
            end
            mkdir(fullfile(root, '2019_05_09_noframes'));
            mkdir(fullfile(root, 'notes'));
            files = mimo.frontend.frame_paths(seq);
            tc.verifyEqual(mimo.frontend.frame_number(files), [2; 3; 10]);
            tc.verifyEqual(mimo.frontend.list_sequences(root), {'2019_04_09_abc0'});
            tc.verifyEqual(mimo.frontend.split_sequences(root, 'tuning'), {'2019_04_09_abc0'});
            tc.verifyEmpty(mimo.frontend.split_sequences(root, 'test'));
            tc.verifyEqual(mimo.frontend.split_of('2019_04_09_pms1000'), 'tuning');
            tc.verifyEqual(mimo.frontend.split_of('2019_05_29_pcms005'), 'test');
            tc.verifyEmpty(mimo.frontend.split_of('2020_01_01_x'));
            tc.verifyEmpty(mimo.frontend.split_of('short'));
            tc.verifyEqual(mimo.frontend.sequence_day('2019_05_29_pcms005'), '2019-05-29');
            [~, name] = fileparts(mimo.frontend.label_path(seq, 7));
            tc.verifyEqual(name, '0000000007');
        end

        function data_root_finds_the_recordings(tc)
            base = tc.temp_folder();
            tc.applyFixture(matlab.unittest.fixtures.EnvironmentVariableFixture( ...
                'MIMO_DATA_ROOT', base));
            tc.verifyEqual(mimo.frontend.data_root('base', true), base);
            tc.verifyError(@() mimo.frontend.data_root(), 'mimo:frontend:noRecordings');
            inner = fullfile(base, 'Automotive');
            mkdir(fullfile(inner, '2019_04_09_abc0', 'radar_raw_frame'));
            mkdir(fullfile(base, 'other'));
            tc.verifyEqual(mimo.frontend.data_root(), inner);
            mkdir(fullfile(base, '2019_05_09_def1', 'radar_raw_frame'));
            tc.verifyEqual(mimo.frontend.data_root(), base);
        end

        function recording_source_of_unpacked_folders(tc)
            base = tc.temp_folder();
            tc.applyFixture(matlab.unittest.fixtures.EnvironmentVariableFixture( ...
                'MIMO_DATA_ROOT', base));
            tc.verifyError(@() mimo.frontend.recording_source(), 'mimo:frontend:noRecordings');
            % An archive with the wrong size is not used.
            write_text(fullfile(base, 'Automotive.zip'), 'partial');
            inner = fullfile(base, 'Automotive');
            counts = [3, 2];
            names = {'2019_04_09_abc0', '2019_05_09_def1'};
            for i = 1:2
                mkdir(fullfile(inner, names{i}, 'radar_raw_frame'));
                for k = 1:counts(i)
                    write_text(fullfile(inner, names{i}, 'radar_raw_frame', ...
                        sprintf('%06d.mat', k)), '');
                end
            end
            src = mimo.frontend.recording_source();
            tc.verifyEqual(src.kind, 'folders');
            tc.verifyEqual(src.root, inner);
            tc.verifyEqual(src.names, names(:));
            tc.verifyEqual(src.frames, counts(:));
            tc.verifyEmpty(src.zip);
        end

        function extraction_on_a_synthetic_recording(tc)
            % A tuning-day recording: frame files 2 to 20 and a car labelled in frames 0 to
            % 20, moving away at 3 m/s. The step of 3 with 'maxFrames' 3 reads frames 2, 5
            % and 8 (the other files are never opened). Frame 2 has too few labelled
            % neighbours for a speed.
            r = tc.Radar;
            root = tc.temp_folder();
            name = '2019_04_09_synthetic0';
            seq = tc.synthetic_recording(fullfile(root, name));
            az = 10;
            v = 3;
            realCfg = mimo.util.config('real');
            cacheFile = fullfile(root, 'cache', [name, '.mat']);
            [rows, X, info] = mimo.frontend.extract_sequence(seq, r, tc.Settings, realCfg, ...
                'cacheFile', cacheFile, 'maxFrames', 3);
            tc.verifyEqual(info.split, 'tuning');
            tc.verifyEqual(info.frameStep, 3);
            tc.verifyEqual(info.framesProcessed, 3);
            tc.verifyTrue(info.complete);
            tc.verifyEqual(rows.frame, [2; 5; 8]);
            tc.verifyEqual(rows.uid, [5; 5; 5]);
            tc.verifyEqual(rows.speed_known, [false; true; true]);
            tc.verifyEqual(rows.moving, [false; true; true]);
            tc.verifyEqual(rows.speed_matched, [false; true; true]);
            tc.verifyEqual(rows.label_radial_speed_mps(2:3), [v; v], 'AbsTol', 1e-4);
            tc.verifyEqual(rows.speed_mps, v * ones(3, 1), 'AbsTol', 0.02);
            tc.verifyEqual(rows.fmcw_azimuth_deg, az * ones(3, 1), 'AbsTol', 1.5);
            tc.verifyEqual(rows.range_m, rows.label_range_m, 'AbsTol', 0.05);
            tc.verifyEqual(rows.doppler_cycles, ...
                rows.speed_mps * 2 * r.chirpRepetitionS / r.wavelengthM, 'RelTol', 1e-12);
            tc.verifySize(X, [8, 3]);
            a = exp(1j * pi * (0:7).' * sind(rows.fmcw_azimuth_deg(1)));
            tc.verifyGreaterThan(abs(a' * X(:, 1)) / (norm(a) * norm(X(:, 1))), 0.99);

            % Resume: a cache that stopped after the first frame gives the same result.
            C = load(cacheFile);
            info0 = C.info;
            info0.complete = false;
            info0.framesProcessed = 1;
            rowsPart = C.rows(1, :);
            XPart = C.X(:, 1);
            save_cache_file(cacheFile, rowsPart, XPart, info0);
            [rows2, X2, info2] = mimo.frontend.extract_sequence(seq, r, tc.Settings, realCfg, ...
                'cacheFile', cacheFile, 'maxFrames', 3);
            tc.verifyEqual(rows2, rows);
            tc.verifyEqual(X2, X);
            tc.verifyTrue(info2.complete);

            % Merge: one file with recording, split and day columns.
            outFile = fullfile(root, 'export', 'snapshots.mat');
            [rowsM, XM, infoM] = mimo.frontend.merge_cache(fullfile(root, 'cache'), outFile);
            tc.verifyTrue(isfile(outFile));
            tc.verifyEqual(XM, X);
            tc.verifyEqual(rowsM.recording, repmat({name}, 3, 1));
            tc.verifyEqual(rowsM.split, repmat({'tuning'}, 3, 1));
            tc.verifyEqual(rowsM.day, repmat({'2019-04-09'}, 3, 1));
            tc.verifyEqual(infoM.recordings, {name});
            tc.verifyEqual(infoM.rowsPerRecording, 3);
        end

        function parts_of_a_remote_archive(tc)
            % A small archive read as if it were online: its directory comes from its last
            % bytes, and one folder is downloaded, unpacked and compared.
            folder = tc.temp_folder();
            names = {'2019_04_09_abc0', '2019_05_09_def1'};
            content = @(i, k) sprintf('recording %d frame %d %s', i, k, repmat('x', 1, 50 * k));
            for i = 1:2
                seq = fullfile(folder, 'Automotive', names{i});
                mkdir(fullfile(seq, 'radar_raw_frame'));
                mkdir(fullfile(seq, 'images_0'));
                for k = 1:3
                    write_text(fullfile(seq, 'radar_raw_frame', sprintf('%06d.mat', k)), ...
                        content(i, k));
                    write_text(fullfile(seq, 'images_0', sprintf('%06d.jpg', k)), 'image');
                end
            end
            archive = fullfile(folder, 'all.zip');
            zip(archive, 'Automotive', folder);
            fid = fopen(archive, 'r');
            bytes = fread(fid, Inf, '*uint8').';
            fclose(fid);
            whole = mimo.frontend.zip_directory(bytes, numel(bytes));
            D = mimo.frontend.zip_directory(bytes(whole.start - 9:end), numel(bytes));
            tc.verifyEqual(D, whole);
            tc.verifyEqual(sum(endsWith(D.names, '.mat')), 6);
            tc.verifyEqual(D.names, names_in_place(bytes, D.offset));

            url = ['file://', repmat('/', 1, ispc), strrep(archive, '\', '/')];
            part = fullfile(folder, 'part.zip');
            wanted = 'Automotive/2019_05_09_def1/radar_raw_frame/';
            mimo.frontend.fetch_member(D, url, wanted, part);
            files = unzip(part, fullfile(folder, 'out'));
            tc.verifyNumElements(files, 3);
            for k = 1:3
                got = fileread(fullfile(folder, 'out', wanted, sprintf('%06d.mat', k)));
                tc.verifyEqual(got, content(2, k));
            end

            tc.verifyError(@() mimo.frontend.zip_directory(bytes(1:50), numel(bytes)), ...
                'mimo:frontend:zipDirectory');
            tc.verifyError(@() mimo.frontend.zip_directory(bytes(whole.start + 5:end), ...
                numel(bytes)), 'mimo:frontend:zipDirectory');
            tc.verifyError(@() mimo.frontend.fetch_member(D, url, 'none/', part), ...
                'mimo:frontend:noMember');
            % Fewer bytes than asked for is an error, and nothing is left behind.
            tc.verifyError(@() mimo.frontend.fetch_range(url, numel(bytes) - 10, ...
                numel(bytes) + 10, part), 'mimo:frontend:download');
            tc.verifyFalse(isfile(part));
        end

        function directory_of_an_archive_over_4_gb(tc)
            % The zip64 records of an archive of 6 GB with one member at 5 GB, written by
            % hand after the format's description.
            start = 6e9;
            position = 5e9;
            name = uint8('a/b.mat');
            le = @(v, n) uint8(mod(floor(v ./ 256.^(0:n - 1)), 256));
            big = le(4294967295, 4);
            entry = [uint8([80, 75, 1, 2]), le(45, 2), le(45, 2), le(0, 2), le(8, 2), ...
                le(0, 8), le(1000, 4), le(3000, 4), le(numel(name), 2), le(17, 2), ...
                le(0, 10), big, name, le(21589, 2), le(1, 2), le(9, 1), le(1, 2), le(8, 2), ...
                le(position, 8)];
            record = [uint8([80, 75, 6, 6]), le(44, 8), le(45, 2), le(45, 2), le(0, 8), ...
                le(1, 8), le(1, 8), le(numel(entry), 8), le(start, 8)];
            locator = [uint8([80, 75, 6, 7]), le(0, 4), le(start + numel(entry), 8), le(1, 4)];
            last = [uint8([80, 75, 5, 6]), le(0, 4), le(1, 2), le(1, 2), ...
                le(numel(entry), 4), big, le(0, 2)];
            tail = [uint8(1:20), entry, record, locator, last];
            D = mimo.frontend.zip_directory(tail, start + numel(tail) - 20);
            tc.verifyEqual(D.names, {'a/b.mat'});
            tc.verifyEqual([D.offset, D.compressed, D.size, D.start], ...
                [position, 1000, 3000, start]);
        end

        function archive_check_spots_a_quota_page(tc)
            folder = tc.temp_folder();
            tc.verifyEmpty(mimo.frontend.archive_problem(fullfile(folder, 'none.zip')));
            write_bytes(fullfile(folder, 'empty.zip'), uint8([]));
            tc.verifyEmpty(mimo.frontend.archive_problem(fullfile(folder, 'empty.zip')));
            write_bytes(fullfile(folder, 'good.zip'), uint8([80, 75, 3, 4, 20, 0]));
            tc.verifyEmpty(mimo.frontend.archive_problem(fullfile(folder, 'good.zip')));
            write_bytes(fullfile(folder, 'quota.zip'), uint8(['<!DOCTYPE html><html><head>', ...
                '<title>Google Drive - Quota exceeded</title></head></html>']));
            tc.verifySubstring(mimo.frontend.archive_problem(fullfile(folder, 'quota.zip')), ...
                'quota exceeded');
            write_bytes(fullfile(folder, 'page.zip'), uint8('<html><title>Sign in</title>'));
            tc.verifySubstring(mimo.frontend.archive_problem(fullfile(folder, 'page.zip')), ...
                'page title: Sign in');
            write_bytes(fullfile(folder, 'other.zip'), uint8([1, 2, 3, 4]));
            tc.verifySubstring(mimo.frontend.archive_problem(fullfile(folder, 'other.zip')), ...
                'does not start like a zip archive');
        end

    end

    methods (Test, TestTags = {'Slow'})

        function frames_on_thread_workers_give_the_same_rows(tc)
            seq = tc.synthetic_recording(fullfile(tc.temp_folder(), '2019_04_09_synthetic1'));
            realCfg = mimo.util.config('real');
            [rows, X] = mimo.frontend.extract_sequence(seq, tc.Radar, tc.Settings, realCfg, ...
                'maxFrames', 3, 'parallel', false);
            old = getappdata(0, 'mimo_workers');
            tc.addTeardown(@() setappdata(0, 'mimo_workers', old));
            setappdata(0, 'mimo_workers', 2);
            [rows2, X2] = mimo.frontend.extract_sequence(seq, tc.Radar, tc.Settings, ...
                realCfg, 'maxFrames', 3);
            tc.verifyEqual(rows2, rows);
            tc.verifyEqual(X2, X);
        end

    end

    methods

        function seq = synthetic_recording(tc, seq)
            % Frame files 2 to 20 of a tuning-day recording, real frames at 2, 5 and 8 with
            % a car 8 m away at 10 degrees moving away at 3 m/s, labelled in frames 0 to 20.
            r = tc.Radar;
            mkdir(fullfile(seq, 'radar_raw_frame'));
            mkdir(fullfile(seq, 'text_labels'));
            az = 10;
            range0 = 8;
            v = 3;
            for k = 0:20
                rk = range0 + v * k * r.framePeriodS;
                write_text(mimo.frontend.label_path(seq, k), ...
                    sprintf('5,2,%.6f,%.6f,1.8,4.5\n', rk * sind(az), rk * cosd(az)));
            end
            for k = 2:20
                file = fullfile(seq, 'radar_raw_frame', sprintf('%06d.mat', k));
                if any(k == [2, 5, 8])
                    rk = range0 + v * k * r.framePeriodS - v * r.activeTimeS / 2;
                    target = struct('rangeM', rk, 'speedMps', v, 'azimuthDeg', az, ...
                        'snrDb', -10);
                    adcData = single(simulate_frame(r, target, 1, k, false)); %#ok<NASGU>
                    save(file, 'adcData');
                else
                    write_text(file, '');
                end
            end
        end

        function folder = temp_folder(tc)
            fixture = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fixture.Folder;
        end

    end

end

function frame = simulate_frame(radar, targets, noiseStd, seed, tdmMotion)
    % Raw frame (samples x loops x RX x TX) with point targets: fields rangeM, speedMps,
    % azimuthDeg and snrDb (per raw sample and channel, against noise of power noiseStd^2):
    %   s = a exp(j (2 pi fb tFast + 4 pi f0 R / c + pi k sin(azimuth))),
    % R = rangeM + speedMps (tChirp + tFast), fb = 2 S R / c, k = (t - 1) nRx + r - 1. With
    % tdmMotion the second transmitter fires one chirp after the first.
    n = (0:radar.adcSamples - 1).';
    tFast = n / radar.sampleRateHz;
    loop = reshape(0:radar.loops - 1, 1, []);
    rx = reshape(0:radar.nRx - 1, 1, 1, []);
    tx = reshape(0:radar.nTx - 1, 1, 1, 1, []);
    slot = loop * radar.nTx + tx * double(tdmMotion);
    tChirp = slot * radar.chirpDurationS;
    k = tx * radar.nRx + rx;
    frame = zeros(radar.adcSamples, radar.loops, radar.nRx, radar.nTx);
    ref = max(noiseStd, 1);
    for i = 1:numel(targets)
        t = targets(i);
        R = t.rangeM + t.speedMps * (tChirp + tFast);
        fb = 2 * radar.slopeHzPerS * R / radar.c;
        phase = 2 * pi * fb .* tFast + 4 * pi * radar.startFrequencyHz / radar.c * R + ...
            2 * pi * radar.rxSpacingWavelengths * k * sind(t.azimuthDeg);
        frame = frame + ref * 10^(t.snrDb / 20) * exp(1j * phase);
    end
    if noiseStd > 0
        stream = RandStream('mt19937ar', 'Seed', seed);
        frame = frame + (randn(stream, size(frame)) + 1j * randn(stream, size(frame))) * ...
            (noiseStd / sqrt(2));
    end
end

function T = points_table(v)
    % Points from rows [range_m, azimuth_deg, speed_mps, snr_db].
    n = size(v, 1);
    T = table(zeros(n, 1), v(:, 1), v(:, 2), v(:, 3), v(:, 1) .* sind(v(:, 2)), ...
        v(:, 1) .* cosd(v(:, 2)), v(:, 4), ones(n, 1), ones(n, 1), 'VariableNames', ...
        {'frame', 'range_m', 'azimuth_deg', 'speed_mps', 'x_m', 'y_m', 'snr_db', 'range_bin', ...
        'doppler_bin'});
end

function T = label_table(v)
    % Labels from rows [cls, px, py].
    n = size(v, 1);
    T = table((1:n).', v(:, 1), v(:, 2), v(:, 3), ones(n, 1), ones(n, 1), ...
        'VariableNames', {'uid', 'cls', 'px', 'py', 'wid', 'len'});
end

function write_text(file, txt)
    fid = fopen(file, 'w');
    fwrite(fid, txt, 'char');
    fclose(fid);
end

function save_cache_file(file, rows, X, info) %#ok<INUSD>
    save(file, 'rows', 'X', 'info', '-v7');
end

function names = names_in_place(bytes, offset)
    % The names written in a zip file at the given member positions.
    names = cell(numel(offset), 1);
    for i = 1:numel(offset)
        at = offset(i) + 1;
        n = double(typecast(bytes(at + 26:at + 27), 'uint16'));
        names{i} = char(bytes(at + 30:at + 29 + n));
    end
end

function write_bytes(file, bytes)
    fid = fopen(file, 'w');
    fwrite(fid, bytes, 'uint8');
    fclose(fid);
end
