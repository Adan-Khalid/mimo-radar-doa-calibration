classdef TestReal < matlab.unittest.TestCase
    %TESTREAL  Calibration chains for the recordings on synthetic snapshots (section 1.16).

    properties
        Layout
    end

    properties (Constant)
        Repetition = 120e-6
        Wavelength = 3.8765e-3
    end

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
            tc.Layout = mimo.array.load_layout('uw_2x4');
        end

    end

    methods (Test)

        function resultant_of_equal_and_spread_angles(tc)
            [len, direction] = mimo.real.resultant([0.3, 0.3, 0.3]);
            tc.verifyEqual(len, 1, 'AbsTol', 1e-15);
            tc.verifyEqual(direction, 0.3, 'AbsTol', 1e-15);
            [len, ~] = mimo.real.resultant([0, 2, 4] * pi / 3);
            tc.verifyEqual(len, 0, 'AbsTol', 1e-15);
            [~, direction] = mimo.real.resultant([pi - 0.1, -pi + 0.1]);
            tc.verifyEqual(abs(direction), pi, 'AbsTol', 1e-12);
        end

        function circular_line_fit_recovers_slope_and_intercept(tc)
            rs = RandStream('mrg32k3a', 'Seed', 1);
            % Speeds over +-20 m/s wind the motion phase about 1.4 turns, so with no slope
            % the phases spread and the resultant is about |sin(4.27) / 4.27| = 0.21.
            v = 40 * rand(rs, 1, 400) - 20;
            slope = 427 / 2000;
            psi = angle(exp(1j * (0.7 + slope * v + 0.05 * randn(rs, 1, 400))));
            fit = mimo.real.circular_line_fit(psi, v);
            tc.verifyEqual(fit.slope, slope, 'AbsTol', 0.002);
            tc.verifyEqual(fit.intercept, 0.7, 'AbsTol', 0.02);
            tc.verifyGreaterThan(fit.resultant, 0.99);
            tc.verifyLessThan(fit.resultantAtZeroSlope, 0.4);
            fit = mimo.real.circular_line_fit(psi, v, 'slopes', [0, slope]);
            tc.verifyEqual(fit.slope, slope);
        end

        function block_phase_finds_the_transmitter_distance(tc)
            rs = RandStream('mrg32k3a', 'Seed', 2);
            theta = 1.6 * rand(rs, 1, 50) - 0.8;
            X = mimo.array.steering(tc.Layout.virtual, theta);
            tc.verifyEqual(mimo.real.block_phase(X, theta, 4), zeros(1, 50), 'AbsTol', 1e-12);
            X(5:8, :) = X(5:8, :) * exp(0.5j);
            tc.verifyEqual(mimo.real.block_phase(X, theta, 4), 0.5 * ones(1, 50), 'AbsTol', 1e-12);
            scores = mimo.real.shift_scores(X, theta, [3, 3.5, 4, 4.5, 5]);
            tc.verifySize(scores, [1, 5]);
            [best, i] = max(scores);
            tc.verifyEqual(i, 3);
            tc.verifyEqual(best, 1, 'AbsTol', 1e-12);
        end

        function motion_phase_slope_and_its_correction(tc)
            rs = RandStream('mrg32k3a', 'Seed', 3);
            n = 300;
            theta = 1.4 * rand(rs, 1, n) - 0.7;
            speed = 14 * rand(rs, 1, n) - 7;
            f = speed * 2 * tc.Repetition / tc.Wavelength;
            P = mimo.real.tdm_phasor(f);
            tc.verifySize(P, [8, n]);
            tc.verifyEqual(P(1:4, :), ones(4, n));
            tc.verifyEqual(P(5:8, :), repmat(exp(1j * pi * f), 4, 1), 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.real.tdm_phasor(f, 'sign', -1), conj(P), 'AbsTol', 1e-15);
            X = mimo.array.steering(tc.Layout.virtual, theta) .* P;
            psi = mimo.real.block_phase(X, theta, 4);
            fit = mimo.real.circular_line_fit(psi, speed);
            expected = pi * 2 * tc.Repetition / tc.Wavelength;   % rad per m/s
            tc.verifyEqual(fit.slope, expected, 'AbsTol', 0.001);
            tc.verifyGreaterThan(fit.resultant, 0.999);
            chain = mimo.real.make_chain('tdm', 'tdm', true);
            Y = mimo.real.apply_chain(chain, X, f);
            tc.verifyEqual(mimo.real.block_phase(Y, theta, 4), zeros(1, n), 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.real.jump_statistic(Y), zeros(1, n), 'AbsTol', 1e-12);
        end

        function known_gains_are_recovered(tc)
            rs = RandStream('mrg32k3a', 'Seed', 4);
            n = 200;
            theta = 1.4 * rand(rs, 1, n) - 0.7;
            A = mimo.array.steering(tc.Layout.virtual, theta);
            g = (0.8 + 0.4 * rand(rs, 8, 1)) .* exp(1j * (rand(rs, 8, 1) - 0.5));
            X = g .* A .* (1 + rand(rs, 1, n)) + 0.01 * (randn(rs, 8, n) + 1j * randn(rs, 8, n));
            gFit = mimo.real.fit_gains(X, theta, tc.Layout.virtual, false);
            tc.verifySize(gFit, [8, 1]);
            tc.verifyEqual(gFit, g / g(1), 'AbsTol', 0.02);
            % Transmit kron receive gains: the structured fit finds them too.
            gTx = [1; 1.1 * exp(0.6j)];
            gRx = [1; 0.9 * exp(-0.2j); 1.05 * exp(0.3j); exp(0.1j)];
            gK = kron(gTx, gRx);
            X = gK .* A + 0.01 * (randn(rs, 8, n) + 1j * randn(rs, 8, n));
            gFit = mimo.real.fit_gains(X, theta, tc.Layout.virtual, true);
            tc.verifyEqual(gFit, gK, 'AbsTol', 0.02);
            % The fitted chains undo them.
            chain = mimo.real.fit_chain('gains', X, theta, zeros(1, n), tc.Layout.virtual);
            Y = mimo.real.apply_chain(chain, X, 0);
            tc.verifyEqual(abs(sum(conj(A) .* Y, 1)) ./ vecnorm(Y, 2, 1), ...
                sqrt(8) * ones(1, n), 'RelTol', 1e-3);
            chain = mimo.real.fit_chain('gains_structured', X, theta, zeros(1, n), ...
                tc.Layout.virtual);
            tc.verifyEqual(chain.gainsRe + 1j * chain.gainsIm, gK, 'AbsTol', 0.02);
        end

        function tdm_and_gains_together(tc)
            rs = RandStream('mrg32k3a', 'Seed', 5);
            n = 300;
            theta = 1.4 * rand(rs, 1, n) - 0.7;
            f = 0.9 * rand(rs, 1, n) - 0.45;
            g = exp(1j * [0; 0.2; -0.1; 0.3; 0.8; 0.9; 0.7; 1.0]);
            X = g .* mimo.array.steering(tc.Layout.virtual, theta) .* mimo.real.tdm_phasor(f);
            chain = mimo.real.fit_chain('tdm+gains', X, theta, f, tc.Layout.virtual);
            tc.verifyTrue(chain.tdm);
            tc.verifyEqual(chain.gainsRe + 1j * chain.gainsIm, g, 'AbsTol', 1e-10);
            tc.verifyEqual(chain.angleScale, 1);
            tc.verifyError(@() mimo.real.fit_chain('magic', X, theta, f, tc.Layout.virtual), ...
                'mimo:real:unknownChain');
        end

        function angle_scale_is_recovered(tc)
            rs = RandStream('mrg32k3a', 'Seed', 6);
            theta = 1.4 * rand(rs, 1, 300) - 0.7;
            est = asin(1.06 * sin(theta));
            tc.verifyEqual(mimo.real.fit_angle_scale(est, theta), 1.06, 'AbsTol', 1e-9);
            tc.verifyEqual(mimo.real.scale_angles(est, 1.06), theta, 'AbsTol', 1e-12);
            tc.verifyEqual(mimo.real.scale_angles(theta, 1), theta);
            tc.verifyEqual(mimo.real.scale_angles(1.2, 0.9), pi / 2);
            chain = mimo.real.make_chain('scaled', 'angleScale', 1.06);
            tc.verifyEqual(mimo.real.map_angles(chain, est), theta, 'AbsTol', 1e-12);
            % The scale from the angle FFT of steering vectors that carry it (angles spread
            % evenly, so the gains take up no linear phase).
            theta = linspace(-0.7, 0.7, 301);
            X = exp(1j * pi * tc.Layout.virtual(:, 1) * (1.06 * sin(theta)));
            chain = mimo.real.fit_chain('gains_structured+scale', X, theta, zeros(1, 301), ...
                tc.Layout.virtual);
            tc.verifyEqual(chain.angleScale, 1.06, 'AbsTol', 0.002);
            tc.verifyEqual(chain.gainsRe + 1j * chain.gainsIm, ones(8, 1), 'AbsTol', 0.01);
        end

        function fft_angles_on_the_grid(tc)
            theta = [-40, -12.35, 0, 7.4, 33.3] * (pi / 180);
            est = mimo.real.fft_angles(mimo.array.steering(tc.Layout.virtual, theta), ...
                tc.Layout.virtual);
            tc.verifySize(est, [1, 5]);
            tc.verifyEqual(est, theta, 'AbsTol', 0.026 * (pi / 180));
            est = mimo.real.fft_angles(mimo.array.steering(tc.Layout.virtual, theta), ...
                tc.Layout.virtual, 'stepDeg', 1, 'limitDeg', 60);
            tc.verifyEqual(est, round(theta * (180 / pi)) * (pi / 180), 'AbsTol', 1e-12);
        end

        function jump_and_split_phases(tc)
            rx = [0, 0.2, -0.3, 0.5];
            g = kron([1; exp(0.7j)], exp(1j * rx.'));
            out = mimo.real.split_phases(g);
            tc.verifyEqual(out.d, 0.7 * ones(1, 4), 'AbsTol', 1e-12);
            tc.verifyEqual(out.txOffset, 0.7, 'AbsTol', 1e-12);
            tc.verifyEqual(out.rxPhase, rx, 'AbsTol', 1e-12);
            theta = [-0.3, 0.1, 0.6];
            X = g .* mimo.array.steering(tc.Layout.virtual, theta);
            % The jump holds the TX2 offset and the phase of RX1 minus RX4, measured against
            % the mean step inside the halves.
            expected = 0.7 + rx(1) - rx(4) - angle(sum(exp(1j * diff(rx))));
            tc.verifyEqual(mimo.real.jump_statistic(X), expected * ones(1, 3), 'AbsTol', 1e-12);
            tc.verifyError(@() mimo.real.split_phases(g, 'nTx', 3), 'mimo:real:twoTransmitters');
        end

        function candidates_in_order_of_complexity(tc)
            C = mimo.real.chain_candidates();
            tc.verifyEqual(C.name, {'none'; 'tdm'; 'gains_structured'; 'gains'; ...
                'gains_structured+scale'; 'tdm+gains'});
            tc.verifyEqual(C.complexity, (0:5).');
            tc.verifyEqual(C.tdm, [false; true; false; false; false; true]);
            chain = mimo.real.make_chain('none');
            X = [1; 2; 3; 4; 5; 6; 7; 8] * (1 + 1j);
            tc.verifyEqual(mimo.real.apply_chain(chain, X, 0.3), X);
        end

        function canonical_json_and_hash(tc)
            s = struct('b', 1, 'a', [1, 2; 3, 4], 'c', 'x"y', 'd', NaN, 'e', true, 'f', 0.1, ...
                'g', [3; 4; 5], 'h', {{'p', 2}}, 'i', -2.5e-7, 'j', struct());
            txt = mimo.real.canonical_json(s);
            tc.verifyEqual(txt, ['{"a":[[1,2],[3,4]],"b":1,"c":"x\"y","d":null,"e":true,', ...
                '"f":0.1,"g":[3,4,5],"h":["p",2],"i":-2.5e-07,"j":{}}']);
            t = struct('j', struct(), 'i', -2.5e-7, 'h', {{'p', 2}}, 'g', [3, 4, 5], 'f', 0.1, ...
                'e', true, 'd', NaN, 'c', 'x"y', 'b', 1, 'a', [1, 2; 3, 4]);
            h = mimo.real.settings_hash(s);
            tc.verifyEqual(mimo.real.settings_hash(t), h);
            tc.verifyMatches(h, '^[0-9a-f]{64}$');
            t.f = 0.1 + 1e-12;
            tc.verifyNotEqual(mimo.real.settings_hash(t), h);
            % Written to JSON and read back, the text stays the same.
            u = rmfield(s, 'd');
            tc.verifyEqual(mimo.real.canonical_json(jsondecode(mimo.real.canonical_json(u))), ...
                mimo.real.canonical_json(u));
            tc.verifyEqual(mimo.real.canonical_json(1 / 3), '0.3333333333333333');
            tc.verifyEqual(mimo.real.canonical_json(0.1 + 0.2), '0.30000000000000004');
            tc.verifyError(@() mimo.real.canonical_json(1j), 'mimo:real:jsonComplex');
        end

    end

end
