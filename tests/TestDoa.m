classdef TestDoa < matlab.unittest.TestCase
    %TESTDOA  Peak finding and the five estimators against known truth (sections 1.5 to 1.9).

    properties (Constant)
        Deg = pi / 180
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Static)

        function [X, th] = two_sources(waveforms, seed)
            % Two sources 30 degrees apart at 30 dB on an 8-antenna line, 64 snapshots.
            % The waveforms are two DFT bins (orthogonal, so the sample covariance has no
            % cross term) or one bin for both (coherent), and only the noise is random.
            M = 8;
            N = 64;
            n = 0:N - 1;
            th = [-15, 15] * pi / 180;
            w = exp(2j * pi * n / N);
            if strcmp(waveforms, 'coherent')
                S = [w; exp(0.5j) * w];
            else
                S = [w; exp(2j * pi * 3 * n / N)];
            end
            A = mimo.array.steering(mimo.array.ula(M), th);
            rs = RandStream('mrg32k3a', 'Seed', seed);
            X = A * (10^(30 / 20) * S) + mimo.signal.complex_noise(rs, [M, N]);
        end

    end

    methods (Test)

        function grid_has_the_documented_points(tc)
            g = mimo.doa.grid_rad();
            tc.verifySize(g, [1, 1801]);
            tc.verifyEqual(g(1), -pi / 2, 'AbsTol', 1e-15);
            tc.verifyEqual(g(end), pi / 2, 'AbsTol', 1e-12);
            g = mimo.doa.grid_rad('stepDeg', 0.25, 'limitDeg', 60);
            tc.verifySize(g, [1, 481]);
            tc.verifyEqual(g(end), pi / 3, 'AbsTol', 1e-15);
            tc.verifyEqual(diff(g), repmat(0.25 * tc.Deg, 1, 480), 'AbsTol', 1e-15);
        end

        function local_maxima_follow_the_edge_and_plateau_rules(tc)
            % Ends are compared with -Inf; a flat top counts once, at its first sample.
            tc.verifyEqual(mimo.doa.local_maxima([3, 1, 2, 2, 1, 0, 5]), [1, 3, 7]);
            tc.verifyEqual(mimo.doa.local_maxima(ones(1, 5)), 1);
            tc.verifyEmpty(mimo.doa.local_maxima(nan(1, 4)));
        end

        function parabola_vertex_is_exact_for_a_parabola(tc)
            g = (0:10) * 0.01;
            pDb = -3e4 * (g - 0.0437).^2;
            tc.verifyEqual(mimo.doa.parabolic(g, pDb, 5), 0.0437, 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.doa.parabolic(g, pDb, 1), g(1));
            tc.verifyEqual(mimo.doa.parabolic(g, pDb, 11), g(11));
        end

        function find_peaks_refines_and_returns_fewer_angles(tc)
            g = mimo.doa.grid_rad('stepDeg', 0.25);
            % A Gaussian is a parabola in dB, so the three-point vertex is exact.
            p = exp(-(g - 0.2).^2 / 0.01);
            ang = mimo.doa.find_peaks(g, p, 3);
            tc.verifySize(ang, [1, 1]);
            tc.verifyEqual(ang, 0.2, 'AbsTol', 1e-10);
            f = @(t) exp(-(t - 0.2).^2 / 0.01);
            tc.verifyEqual(mimo.doa.find_peaks(g, p, 2, 'refine', f), 0.2, 'AbsTol', 1e-7);
            % Two peaks: k = 1 keeps the larger, k = 2 returns both in ascending order.
            p2 = p + 0.5 * exp(-(g + 0.5).^2 / 0.01);
            tc.verifyEqual(mimo.doa.find_peaks(g, p2, 1), 0.2, 'AbsTol', 1e-10);
            tc.verifyEqual(mimo.doa.find_peaks(g, p2, 2), [-0.5, 0.2], 'AbsTol', 1e-10);
            tc.verifySize(mimo.doa.find_peaks(g, nan(size(g)), 2), [1, 0]);
        end

        function smoothed_covariance_is_hermitian_and_persymmetric(tc)
            rs = RandStream('mrg32k3a', 'Seed', 11);
            X = mimo.signal.complex_noise(rs, [8, 3]);
            R = mimo.doa.smoothed_covariance(X, 'L', 5);
            tc.verifySize(R, [5, 5]);
            tc.verifyEqual(R, R', 'AbsTol', 1e-14);
            J = flip(eye(5), 1);
            tc.verifyEqual(R, J * conj(R) * J, 'AbsTol', 1e-14);
            Rf = mimo.doa.smoothed_covariance(X, 'L', 5, 'fb', false);
            tc.verifyEqual(Rf, Rf', 'AbsTol', 1e-14);
            tc.verifyEqual(mimo.doa.smoothed_covariance(X, 'fb', false), X * X' / 3, ...
                'AbsTol', 1e-14);
            % One snapshot: four subarrays give rank 4, forward-backward lifts it to 5.
            x = X(:, 1);
            tc.verifyEqual(rank(mimo.doa.smoothed_covariance(x, 'L', 5, 'fb', false)), 4);
            tc.verifyEqual(rank(mimo.doa.smoothed_covariance(x, 'L', 5)), 5);
        end

        function noise_subspace_is_orthogonal_to_the_sources(tc)
            th = [-0.3, 0.4];
            A = mimo.array.steering(mimo.array.ula(6), th);
            R = A * diag([4, 2]) * A' + 0.1 * eye(6);
            En = mimo.doa.noise_subspace(R, 2);
            tc.verifySize(En, [6, 4]);
            tc.verifyEqual(abs(En' * A), zeros(4, 2), 'AbsTol', 1e-12);
            tc.verifyEqual(abs(En' * En), eye(4), 'AbsTol', 1e-12);
        end

        function noiseless_esprit_recovers_two_angles(tc)
            th = [-12.5, 17.25] * tc.Deg;
            A = mimo.array.steering(mimo.array.ula(8), th);
            S = mimo.signal.complex_noise(RandStream('mrg32k3a', 'Seed', 12), [2, 20]);
            res = mimo.doa.esprit(A * S, 2);
            tc.verifyEqual(res.angles, th, 'AbsTol', 1e-8);
            tc.verifyEqual(res.info.L, 8);
            tc.verifySize(res.info.eigenvalues, [1, 2]);
            tc.verifyEqual(sort(angle(res.info.eigenvalues)), pi * sin(th), 'AbsTol', 1e-8);
            res = mimo.doa.esprit(A * S, 2, 'L', 6, 'tls', false);
            tc.verifyEqual(res.angles, th, 'AbsTol', 1e-8);
            % A single snapshot of coherent sources: smoothing restores the rank.
            res = mimo.doa.esprit(A * [1; exp(0.4j)], 2, 'L', 5);
            tc.verifyEqual(res.angles, th, 'AbsTol', 1e-8);
        end

        function every_method_finds_two_sources_30_degrees_apart(tc)
            % Worst error over many noise draws: about 0.13 degrees (FFT, biased by the
            % other source's sidelobe), below 0.04 degrees for the others.
            [X, th] = TestDoa.two_sources('orthogonal', 13);
            for name = mimo.doa.method_names()
                res = mimo.doa.estimate(name{1}, X, 2);
                tc.verifySize(res.angles, [1, 2], name{1});
                tc.verifyEqual(res.angles, th, 'AbsTol', 0.2 * tc.Deg, name{1});
            end
        end

        function smoothing_resolves_coherent_sources(tc)
            [X, th] = TestDoa.two_sources('coherent', 14);
            res = mimo.doa.music(X, 2, 'L', 6);
            tc.verifyEqual(res.angles, th, 'AbsTol', 0.2 * tc.Deg);
            tc.verifyEqual(res.info.L, 6);
            res = mimo.doa.esprit(X, 2, 'L', 6);
            tc.verifyEqual(res.angles, th, 'AbsTol', 0.2 * tc.Deg);
        end

        function iaa_and_sbl_work_from_one_snapshot(tc)
            [X, th] = TestDoa.two_sources('orthogonal', 15);
            x = X(:, 1);
            for name = {'iaa', 'sbl'}
                res = mimo.doa.estimate(name{1}, x, 2);
                tc.verifyEqual(res.angles, th, 'AbsTol', 1 * tc.Deg, name{1});
            end
        end

        function results_have_the_documented_fields(tc)
            [X, ~] = TestDoa.two_sources('orthogonal', 16);
            pos = mimo.array.ula(8);
            for name = mimo.doa.method_names()
                % Every method accepts positions, so one call serves them all.
                res = mimo.doa.estimate(name{1}, X, 2, 'positions', pos);
                tc.verifyEqual(sort(fieldnames(res)), sort({'angles'; 'grid'; 'spectrum'; ...
                    'info'}), name{1});
                tc.verifyTrue(issorted(res.angles), name{1});
                tc.verifySize(res.grid, size(res.spectrum), name{1});
            end
            res = mimo.doa.iaa(X, 2, 'nIter', 3, 'tol', 0);
            tc.verifyEqual(res.info.iterations, 3);
            res = mimo.doa.sbl(X, 2, 'noiseVar', 1);
            tc.verifyEqual(res.info.noiseVar, 1);
            tc.verifySize(res.grid, [1, 361]);
            res = mimo.doa.bartlett(X, 2, 'refine', false);
            tc.verifySize(res.grid, [1, 721]);
            tc.verifyEqual(res.info, struct());
        end

        function names_labels_and_errors(tc)
            tc.verifyEqual(mimo.doa.method_names(), {'fft', 'music', 'esprit', 'iaa', 'sbl'});
            tc.verifyEqual(mimo.doa.method_label('fft'), 'Angle FFT (Bartlett)');
            tc.verifyEqual(mimo.doa.method_label('music'), 'MUSIC, FB smoothing');
            tc.verifyEqual(mimo.doa.method_label('esprit'), 'ESPRIT, FB smoothing');
            tc.verifyEqual(mimo.doa.method_label('iaa'), 'IAA');
            tc.verifyEqual(mimo.doa.method_label('sbl'), 'SBL');
            tc.verifyEqual(mimo.doa.method_label('ml'), 'Maximum likelihood');
            X = ones(8, 2);
            tc.verifyError(@() mimo.doa.estimate('capon', X, 1), 'mimo:doa:unknownMethod');
            tc.verifyError(@() mimo.doa.music(X, 8), 'mimo:doa:tooManySources');
            tc.verifyError(@() mimo.doa.esprit(X, 3, 'L', 3), 'mimo:doa:tooManySources');
            tc.verifyError(@() mimo.doa.smoothed_covariance(X, 'L', 9), ...
                'mimo:doa:badSubarray');
        end

        function readme_example_finds_both_targets(tc)
            % The usage example of the README, line for line: two targets 8 degrees
            % apart (closer than the angle FFT resolves) in one snapshot at 30 dB.
            rs = RandStream('mrg32k3a', 'Seed', 1);
            pos = mimo.array.ula(8);
            s = [1; 1] * 10^(30 / 20);
            x = mimo.array.steering(pos, deg2rad([-4, 4])) * s + mimo.signal.complex_noise(rs, 8);
            espRes = mimo.doa.estimate('esprit', x, 2, 'L', 6);
            sblRes = mimo.doa.estimate('sbl', x, 2);
            tc.verifyEqual(espRes.angles, [-4, 4] * tc.Deg, 'AbsTol', 1.5 * tc.Deg);
            tc.verifyEqual(sblRes.angles, [-4, 4] * tc.Deg, 'AbsTol', 1.5 * tc.Deg);
        end

        function ml_finds_a_noiseless_pair_at_every_phase(tc)
            % Without noise the true pair holds all the power, whatever the phase between
            % the echoes; in opposite phase SBL misses it (next test).
            pos = mimo.array.ula(8);
            th = deg2rad([-4, 4]);
            atCentre = mimo.array.steering(mean(pos, 1), th);
            for ph = deg2rad([0, 45, 90, 135, 180])
                x = mimo.array.steering(pos, th) * ([1; exp(1j * ph)] ./ atCentre(:));
                r = mimo.doa.estimate('ml', x, 2);
                tc.verifyEqual(r.angles, th, 'AbsTol', 1e-4 * tc.Deg);
                tc.verifyEqual(r.info.power, real(x' * x), 'RelTol', 1e-9);
            end
        end

        function ml_with_one_source_is_the_angle_fft(tc)
            rs = RandStream('mrg32k3a', 'Seed', 5);
            pos = mimo.array.ula(8);
            X = mimo.array.steering(pos, deg2rad(17.3)) * [3, 2j, -4] + ...
                mimo.signal.complex_noise(rs, [8, 3]);
            fft = mimo.doa.estimate('fft', X, 1);
            r = mimo.doa.estimate('ml', X, 1);
            tc.verifyEqual(r.angles, fft.angles, 'AbsTol', 1e-4 * tc.Deg);
        end

        function ml_holds_at_least_the_power_of_every_other_pair(tc)
            % The definition of the estimate: no other pair of angles, the estimates of the
            % five methods and the truth included, may hold more of the data's power.
            pos = mimo.array.ula(8);
            for seed = 1:5
                [X, th] = tc.two_sources('coherent', seed);
                X = X(:, 1:4);
                r = mimo.doa.estimate('ml', X, 2);
                others = {th};
                for name = mimo.doa.method_names()
                    other = mimo.doa.estimate(name{1}, X, 2);
                    others{end + 1} = other.angles; %#ok<AGROW>
                end
                for i = 1:numel(others)
                    A = mimo.array.steering(pos, others{i});
                    p = real(sum(conj(X) .* (A * (pinv(A) * X)), 'all'));
                    tc.verifyGreaterThanOrEqual(r.info.power, p * (1 - 1e-9));
                end
            end
        end

        function ml_takes_one_or_two_sources(tc)
            tc.verifyError(@() mimo.doa.ml(ones(8, 1), 3), 'MATLAB:validators:mustBeMember');
        end

        function sbl_stops_outside_an_opposite_phase_pair(tc)
            % A known limitation (README, failure cases): one noise-free snapshot of two
            % sources 8 degrees apart whose echoes are in opposite phase at the centre of
            % the array. SBL stops at a pair outside the true one and more iterations do
            % not move it; ESPRIT finds the true pair.
            pos = mimo.array.ula(8);
            th = deg2rad([-4, 4]);
            atCentre = mimo.array.steering(mean(pos, 1), th);
            x = mimo.array.steering(pos, th) * ([1; -1] ./ atCentre(:)) * 10^(30 / 20);
            few = mimo.doa.estimate('sbl', x, 2);
            many = mimo.doa.estimate('sbl', x, 2, 'nIter', 2000, 'tol', 1e-9);
            esp = mimo.doa.estimate('esprit', x, 2, 'L', 6);
            tc.verifyGreaterThan(abs(few.angles), 5 * tc.Deg);
            tc.verifyEqual(many.angles, few.angles, 'AbsTol', 0.1 * tc.Deg);
            tc.verifyEqual(esp.angles, th, 'AbsTol', 0.1 * tc.Deg);
        end

    end
end
