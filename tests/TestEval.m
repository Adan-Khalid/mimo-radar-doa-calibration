classdef TestEval < matlab.unittest.TestCase
    %TESTEVAL  Errors, resolution and intervals against hand values (section 1.10).

    methods (TestClassSetup)

        function add_source_path(tc)
            root = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root, 'src')));
        end

    end

    methods (Test)

        function wilson_matches_hand_values(tc)
            % k = 8, n = 10, z = 1.96: p = 0.8, z^2 = 3.8416, 1 + z^2 / n = 1.38416,
            % centre = (0.8 + 0.19208) / 1.38416,
            % half = 1.96 sqrt(0.8 * 0.2 / 10 + 3.8416 / 400) / 1.38416.
            [lo, hi] = mimo.eval.wilson(8, 10);
            centre = 0.99208 / 1.38416;
            half = 1.96 * sqrt(0.025604) / 1.38416;
            tc.verifyEqual([lo, hi], [centre - half, centre + half], 'AbsTol', 1e-12);
            tc.verifyEqual([lo, hi], [0.4901568467, 0.9433190520], 'AbsTol', 1e-10);
            % k = 0: the interval starts at 0 and ends at z^2 / (n + z^2).
            [lo, hi] = mimo.eval.wilson(0, 10);
            tc.verifyEqual(lo, 0, 'AbsTol', 1e-15);
            tc.verifyEqual(hi, 3.8416 / 13.8416, 'AbsTol', 1e-12);
            [lo, hi] = mimo.eval.wilson(10, 10);
            tc.verifyEqual([lo, hi], [10 / 13.8416, 1], 'AbsTol', 1e-12);
            [lo, hi] = mimo.eval.wilson([0, 8], 10);
            tc.verifyEqual(lo, [0, centre - half], 'AbsTol', 1e-12);
            tc.verifyEqual(hi, [3.8416 / 13.8416, centre + half], 'AbsTol', 1e-12);
            [lo, hi] = mimo.eval.wilson(0, 0);
            tc.verifyTrue(isnan(lo) && isnan(hi));
        end

        function quantile_matches_hand_values(tc)
            % Sorted 1, 2, 3, 4: the quantile p sits at position 3 p counted from 0.
            x = [4, 1, 3, 2];
            tc.verifyEqual(mimo.eval.quantile(x, 0.5), 2.5);
            tc.verifyEqual(mimo.eval.quantile(x, [0, 0.25, 0.9, 1]), [1, 1.75, 3.7, 4], ...
                'AbsTol', 1e-15);
            tc.verifyEqual(mimo.eval.quantile(x, [0.1; 0.2]), [1.3; 1.6], 'AbsTol', 1e-15);
            tc.verifyEqual(mimo.eval.quantile([5, 5, 5], 0.37), 5);
            tc.verifyEqual(mimo.eval.quantile(7, 0.3), 7);
            tc.verifyTrue(isnan(mimo.eval.quantile([1, NaN, 2], 0.5)));
            tc.verifyTrue(isnan(mimo.eval.quantile([], 0.5)));
            tc.verifyError(@() mimo.eval.quantile(x, 1.5), ?MException);
        end

        function matched_errors_pair_sorted_estimates(tc)
            tc.verifyEqual(mimo.eval.matched_errors([0.3, 0.1], [0.2, 0]), [0.1, 0.1], ...
                'AbsTol', 1e-15);
            % Fewer estimates: each true angle takes the nearest one (a merged pair counts
            % on both sources); on a tie the first (smaller) estimate.
            tc.verifyEqual(mimo.eval.matched_errors(0.12, [0, 0.2]), [0.12, -0.08], ...
                'AbsTol', 1e-15);
            tc.verifyEqual(mimo.eval.matched_errors([0.5, 0], [1, 0.25, 2]), ...
                [-0.25, -0.5, -1.5]);
            % More estimates than sources: the nearest one again.
            tc.verifyEqual(mimo.eval.matched_errors([0, 0.5, 1], [0.375, 0.875]), ...
                [0.125, 0.125]);
            e = mimo.eval.matched_errors([], [0, 0.2]);
            tc.verifySize(e, [1, 2]);
            tc.verifyTrue(all(isnan(e)));
        end

        function resolved_follows_the_half_separation_rule(tc)
            truth = [0, 10];
            tc.verifyTrue(mimo.eval.resolved([4.9, 10.1], truth));
            tc.verifyTrue(mimo.eval.resolved([10.1, 4.9], [10, 0]));
            tc.verifyFalse(mimo.eval.resolved([5, 10], truth));
            tc.verifyFalse(mimo.eval.resolved([0, 15], truth));
            tc.verifyFalse(mimo.eval.resolved(5, truth));
            tc.verifyFalse(mimo.eval.resolved([0, 5, 10], truth));
            tc.verifyFalse(mimo.eval.resolved([0, 10], [0, 10, 20]));
        end

        function rmse_ignores_missing_values(tc)
            tc.verifyEqual(mimo.eval.rmse([3, 4, NaN, Inf]), sqrt(12.5), 'AbsTol', 1e-15);
            tc.verifyEqual(mimo.eval.rmse([3, 4; 0, NaN]), sqrt(25 / 3), 'AbsTol', 1e-15);
            tc.verifyTrue(isnan(mimo.eval.rmse([NaN, NaN])));
        end

        function bootstrap_rmse_matches_a_direct_computation(tc)
            e = randn(RandStream('mrg32k3a', 'Seed', 21), 40, 2);
            e(3, 2) = NaN;
            [lo, hi] = mimo.eval.bootstrap_rmse(RandStream('mrg32k3a', 'Seed', 22), e, ...
                'nBoot', 300);
            % The same draws by hand: one resample of the 39 finite trials per row.
            ok = e(all(isfinite(e), 2), :);
            idx = randi(RandStream('mrg32k3a', 'Seed', 22), 39, 300, 39);
            vals = zeros(300, 1);
            for b = 1:300
                vals(b) = sqrt(mean(ok(idx(b, :), :).^2, 'all'));
            end
            tc.verifyEqual([lo, hi], mimo.eval.quantile(vals, [0.025, 0.975]), ...
                'AbsTol', 1e-12);
            r = mimo.eval.rmse(ok);
            tc.verifyLessThan(lo, r);
            tc.verifyGreaterThan(hi, r);
        end

        function bootstrap_rmse_edge_cases(tc)
            rs = RandStream('mrg32k3a', 'Seed', 23);
            % Every error of magnitude 2: every resample has RMSE 2.
            [lo, hi] = mimo.eval.bootstrap_rmse(rs, [2, -2, 2, 2, -2]);
            tc.verifyEqual([lo, hi], [2, 2], 'AbsTol', 1e-15);
            [lo, hi] = mimo.eval.bootstrap_rmse(rs, [1, -1; NaN, 0; 1, 1]);
            tc.verifyEqual([lo, hi], [1, 1], 'AbsTol', 1e-15);
            [lo, hi] = mimo.eval.bootstrap_rmse(rs, [NaN; NaN]);
            tc.verifyTrue(isnan(lo) && isnan(hi));
        end

        function cluster_bootstrap_resamples_whole_groups(tc)
            values = [1; 2; 3; 10; 20; 5];
            groups = {'b'; 'a'; 'b'; 'c'; 'c'; 'a'};
            [lo, hi] = mimo.eval.cluster_bootstrap(RandStream('mrg32k3a', 'Seed', 31), ...
                values, groups, @mean, 'nBoot', 200);
            % The same draws by hand: groups sorted a, b, c with items {2, 6}, {1, 3}, {4, 5}.
            members = {[2; 6], [1; 3], [4; 5]};
            rs = RandStream('mrg32k3a', 'Seed', 31);
            out = zeros(200, 1);
            for b = 1:200
                pick = randi(rs, 3, 1, 3);
                out(b) = mean(values(vertcat(members{pick})));
            end
            tc.verifyEqual([lo, hi], mimo.eval.quantile(out, [0.025, 0.975]), ...
                'AbsTol', 1e-12);
            % String labels give the same groups and the same draws.
            [lo2, hi2] = mimo.eval.cluster_bootstrap(RandStream('mrg32k3a', 'Seed', 31), ...
                values, string(groups), @mean, 'nBoot', 200);
            tc.verifyEqual([lo2, hi2], [lo, hi]);
            % One group: every resample is the whole set.
            [lo, hi] = mimo.eval.cluster_bootstrap(RandStream('mrg32k3a', 'Seed', 32), ...
                values, ones(6, 1), @median);
            tc.verifyEqual([lo, hi], [median(values), median(values)]);
        end

        function cap_threads_sets_and_returns(tc)
            previous = mimo.eval.cap_threads(1);
            tc.addTeardown(@maxNumCompThreads, previous);
            tc.verifyEqual(maxNumCompThreads(), 1);
            tc.verifyEqual(mimo.eval.cap_threads(previous), 1);
        end

    end
end
