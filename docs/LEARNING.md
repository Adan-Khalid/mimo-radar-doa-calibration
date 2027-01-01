# Learning notes

For every core part of the repo: the maths, the design choice, the alternatives I rejected and why, and three or more questions with short answers. The equations in full are in [01_theory.md](01_theory.md). Results are not repeated here: they are in `reports/` and summarised in [EXPERIMENTS.md](EXPERIMENTS.md); the reasons behind each choice are in [DECISIONS.md](DECISIONS.md).

Notation: `M` antennas, `N` snapshots, `K` sources, positions in units of `d = lambda / 2`, azimuth `theta` measured from broadside, `u = sin(theta)`. Design values quoted below come from `reports/design/design_table.csv`.

## 1. FMCW front end: from raw samples to one snapshot per object

**Maths.**
- A chirp of slope `S` and a target at range `R` give a beat tone `f_b = 2 S R / c`. The range FFT over the samples of one chirp puts each target in a range bin; a Hann window lowers the sidelobes of strong targets.
- Over the loops of a frame, a target at radial speed `v` advances its phase by `f_D = 2 v T_l / lambda` cycles per loop (`T_l` the loop time). The Doppler FFT measures `f_D` only modulo 1, so speeds are unambiguous within `v_max = lambda / (4 T_l)`, about 8.1 m/s for the recordings.
- The target's Doppler shift adds to its beat frequency, moving it in range by `v f_c / S` (about 3.7 mm per m/s); the measured range is corrected by that.
- Detection: the power map sums `|x|^2` over the 8 virtual channels. In noise each term is exponential, so the sum is Gamma with shape 8. OS-CFAR compares each cell with `alpha` times the `k`-th smallest of `N_t` training cells. The `k`-th of `N_t` uniform values is `Beta(k, N_t - k + 1)`, so `P_fa(alpha)` is the integral of that Beta density times the Gamma tail at `alpha F^-1(u)`. Here `N_t = 248` (a 21 x 13 window without its 5 x 5 middle), `k = 186`, `P_fa = 1e-4`.
- Only cells that are the largest of their 3 x 3 neighbourhood are kept (peak grouping), so one target gives one detection. Range, speed and angle of each point are refined by a parabola through the neighbouring cells in dB.
- Matching: a labelled object is detected when a point lies within the gate of its class; the point used is the strongest in the gate, among the moving points when the object moves radially. The 8 complex values at that point's range-Doppler cell are the object's snapshot.
- Label speeds: straight lines fitted by least squares to the labelled range against time over a window of frames; the slope is the radial speed.

