classdef TestScene < matlab.unittest.TestCase
    %TESTSCENE  Maps, blurring and reading of the recorded moment drawn in the README.

    properties
        Radar
        Settings
        Chain
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
            tc.Radar = mimo.frontend.radar_config();
            tc.Settings = mimo.frontend.load_settings();
            tc.Chain = mimo.real.make_chain('none');
        end

    end

    methods (Test)

        function two_close_walkers_merge_in_the_fft_and_not_in_sbl(tc)
            % 9 degrees apart, a quarter cycle apart at the centre of the array.
            adc = walkers(tc.Radar, [-4, 5], 1.2, 1);
            maps = mimo.scene.direction_maps(adc, tc.Settings, tc.Radar, tc.Chain, ...
                'rangeM', [5, 14.2]);
            tc.verifyGreaterThan(maps.cells, 0);
            [~, row] = max(sum(maps.fft, 2));
            tc.verifyEqual(maps.rangeM(row), 10, 'AbsTol', 0.3);
            [direction, level] = peaks(maps.angleDeg, sum(maps.fft, 1));
            tc.verifyEqual(direction(1), 0.5, 'AbsTol', 1.5);
            tc.verifyLessThan(level(2), -10);
            [direction, level] = peaks(maps.angleDeg, sum(maps.sbl, 1));
            tc.verifyEqual(sort(direction(1:2)), [-4, 5], 'AbsTol', 1);
            tc.verifyGreaterThan(level(2), -3);
            tc.verifyLessThan(level(3), -20);
        end

        function standing_targets_and_noise_are_left_out(tc)
            adc = walkers(tc.Radar, [-4, 5], 0, 2);
            maps = mimo.scene.direction_maps(adc, tc.Settings, tc.Radar, tc.Chain);
            tc.verifyEqual(maps.cells, 0);
            tc.verifyEqual(maps.rangeM, mimo.frontend.range_axis(tc.Radar));
            tc.verifySize(maps.sbl, [tc.Radar.adcSamples, 361]);
            tc.verifyFalse(any(maps.fft(:)) || any(maps.sbl(:)));
        end

        function chain_removes_channel_phases_before_both_methods(tc)
            adc = walkers(tc.Radar, [-4, 5], 1.2, 3);
            phase = [0, 0.4, -0.7, 1.1, 0.2, -0.3, 0.9, -1.2];
            chain = mimo.real.make_chain('gains', 'gainsRe', cos(phase), 'gainsIm', sin(phase));
            args = {tc.Settings, tc.Radar};
            want = mimo.scene.direction_maps(adc, args{:}, tc.Chain, 'rangeM', [9, 11]);
            changed = adc .* reshape(exp(1j * phase), 1, 1, tc.Radar.nRx, tc.Radar.nTx);
            got = mimo.scene.direction_maps(changed, args{:}, chain, 'rangeM', [9, 11]);
            tc.verifyEqual(got.cells, want.cells);
            tc.verifyEqual(got.fft, want.fft, 'AbsTol', 1e-9 * max(want.fft(:)));
            tc.verifyEqual(got.sbl, want.sbl, 'AbsTol', 1e-6 * max(want.sbl(:)));
        end

        function blur_stays_inside_the_ellipse(tc)
            [x, y] = meshgrid(0:79, 0:59);
            img = repmat(uint8(255 * mod(x + y, 2)), 1, 1, 3);
            region = [30, 25, 10, 12];
            out = mimo.scene.blur_regions(img, region, 4);
            distance = hypot((x - region(1)) / region(3), (y - region(2)) / region(4));
            for c = 1:3
                [before, after] = deal(img(:, :, c), out(:, :, c));
                tc.verifyEqual(after(distance >= 1.3), before(distance >= 1.3));
                inside = double(after(distance <= 1));
                tc.verifyEqual(inside, 127.5 * ones(size(inside)), 'AbsTol', 1);
            end
            flat = 90 * ones(40, 40, 'uint8');
            tc.verifyEqual(mimo.scene.blur_regions(flat, [2, 3, 8, 8], 5), flat);
        end

        function saved_scene_reads_back_in_decibels(tc)
            fixture = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fixture.Folder;
            [a, r] = meshgrid(-1:1, [5; 6]);
            fftPower = [0.1; 0.01; 1; 0.5; 0; 0.001];
            T = table(r(:), a(:), fftPower, flipud(fftPower), 'VariableNames', ...
                {'range_m', 'direction_deg', 'fft_power', 'sbl_power'});
            mimo.report.write_table(T(randperm(RandStream('mt19937ar', 'Seed', 1), 6), :), ...
                fullfile(folder, 'scene_maps.csv'));
            mimo.report.write_json(struct('frame', 7), fullfile(folder, 'scene.json'));
            img = uint8(reshape(1:48, 4, 4, 3));
            imwrite(img, fullfile(folder, 'scene_camera.png'));
            scene = mimo.scene.read_scene(folder);
            tc.verifyEqual(scene.info.frame, 7);
            tc.verifyEqual(scene.camera, img);
            tc.verifyEqual(scene.rangeM, [5; 6]);
            tc.verifyEqual(scene.angleDeg, -1:1);
            tc.verifyEqual(scene.fft, reshape(10 * log10(fftPower), 2, 3), 'AbsTol', 1e-9);
            tc.verifyEqual(scene.sbl(2, 1), 10 * log10(fftPower(5)));
        end

    end

end

function adc = walkers(radar, azimuthDeg, speedMps, seed)
    % One frame with two equal targets 10 m away, 0 dB per sample, in noise. The phase of the
    % first is set so that the echoes arrive a quarter cycle apart at the array centre.
    tFast = (0:radar.adcSamples - 1).' / radar.sampleRateHz;
    loop = reshape(0:radar.loops - 1, 1, []);
    k = reshape(0:radar.nVirtual - 1, 1, 1, radar.nRx, radar.nTx);
    R = 10 + speedMps * (loop * radar.nTx * radar.chirpDurationS + tFast);
    echo = 4 * pi * radar.slopeHzPerS * R / radar.c .* tFast + ...
        4 * pi * radar.startFrequencyHz / radar.c * R;
    centre = pi * (radar.nVirtual - 1) / 2 * (sind(azimuthDeg(1)) - sind(azimuthDeg(2)));
    adc = exp(1j * (echo + pi * k * sind(azimuthDeg(1)) + pi / 2 - centre)) + ...
        exp(1j * (echo + pi * k * sind(azimuthDeg(2))));
    stream = RandStream('mt19937ar', 'Seed', seed);
    adc = adc + (randn(stream, size(adc)) + 1j * randn(stream, size(adc))) / sqrt(2);
end

function [direction, level] = peaks(angleDeg, power)
    % Directions and levels (dB below the largest) of the local maxima, largest first.
    k = mimo.doa.local_maxima(power);
    [~, order] = sort(power(k), 'descend');
    k = k(order);
    direction = angleDeg(k);
    level = 10 * log10(power(k) / max(power));
end