**Design choice.** The front end (`src/+mimo/+frontend`) uses the final settings of my [FMCW processing chain](https://github.com/Adan-Khalid/fmcw-radar-pipeline) (Hann windows, OS-CFAR at `1e-4`, no static-clutter removal, no motion-phase correction; `configs/frontend.json`), so the snapshots here follow the same rules as that chain's points. It downloads one recording at a time out of the dataset archive (only the bytes of its radar frames and labels), keeps one cache file per recording, and deletes the frames afterwards, so an interrupted run continues and the disk never holds the whole dataset.

**Rejected.** Cell-averaging CFAR (a second target in the training cells raises its threshold and hides road users next to each other); a fixed threshold (the noise floor changes with range and scene); matching each label to its nearest point (a weak sidelobe point can be nearest; the strongest point in the gate is far more often the object itself); label speeds from the difference of two frames (label jitter dominates it).

**Questions and short answers.**
1. *Why is the CFAR threshold derived from a Gamma distribution?* The sum of `|x|^2` over `K` independent channels of complex Gaussian noise is Gamma with shape `K`; the threshold factor follows from that and the distribution of the chosen order statistic of the training cells.
2. *Why OS-CFAR rather than cell averaging in road scenes?* An order statistic ignores the largest training cells, so a car next to a cyclist does not lift the cyclist's threshold.
3. *Why is a speed above `v_max` reported wrongly?* The Doppler FFT measures the phase step per loop, which is known only modulo one cycle, so a speed of `v_max + 1` m/s reads as about `-v_max + 1` m/s.

## 2. Virtual arrays of a TDM-MIMO radar

**Maths.** A transmitter at `p_t` and a receiver at `p_r` see a far target with the round-trip phase `pi (p_t + p_r) u`. The pair behaves like one antenna at the sum position `p_t + p_r`, so `N_tx` transmitters and `N_rx` receivers give `N_tx N_rx` virtual antennas. The virtual steering vector is the Kronecker product `a_v(theta) = a_tx(theta) kron a_rx(theta)`, ordered transmitter-major (virtual antenna `k = (t - 1) N_rx + r` with 1-based indices).

- Recordings: transmitters at 0 and 4, receivers at 0, 1, 2, 3. The sums fill 0 to 7: one filled line of 8.
- Radar board: transmitters at (0, 0), (2, 1), (4, 0). The outer two fill the line 0 to 7; the middle one, raised by half a wavelength, adds four antennas at x = 2 to 5 one row up. Their phase against the line antennas at the same x carries `pi sin(phi)`, the elevation.

**Design choice.** Positions are stored in units of half a wavelength with columns (x, z), so steering vectors are `exp(j pi (x u cos(phi) + z sin(phi)))` with no wavelength anywhere (`src/+mimo/+array`, layouts in `configs/arrays.json`). The front end builds the virtual array in the same transmitter-major order, so a snapshot from the recordings needs no reordering (`TestFrontend/virtual_array_is_transmitter_major`).

**Rejected.** Positions in metres (every formula would carry `2 pi / lambda`, and unit mistakes are easy); receiver-major order (a permutation at every boundary with the front end).

**Questions and short answers.**
1. *Why does 2 TX x 4 RX give a filled line of 8 and not just 8 antennas somewhere?* Because the transmitters are exactly `N_rx d` apart, the second copy of the receive array starts where the first ends. Any other spacing leaves gaps or overlaps.
2. *What does an overlap give you?* Two virtual antennas at one position see the same geometric phase (at zero elevation), so any difference between them is a hardware or motion phase. Overlaps are used to estimate elevation (raised row) or an offset between transmitters.
3. *Why does the virtual aperture set the resolution?* A line of `M` half-wavelength-spaced elements has a beamwidth of about `2 / M` in `u`, and the virtual array is the line the angle FFT sees: about 14.5 deg at broadside for 8 antennas.

## 3. The motion phase of time-division MIMO

**Maths.** In TDM each loop fires the transmitters one after another, `T_c` apart. A target at radial speed `v` moves `v t T_c` before transmitter `t` fires (counting from 0), adding the phase `4 pi v t T_c / lambda` to that transmitter's block of the virtual array. The Doppler FFT measures `f = 2 v T_l / lambda` cycles per loop (`T_l = N_tx T_c`), but only modulo 1. The correction multiplies block `t` by `exp(-j 2 pi f t / N_tx)`. With a wrapped `f`, the factor left over is `exp(j 2 pi m t / N_tx)` for `m` wraps: a pi step on the second block for two transmitters (odd `m`), steps of `2 pi / 3` for three. The hypothesis test tries `f + m` for `m = 0 .. N_tx - 1` and keeps the one with the highest beam peak.

For the recordings: `T_c = 60 us` and `lambda` about 3.9 mm, so the second transmitter's phase grows by about 0.19 rad per m/s, and without correction the angle moves by about 0.68 deg per m/s at broadside.

**Design choice.** In simulation the correction uses the measured Doppler, with and without the hypothesis test (`src/+mimo/+tdm`, `studies/sim_tdm.m`). On the recordings it is not assumed: the residual phase between the two blocks is fitted against the labelled radial speed on the tuning days (`studies/real_calibration.m`), and the frozen chain applies no motion-phase correction (`configs/frozen_choices.json`).

**Rejected.** Doppler-division or phase-coded MIMO (the recordings are TDM); resolving the wrap from overlapping virtual antennas (needs the 3-TX layout, which the recordings do not have; simulated in section 15).

**Questions and short answers.**
1. *Why does motion look like an angle error?* A phase that is the same on all of block 2 and zero on block 1 is a step across the array; the angle FFT reads part of it as a phase slope, so the beam moves.
2. *What is `v_max` here and what happens above it?* About 8.1 m/s. Above it the Doppler wraps, the correction uses the wrong speed and leaves a pi step on half the array, which splits the beam.
3. *How can a third transmitter fix wrap errors?* Through overlapping virtual antennas: the phase between two antennas at the same position is pure motion phase (plus any hardware offset), which tells the wrap count directly. On the radar board the overlapping antennas are a row apart, so this holds at zero elevation; otherwise the elevation phase mixes in (section 15).

## 4. Signal model, snapshots and the Cramer-Rao bound

**Maths.** `X = A(theta) S + W` with `A` the `M x K` steering matrix, `S` the source waveforms and `W` white circular complex Gaussian noise of power `sigma^2 = 1`. SNR is per antenna and per snapshot. Bounds on the variance of any unbiased angle estimate:

- Deterministic (waveforms are unknown fixed parameters; right for one snapshot): `CRB = sigma^2 / (2N) [Re((D^H P_perp D) o P_hat^T)]^-1`, with `D` the derivatives of the steering vectors, `P_perp` the projector onto the complement of `A`'s columns and `P_hat = S S^H / N`.
- Stochastic (Gaussian waveforms; right for many snapshots): `sigma^2 / (2N) [Re((D^H P_perp D) o (P A^H R^-1 A P)^T)]^-1`.
- One source on a line, closed form (rad^2): `6 / (N SNR pi^2 cos^2(theta) M (M^2 - 1))`.
- With unknown phase offsets between transmitter blocks as extra parameters (section 15), the Fisher matrix gets extra rows and columns; the bound for the angles is the angle block of its inverse.

**Design choice.** The deterministic bound for single-snapshot studies and the stochastic bound for many snapshots (`src/+mimo/+bounds`). Where the true angles are drawn at random per trial, the bound is averaged over the trials. Tests check the general deterministic bound against the closed form, the stochastic bound for one source against its exact value, that the stochastic bound lies above the deterministic one for two sources, and the block-offset bound against the ratio worked out by hand (`tests/TestBounds.m`).

**Rejected.** The single-source closed form for two-source studies (it ignores how close sources share information and understates the bound).

**Questions and short answers.**
1. *Why does the bound rise when two sources move closer?* Their steering vectors become nearly parallel, so `P_perp D` shrinks: little of each derivative is left after the other source is explained.
2. *Why do estimators leave the bound at low SNR?* The threshold effect: below some SNR, outliers (a sidelobe or noise peak picked instead of the source) dominate the error, and the bound only describes small errors.
3. *Deterministic or stochastic bound for one snapshot?* Deterministic: with one snapshot the waveform is one fixed complex number, not a random process to average over.

## 5. Bartlett beamformer and the angle FFT (the baseline)

**Maths.** `P(theta) = a^H R a / |a|^4` with `R = X X^H / N`. On a half-wavelength line, `a^H x` is the DFT of the antenna values at the frequency `u / 2`, so the zero-padded FFT across antennas is the same spectrum on a `u` grid. Resolution is about the beamwidth `2 / M` in `u` (14.5 deg at broadside for 8 antennas); the first sidelobe is 13 dB down.

**Design choice.** A 0.25 deg grid, then each peak refined by maximising the spectrum itself with `fminbnd` within one grid step (`mimo.doa.find_peaks`). The same peak finder serves every grid method, so differences between methods come from their spectra. The baseline is uncalibrated, as in my FMCW processing chain. The normalisation by `|a|^4` matters once a calibrated manifold with angle-dependent gain is used (section 14).

**Rejected.** A Hann window across antennas (lower sidelobes but a wider beam; the FMCW chain uses no angle window either); parabolic interpolation of the grid values only (biased between grid points; kept in the front end, where it refines range, speed and angle of each point).

**Questions and short answers.**
1. *Why is the angle FFT the same as Bartlett?* For one snapshot, `|a^H x|^2` is the squared DFT magnitude of `x` at frequency `u / 2`.
2. *Why can a second source hide in a sidelobe?* A weak source 13 dB below a strong one in a sidelobe direction looks like the sidelobe; Bartlett cannot separate them, high-resolution methods can.
3. *What limits Bartlett's resolution?* Only the aperture: two sources closer than the beamwidth merge into one peak, whatever the SNR.

## 6. MUSIC with forward-backward averaging and spatial smoothing

**Maths.** Split the `M`-element line into `M - L + 1` overlapping subarrays of length `L`; average their covariances; add the backward version `J R* J` (forward-backward). This restores rank for coherent sources or one snapshot: the smoothed covariance can have rank up to `2 (M - L + 1)`. Its eigenvectors split into a signal subspace (`K` largest) and a noise subspace `E_n` (`L - K`). MUSIC: `P(theta) = 1 / |E_n^H a_L(theta)|^2`, peaks where the steering vector is orthogonal to the noise subspace.

**Design choice.** `L = 6` for 8 antennas, fixed in `configs/studies/estimators.json` and `configs/frozen_choices.json`; the settings study compares `L = 4` to 7 (`reports/sim/settings_choice.csv`). MUSIC works on the filled 8-element line only.

**Rejected.** Root-MUSIC (same subspace, polynomial rooting instead of a grid; a possible extension); no smoothing (fails for one snapshot: rank one cannot hold two sources).

**Questions and short answers.**
1. *Why does one snapshot need spatial smoothing?* The sample covariance `x x^H` has rank one; the subspace idea needs rank at least `K`. Smoothing builds rank from shifted subarrays.
2. *What is the trade-off in choosing `L`?* Larger `L` is a bigger aperture (better resolution); smaller `L` gives more subarrays (better rank and averaging). It needs `L > K` and `2 (M - L + 1) >= K`.
3. *Why can MUSIC's RMSE be large even when it often resolves?* When it fails it may return a spurious far peak of the pseudo-spectrum, and one such outlier dominates a root-mean-square. The median error tells the typical case.

## 7. ESPRIT

**Maths.** On a line, the first `L - 1` and last `L - 1` antennas of a subarray see the same steering vectors up to `exp(j pi u)`. With `E_s` the signal subspace, `J_1 E_s Psi = J_2 E_s`; the eigenvalues of `Psi` are `exp(j pi u_k)`, so `theta_k = arcsin(angle(lambda_k) / pi)`. Least squares solves for `Psi` with error only on the right side; total least squares allows error on both sides.

**Design choice.** ESPRIT on the same forward-backward smoothed covariance as MUSIC, with total least squares, `L = 6`. No grid, so no grid error and no search.

**Rejected.** Unitary ESPRIT (real arithmetic, the same accuracy as forward-backward ESPRIT, not needed at this size).

**Questions and short answers.**
1. *What is shift invariance?* Two identical subarrays displaced by one spacing see each source with a fixed phase factor; that factor is the angle.
2. *Why total least squares?* Both `J_1 E_s` and `J_2 E_s` are estimated from noisy data; treating only one side as noisy biases the solution.
3. *What does ESPRIT need that a measured manifold breaks?* Two exactly translated subarrays. A measured, angle-dependent manifold breaks the invariance, so ESPRIT can only use a data correction (one matrix), not the angle-dependent part.

## 8. IAA (iterative adaptive approach)

**Maths.** Model the covariance as `R = A_grid diag(p) A_grid^H` over a grid of angles. Start with the Bartlett powers; repeat `s_k = a_k^H R^-1 x / (a_k^H R^-1 a_k)`, `p_k = mean |s_k|^2`, rebuild `R` (Yardibi et al., 2010). It is a weighted least-squares fit that keeps refining the interference model, so it works with one snapshot.

**Design choice.** Grid 0.25 deg, at most 30 iterations, stop at a relative change of `1e-4`, a diagonal loading of `1e-12` times the mean diagonal for numerical safety, peaks refined on IAA's own spectrum.

**Rejected.** Capon (MVDR) with the sample covariance (singular with one snapshot).

**Questions and short answers.**
1. *Why does IAA work with one snapshot when Capon does not?* It builds the covariance from the estimated grid powers, not from the samples, so the matrix is full rank.
2. *What does one iteration cost?* Building and inverting an `M x M` matrix plus one pass over the grid: `O(G M^2 + M^3)` for `G` grid points.
3. *How does IAA relate to Capon?* Each step is a Capon-like filter, but with the covariance from the current model instead of the sample covariance.

## 9. Sparse Bayesian learning

**Maths.** Each grid angle has a source with prior `CN(0, gamma_k)`; the data covariance is `Sigma = A Gamma A^H + sigma^2 I`. Maximising the evidence drives most `gamma_k` to zero. The fixed-point update is `gamma_k <- gamma_k (a_k^H Sigma^-1 R Sigma^-1 a_k) / (a_k^H Sigma^-1 a_k)`. The noise power is either given or learned as the power of `R` outside the span of the `K` strongest grid peaks, `trace(P R) / (M - K)`. Off-grid refinement: for each peak, remove its own hill from `Sigma` (the other peaks stay in) and maximise `|a^H Sigma_-i^-1 x|^2 / (a^H Sigma_-i^-1 a)` over a continuous angle.

**Design choice.** Grid 0.5 deg (the update converges slowly on finer grids, where neighbouring columns are nearly identical; the off-grid refinement recovers the precision), stopping at a relative change of `1e-4` or 100 iterations. The noise power is learned in all comparisons, so no method gets information the others lack; the settings study compares known and learned noise (`reports/sim/settings_choice.csv`). Accuracy studies add one random common offset (uniform in +-2 deg) to the source angles in every trial, so no study puts the true angles on grid points, where a grid method looks better than it is.

**Rejected.** LASSO (needs a regularisation weight tuned per SNR); orthogonal matching pursuit (greedy, poor for close sources); SPARROW (a compact reformulation of l2,1 mixed-norm minimisation, with a gridless variant; the recorded alternative for a next step).

**Known limitation.** With one snapshot of two close sources whose echoes are in opposite phase at the array centre, SBL settles on a pair outside the true one. The update starts from the beam spectrum, which in that case has its two lobes outside the pair, and it converges to a fixed point near them; each peak is then refined only near its grid point, so the refinement cannot pull it back. Without noise, 20 times more iterations do not move it (test `sbl_stops_outside_an_opposite_phase_pair`). With noise, 8 deg apart at 20 dB, the pair still counts as resolved (0.96), but the RMSE is 3.00 deg, 1.67 times the bound, where ESPRIT reaches 1.98 (S14). Searching both angles together avoids the problem, because it does not start from a spectrum that must already show two peaks: maximum likelihood (section 18) reaches 1.93 deg on the same trials. SBL itself is left as it is, so the limitation stays visible.

**Questions and short answers.**
1. *Why does evidence maximisation give a sparse result?* The marginal likelihood penalises explaining data with many active columns (the log-determinant term), so unneeded `gamma_k` go to zero.
2. *Why learn the noise power?* A wrong noise power biases the number and size of active atoms; learning it keeps the method self-contained and the comparison fair.
3. *What is grid mismatch and how is it handled?* A source between grid points spreads over neighbours; refining each peak continuously after the grid solution removes that error.
4. *Why can SBL miss a close pair in opposite phase with one snapshot?* Its update starts from the beam spectrum and only moves the solution locally. In opposite phase the beam has its lobes outside the pair, so the update settles there and the per-peak refinement is too local to correct it. ESPRIT solves for the angles directly from the shift between subarrays, so it has no starting spectrum to be misled by.

## 10. Probability of resolution and intervals

**Maths.** Two sources are resolved when a method returns two angles and each lies within half the separation of its source. The rule is lenient: an answer that puts its two angles a little to each side of a single peak can pass it without telling two echoes apart, so a share needs that reference level, or the RMS error, next to it. The estimate over `n` trials is `k / n` with a Wilson score interval. RMSE intervals come from bootstrap resampling of the trials; on recordings whole recordings are resampled (cluster bootstrap).

**Design choice.** One resolution criterion for every method, spectral or not (`mimo.eval.resolved`).

**Rejected.** The peak-to-valley criterion (needs a spectrum; ESPRIT has none, and pseudo-spectra of different methods are not comparable); normal-approximation intervals for probabilities (they leave [0, 1] near 0 and 1).

**Questions and short answers.**
1. *Why not compare spectra?* MUSIC's pseudo-spectrum, IAA's powers and Bartlett's power are different quantities; a dip in one means nothing in another.
2. *Why the Wilson interval?* It stays inside [0, 1] and behaves well near 0 and 1, where the normal approximation fails.
3. *How does resolution relate to the RMSE threshold?* Below the separation or SNR where resolution drops, the RMSE leaves the bound: both show the same threshold.

## 11. Array imperfections

**Maths.** Errors sit on the physical antennas: gain-phase `G` (diagonal) and mutual coupling `C` (banded symmetric Toeplitz, ones on the diagonal, because coupling depends only on the distance and fades within a few spacings). For the virtual array the distortion is a Kronecker product: `a_v_real(theta) = (G_tx C_tx a_tx) kron (G_rx C_rx a_rx) = Phi a_v(theta)`, `Phi = (G_tx C_tx) kron (G_rx C_rx)`. Position errors shift elements and cannot be written as one matrix: their phase error grows with `u`.

**Design choice.** The structured model in `src/+mimo/+impair`, with the unstructured one (an independent gain per virtual antenna) kept for comparison, because much of the literature uses it.

**Rejected.** A full unstructured `8 x 8` coupling matrix as the truth model (64 complex numbers, no physical structure; kept only as a calibration model).

**Questions and short answers.**
1. *Why a Kronecker structure?* A virtual antenna is a TX path times an RX path, so their errors multiply; `2 + 4` physical gains explain all 8 virtual gains.
2. *How does coupling differ from a gain error?* A gain error is fixed per antenna; coupling mixes neighbours, so its effect on the response changes with angle.
3. *Why can a calibration matrix not remove position errors?* A position error gives a phase proportional to `sin(theta)`, different at every angle; one matrix applied to all angles cannot undo it.

## 12. Calibration from pilot sources

**Maths.** Pilots at known angles give `y_p = d_p Phi a_p + n_p` with unknown amplitudes `d_p`.
- Gain-phase per antenna: the ratios `y_p o conj(a_p)` all point along `g`; the best rank-one fit (largest singular vector) is the estimate.
- TX kron RX gains: reshape `g` to an `N_tx x N_rx` matrix and keep its rank-one part.
- Gains and coupling: nonlinear least squares over the physical gains and Toeplitz coefficients, with the pilot amplitudes solved in closed form inside (variable projection), by Levenberg-Marquardt.
- Full matrix: with `W = Phi^-1` the model is linear, `W y_p = d_p a_p`, solved by least squares for `W` and `d`, with a small ridge pulling `W` towards the gain-only solution when pilots are few.
- Score: `|| c Phi_hat^-1 Phi - I || / sqrt(M)` with `c = M / trace(Phi_hat^-1 Phi)`, which removes the common scale.

**Design choice.** Structured models first, because they need fewer pilots and less SNR; the full matrix as the most general one (`src/+mimo/+calib`).

**Rejected.** Alternating least squares between `W` and the amplitudes (iterative, while the linear form is solved in one step). Self-calibration without pilots (Friedlander and Weiss type): it needs several well-separated sources and many snapshots to be identifiable; the recordings provide labelled road users as pilots instead.

**Questions and short answers.**
1. *Which ambiguity can no pilot calibration remove?* A common complex factor on all antennas (harmless) and, if the pilot angles are themselves offset, a linear phase ramp that looks like an angle offset.
2. *How many pilots does a full matrix need?* With `M^2` unknowns and `M` equations per pilot (minus one amplitude), at least about `M + 1`; near that number the system is close to square and noise is amplified, and fewer pilots need a prior or a ridge.
3. *Why is the structured fit better at low pilot SNR?* It estimates a few parameters from many antennas, so noise on each channel matters less.

## 13. A bumper in front of the array

**Maths.**
- Slab: each layer has the characteristic matrix `[[cos(delta), j sin(delta) / eta], [j eta sin(delta), cos(delta)]]` with `delta = k0 n d cos(theta_t)` and `eta = n cos(theta_t)` (TE) or `n / cos(theta_t)` (TM). The product over layers gives `B, C` and then `r = (eta_0 B - C) / (eta_0 B + C)`, `t = 2 eta_0 / (eta_0 B + C)` (Orfanidis, sections 6.1 and 8.1 to 8.3, `exp(j w t)` convention, `eps' - j eps''`). The insertion transmission relative to free space is `t exp(j k0 d cos(theta))`.
- Direct path: each antenna's ray crosses the bumper at its own point; with curvature, the local wall tilt differs per antenna, so the transmission differs per antenna.
- Bounces: the transmitted wave reflects off the array face and the bumper's inner face and comes back as a second plane wave from `theta + 2 n alpha` (wall tilt `alpha`, round trip `n`). The amplitude of bounce `n` is the bumper's transmission `T(theta - alpha)` times the product over `k = 1..n` of `Gamma_face r_in(theta + (2k - 1) alpha) exp(-j 2 k0 D cos(theta + (2k - 1) alpha))`, one factor per round trip.
- Two way: the virtual response is the TX one-way response kron the RX one-way response.
- A flat bumper parallel to the array, or flat and tilted without bounces, multiplies every antenna by the same factor: no angle error. Error comes from a tilt combined with the bounce, and from curvature.
- Check: one pass through 2.92 mm of polypropylene (`eps_r = 2.47`) at 76.5 GHz, a published measured case, adds `-k0 d (n - 1)`, about -153 deg (a unit test and a design-table row).

**Design choice.** An analytic model whose every input is either from a published source or marked as assumed and swept (`configs/bumper.json`). It is a model for studying calibration, not a prediction for a real car.

**Rejected.** Full-wave electromagnetic simulation (a method-of-moments model of an array behind a large dielectric slab needs far more memory than a laptop has, and its results could not be reproduced without commercial software); multi-bounce ray tracing (more parameters with no data to fix them).

**Questions and short answers.**
1. *Why does a flat bumper parallel to the array not bias the angle?* Every antenna gets the same complex transmission at a given angle, so the phase differences across the array, which carry the angle, do not change.
2. *Why does a tilted bumper bias it?* The bounce wave arrives from a different angle (`theta + 2 alpha`) and adds to the direct wave; the sum is no longer one plane wave.
3. *What does a half-wave-thick slab do?* At its design angle and frequency it reflects nothing and transmits fully; bumper designers choose a thickness near a multiple of half a wavelength in the plastic (about 1.24 mm here) for that reason.

## 14. Calibration that varies with angle

**Maths.** Measured responses `v(theta_p)` at `P` calibration angles. Each method gives the estimator a data correction and a manifold:
- None; gain-phase from the response at 0 deg only (the usual production calibration); one full matrix from all angles.
- Lookup table: each antenna's ratio `v_m / a_m`, normalised per angle by its mean over antennas, interpolated linearly between calibration angles.
- Fourier series: the same ratio as `sum_n c_n exp(j 2 pi n theta / T)` with `T` twice the calibrated sector, at the highest order the angles support, `(P - 1) / 2` (capped at 60), with a small ridge.
- Residual: the full matrix first, then the ratio it leaves over by Gaussian-process regression (RBF kernel, length scale from 0.5 to 60 deg and noise ratio chosen by the marginal likelihood on a grid).
- Every calibrated manifold is scaled to `|a| = sqrt(M)`, because Bartlett divides by `|a|^4` and would otherwise prefer angles where the modelled gain is low.

How dense the angles must be follows from the bounce: its phase `2 k0 D cos(theta)` changes with angle, so the ripple period is about `lambda / (2 D |sin theta|)`, about 20 deg at 30 deg and 12 deg at 60 deg off boresight for `D = 11` mm. The two-way response and the second round trip add faster terms; the design table puts the spacing that samples the two-way first bounce at about 2.9 deg.

**Design choice.** Scored only on test angles that are not calibration angles. Rule: a learned model is kept only if it beats the best interpolation baseline (the lookup table).

**Rejected.** Choosing the Fourier order by leave-one-out: near the ends of the sector the leverage of high orders approaches 1, and on the tilted bumpers this rule chose order 0 (no correction) at 2 deg spacing and wider on the 5 deg tilt, and at 3 deg and wider on the 10 deg tilt, even where the highest order did better on held-out angles (`reports/bumper/calibration.csv`); it is kept as a reported variant (`fourier_loo`). A pilot-free (blind) angle-dependent calibration: not identifiable from single snapshots of single targets.

**Questions and short answers.**
1. *Why must the calibrated manifold be normalised?* Bartlett divides by the steering vector's norm to the fourth power; if that norm varies with angle, the spectrum peaks move towards low-gain angles.
2. *How do you know how many calibration angles you need?* From the fastest variation of the response with angle (here the bounce), like a sampling theorem in angle; then check on held-out angles.
3. *Why can MUSIC and ESPRIT not use the measured manifold?* Spatial smoothing and shift invariance assume an ideal line; with a measured manifold they can only use a data correction (one matrix), not the angle-dependent part.

## 15. The virtual array as a partly calibrated array

**Maths and method.**
- Model: `x = Gamma A(theta) s + n`, `Gamma = diag(exp(j phi_b(i)))`, where `b(i)` is the transmitter of virtual antenna `i` and `phi_1 = 0`. Inside a block the response is known; the block offsets `phi_b` are not. Two causes: a transmitter's hardware phase (stable, so pilots can calibrate it once, section 12) and the motion phase left after a Doppler correction with a wrapped speed, `2 pi m t / N_tx` on transmitter `t` (section 3), which changes from detection to detection.
- Bound (`mimo.bounds.crb_block_offsets`): the deterministic CRB with the offsets as extra unknowns. For one source each offset absorbs the phase of its block, so only the aperture inside the blocks tells the angle: the variance ratio to the calibrated bound is `sum_i (x_i - mean x)^2 / sum_b sum_{i in b} (x_i - mean of block b)^2`. On the 2 x 4 line that is 42 / 10 = 4.2 (2.05 times the standard deviation); on the 3 x 4 layout at zero elevation 47 / 15 = 3.13 (1.77 times). A test checks the 42 / 10 against the general bound, and another that unknown offsets never lower the bound for two sources (`tests/TestBounds.m`).
- Identifiability on the 2 x 4 line: the blocks share no position, but one block alone fixes the angle (a 4-antenna half-wavelength line is unambiguous) and the offset is then the phase between the block beams.
- Offsets from the snapshot (`mimo.partcal.offsets_from_peak`, maximum likelihood for one source): with block beams `b_b(theta) = a_b(theta)^H x_b`, `|sum_b exp(-j phi_b) b_b(theta)|^2 <= (sum_b |b_b(theta)|)^2`, with equality when `phi_b = angle(b_b) - angle(b_1)`. So the joint maximum is at `theta* = argmax sum_b |b_b(theta)|` and the offsets are read off there. The angle FFT of the corrected array peaks at the same `theta*`: for one source, an offset estimated from the same snapshot adds no accuracy, and the error stays on the offset-unknown bound.
- Offsets from shared antennas (`mimo.partcal.offsets_from_overlap`, 3 x 4 layout): antennas of two blocks at the same horizontal position see the same steering phase, so `x_u conj(x_v)` has the phase `phi_b - phi_c` exactly, for any number of sources with a common offset. At a non-zero elevation the raised TX2 adds `pi sin(elevation)`, which this reads as offset.
- RARE (`mimo.partcal.rare`): write `a(theta) = T(theta) h`, with column `b` of `T` the block-`b` part of the ideal steering vector and `h` the block phases. For a true source `E_n^H T(theta_k) h_k = 0`, so `T^H E_n E_n^H T` loses rank at every true angle, whatever `h_k` is; the spectrum is `1 / lambda_min`. The block phases may differ between sources.
- Smoothing that keeps the block phases: take receivers `p .. p+m-1` of every block with the same `p`. The shift multiplies each source by `exp(j pi p sin(theta))` in every block alike, so the phases survive and the sources decorrelate (one snapshot, `n_rx - m + 1` shifts). Forward-backward averaging conjugates and reverses the sub-array: block `b` lands on block `L + 1 - b` with phase `-phi_b`. Up to a common phase this is the same pattern for two blocks always, and for more blocks only when the phases grow linearly with the block index (as the motion phase does).
- ESPRIT inside blocks (`mimo.partcal.esprit_in_blocks`): rows `1 .. m-1` and `2 .. m` of every block are shifted copies of each other for every source, so the rotation eigenvalues are `exp(j pi sin(theta_k))` whatever the block phases. Tests check RARE and ESPRIT inside blocks on noise-free sources, including two sources with a different offset each (`tests/TestPartcal.m`).

**Design choice.** Two answers are compared on the same trials: calibrate the offsets (known, as with pilots; from the snapshot by maximum likelihood; from shared antennas) and then use the full array, or use estimators that need only each block's own calibration. Robustness costs the aperture between the blocks (the bound ratio above), but it also covers offsets that differ between sources, such as two objects in one range-Doppler cell whose speeds differ by a whole Doppler span, which no single correction of the snapshot can remove. `m = 3` keeps two shifts on a 4-receiver block, enough for two sources from one snapshot. Forward-backward averaging is used on two blocks always and on three only for the motion phase.

**Rejected.** The l2,1 mixed-norm and SPARROW formulation (Steffens and Pesavento 2018): heavier, and RARE plus ESPRIT inside blocks already show the trade-off; it stays the next step. Alternating maximum likelihood over arbitrary offsets and several angles: non-convex and slow per detection (for motion phases, which take only a few values, the joint search in section 18 is direct). Forward-backward averaging on three blocks with an arbitrary hardware offset: the reversed pattern no longer matches (above).

**Questions and short answers.**
1. *Why does an unknown block offset cost accuracy even when it can be estimated from the data?* The offset soaks up the phase difference between the blocks, which is exactly what the aperture between the blocks contributes; only the spread of positions inside each block is left. On the 2 x 4 line the variance bound grows by 42 / 10 = 4.2.
2. *Why can a wrap hypothesis test not fix two objects in one cell whose speeds differ by a whole Doppler span?* It applies one correction to the whole snapshot, but the two objects need different corrections (on two transmitters their residual offsets differ by pi). RARE and ESPRIT inside blocks only need each block to be calibrated, so they work per object.
3. *When can forward-backward averaging be used with unknown block offsets?* When reversing and conjugating the sub-array maps the block phases onto the same pattern up to a common phase: always for two blocks, and for more blocks only if the phases grow linearly with the block index.

## 16. Calibration on the recordings against labels, scored once by this code

**Maths and method.**
- Snapshot: the 8 complex values of the virtual array at the range-Doppler cell of the point matched to a labelled object (section 1).
- Days: calibration and every choice on the tuning days (2019-04-09, 2019-04-30); the test days (2019-05-09, 2019-05-29) are scored once by this code, with the frozen chain, on every third frame (an earlier version of this project already scored them once: [EXPERIMENTS.md](EXPERIMENTS.md#test-days-scored-once-by-this-code-with-the-frozen-chain)).
- Geometry check: for an assumed distance `s` between the transmitters, the residual block phase `angle(sum_r x_{2,r} conj(x_{1,r}) exp(-j pi s sin(theta_label)))` should be constant; its mean resultant length (1 for a constant, near 0 for random phases) measures the fit. Receiver gains cancel in this sum.
- Motion phase: circular regression of that residual phase on the labelled radial speed, slope by grid search over the mean resultant length.
- Angle scale: an error that grows with angle (estimates pulled towards or pushed away from boresight) is a change of scale in `u = sin(theta)`: `sin(theta_est) = s sin(theta_label)`. The factor `s` is found by a grid search (0.80 to 1.20, step 0.001) that minimises the median absolute error, and applied after any estimator as `theta = asin(sin(theta_est) / s)`. For a line array this is the same as multiplying every element position by `s`, because the steering vector depends on position and `sin(theta)` only through their product.
- Chain choice: leave one tuning recording out; pooled median error; a more complex chain must beat a simpler one by more than 0.02 deg.
- Transmitter or receiver phase: with channel gains `g[t, r] = c_t d_r` (TX kron RX), the ratio `g[2, r] / g[1, r] = c_2 / c_1` is the same for every receiver, so the transmitter offset is the circular mean of `angle(g[2, r] / g[1, r])` over `r`, and the spread of those four numbers tests the model. A jump measured between antenna 4 (TX1, RX4) and antenna 5 (TX2, RX1) is instead `angle(c_2 / c_1) + angle(d_1 / d_4)` minus whatever the receiver phases add to the mean in-half phase step `psi`, so it cannot separate the two: `jump = angle(x_5 conj(x_4) exp(-j psi))`, with `psi` the phase of the summed adjacent products inside each half.
- Intervals: resample whole recordings (cluster bootstrap), because detections in one recording share the scene, the object and the label quality.
- Freezing: the chain and its settings are in `configs/frozen_choices.json`. `studies/real_calibration.m` fits only the chain's gain values to all tuning-day pilots and writes them to `reports/real/frozen_chain.json` with a SHA-256 hash. It also reruns the leave-one-recording-out comparison for the record and says so if the rule would now pick another chain; the frozen chain stays. `studies/real_evaluate.m` checks the hash before it scores the test days, and a marker file (`reports/real/test_scored.json`) stops a second scoring.

**Design choice.** Labels from the dataset are the reference. They have their own errors, and their angles behave as if they carry the radar's own uncorrected angle, so the median difference from the labels is not the radar's error; calibration against labels also absorbs any fixed angle offset between the label frame and the radar. The angle scale is one number, so it cannot tell its possible causes apart: an element spacing that is not exactly half a wavelength at the frequency used, a cover in front of the antennas, or label geometry (the label's reference point is not where the radar's strongest reflection is, and the gap grows towards the side). It is a candidate chain, used only if it wins the leave-one-recording-out comparison.

**What the run showed.** For one object neither the calibration nor the choice of method clearly changes the difference from the labels: the uncalibrated angle FFT has a median of 2.25 deg (1.82 to 2.96), and the ten combinations of method and calibration lie between 2.20 and 2.49 deg. For two added objects 10 deg apart it helps the high-resolution methods a little (ESPRIT 0.34 to 0.49) and they beat the angle FFT clearly (0.07). In simulation a channel phase spread of 10 deg costs ESPRIT a median error of 0.79 deg (S6, two sources), which is small next to an error of more than 2 deg against the labels, so a gain of that size is hard to see for one object. Separating two objects asks more of the snapshot, and there the choice of method shows. I first read the block-phase slope (0.057 rad per m/s) as a weak motion phase and the phase jump as receiver mismatch. Both readings trusted the labels. If a label is the radar's own uncorrected angle, removing it takes 16/21 of any step between the blocks with it, and a full motion phase and a pure transmitter offset give numbers close to the measured ones (docs/01_theory.md, section 1.16).

**Rejected.** Random splits of detections (they leak scenes between calibration and test); intervals that resample detections (too narrow, because errors within a recording are correlated); a full lookup table over angle on the recordings (section 14), because label noise and the small number of detections beyond 30 deg would make each table cell noisy, and one scale factor is the simplest correction of an error that grows with angle.

**Questions and short answers.**
1. *Why resample recordings and not detections?* Detections in one recording are not independent; resampling them treats thousands of correlated errors as independent and gives intervals that are far too narrow.
2. *What does calibrating against labels fix and what can it not fix?* It fits channel gains and phases that bring the array to the labelled angles. It cannot fix label noise, extended targets or multipath that change from detection to detection, and it cannot find an error that the labels share with the radar: check first that the reference is independent.
3. *Why leave one recording out on the tuning days?* So the choice between chains is made on data the calibration was not fitted to, without touching the test days.
4. *Why can gain-phase calibration not remove an error that grows with angle?* A gain multiplies each channel by the same number at every angle. A spacing error adds a phase of `pi dx_k sin(theta)` to channel `k`, which changes with angle, so a fixed gain can cancel it at one angle only; a scale on `sin(theta)` (or a table over angle) is needed.
5. *How do you tell a transmitter phase offset from receiver mismatch on a 2 x 4 virtual array?* Fit one gain per virtual channel against known angles. For each receiver, the TX2-to-TX1 phase ratio cancels that receiver's own phase and leaves the transmitter offset, so the four ratios should agree (a check of the model) and their mean is the offset; receiver mismatch shows up as different phases between receivers inside each half. The four values, their spread and the phase jump between antennas 4 and 5 (which also contains RX1 against RX4) are in `reports/real/receiver_mismatch.csv`. In the run the four ratios agree within 0.053 rad on the test days, and removing the receiver phases takes the jump from -0.67 to -0.16 rad. That is not proof: the angles must be known independently of the radar. With labels that carry the radar's own angle, a pure transmitter offset gives similar numbers and passes the same criteria.
6. *The high-resolution methods win clearly in simulation. Why not for one object on the road?* In simulation the truth is exact and the baseline fails because of a second target. With one object the angle FFT is already the maximum likelihood estimator for white noise and a correct array, so there is nothing left to win; and the labels of these recordings cannot show a small gain, because they are not an independent angle reference.

## 17. Reproducible runs

**Maths and method.** Every trial draws its random numbers from its own substream of one `mrg32k3a` stream with the study's seed (substream = trial number), so trial `t` sees the same numbers whichever worker runs it and in whatever order. Sweep points run on MATLAB's thread workers (`backgroundPool`, part of base MATLAB) through `mimo.util.run_points`, which falls back to running a job here if a thread worker cannot. `run_all` hashes each step's inputs (configs, study code and the package files it calls) and skips a step whose outputs match; checkpoints in MATLAB Drive let a dropped session resume.

**Design choice.** One stream per trial rather than one stream per study, so adding workers or reordering points changes no number (`TestFrontend/frames_on_thread_workers_give_the_same_rows` checks the same for the front end).

**Rejected.** One global stream (results would depend on the order and number of workers); process-based parallel loops (they need an extra toolbox, and thread workers suffice for this arithmetic).

**Questions and short answers.**
1. *Why substreams instead of reseeding per trial?* Substreams of `mrg32k3a` are spaced far apart by construction, so they never overlap; seeds chosen by hand give no such guarantee.
2. *How do you know a parallel run gives the same numbers as a serial one?* Each job's numbers depend only on its own substream; a test runs the same jobs both ways and compares the rows.
3. *When does `run_all` rerun a study?* When the hash of its inputs changes: its config, its own code, or the package functions it calls.

## 18. Maximum likelihood for one or two targets, and one wrap count per target

**Maths.** With unknown waveforms in white noise, the most likely angles are those whose steering vectors span the subspace that holds the most power of the data: maximise `|P x|^2` with `P = A (A^H A)^-1 A^H`. For one target this is the beam spectrum. For two targets the `2 x 2` inverse has a closed form, `|P x|^2 = (n_j |b_i|^2 + n_i |b_j|^2 - 2 Re(b_i* g b_j)) / (n_i n_j - |g|^2)` with beam outputs `b`, overlap `g = a_i^H a_j` and norms `n`, so all pairs of grid angles are scored at once with matrix products. The best pair is refined by Gauss-Newton steps, whose matrix is the one of the deterministic bound.

For transmitters taking turns, a target with `m` Doppler wraps has the response `a(theta)` times a known phase pattern over the transmitters. There are only as many patterns as transmitters, so the search runs over the angle and the wrap count of each target together (`mimo.tdm.joint_wraps`): 3 pairs of wrap counts with 2 transmitters, 6 with 3.

**Design choice.** A full search over pairs instead of alternating between the targets: on 8 antennas the grid has 256 angles, so 65,536 pairs, and a whole call takes 1.5 ms; the start cannot get stuck in a local maximum of a one-target search. The grid spacing is 1/32 of the beamwidth, fine enough to start inside the hill of the highest maximum. Each refinement step is halved until the power grows, so refinement never makes the start worse. The function takes any response of the array, or a list of candidate responses per target; the wrap counts are one use of that list.

**Rejected.** Alternating projection (Ziskind and Wax): cheaper for many targets, but it starts from a one-target search, which is misled in the case that motivated this method, two echoes in opposite phase. A search over arbitrary block phases for two targets: more unknowns than the motion phase needs. Adding the method to the recordings evaluation: its five methods were fixed before that run.

**What the runs show (S15, S16).** On the bound from 10 dB on with one snapshot and sources 20 deg apart (0.99 to 1.05 times; close pairs at 10 dB stay above it), and at every phase difference of two echoes 8 deg apart (0.97 to 1.10). Two targets in one cell, 10 deg apart at 20 dB, are resolved in every trial whatever their speeds. The weak side: at 0 dB SBL has the lower RMSE (7.24 against 9.55 deg), the cost grows with the square of the grid (14.9 ms on 32 antennas), and three or more targets are not covered.

**Questions and short answers.**
1. *Why does maximum likelihood reach the bound when MUSIC and ESPRIT stay a little above it?* It uses all 8 antennas. MUSIC and ESPRIT need smoothing to handle one snapshot, which leaves them an effective array of 6.
2. *Why is it worse than SBL at 0 dB?* Below the threshold a noise peak can hold more power than the true pair, and the search then picks a point far away. The bound describes small errors around the truth and says nothing about such jumps.
3. *Why can this method separate two targets whose speeds differ by a whole Doppler span, when the wrap test cannot?* The wrap test applies one correction to the whole snapshot, so one of the two targets always keeps a wrong phase. Here each target has its own wrap count in the model, so both are described correctly at once.
