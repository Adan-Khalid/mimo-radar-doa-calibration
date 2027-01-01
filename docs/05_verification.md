# 5. Verification

Before any number is used to compare methods, each block is checked against a case whose answer is known. This page has two parts: known-truth simulation (5.1 to 5.5) and the checks on the recordings (5.6). Every number quoted here comes from a table in `reports/`; the design values come from `reports/design/design_table.csv` (step 2).

## 5.1 Unit tests against known truth

`tests/` holds one `matlab.unittest` class per block of the [block diagram](03_block_diagram.md). Each test compares the code with a closed form, a value worked out by hand, or a noise-free case whose answer is exact. `run_all` runs them all at the start of every run and writes `reports/tests/test_results.csv`; CI runs them on every push, leaving out the one test tagged `Slow` (`.github/workflows/ci.yml`).

| Test class | Block | Checked against |
| --- | --- | --- |
| `TestSignal` | snapshots | noise power and size, constant-modulus deterministic sources, coherent and correlated sources, the sample covariance by hand |
| `TestBounds` | Cramer-Rao bounds | the closed form for one source on a line and how it scales with SNR, snapshots and aperture; the exact stochastic bound for one source; stochastic above deterministic for two sources; the block-offset bound equal to 42 / 10 times the calibrated one on the 2 x 4 line, and never below it |
| `TestDoa` | estimators | the documented grid and peak rules; a parabola's vertex; persymmetry of the smoothed covariance; a noise subspace orthogonal to the sources; noise-free ESPRIT exact; every method finds two sources 30 deg apart; smoothing resolves coherent sources; IAA and SBL from one snapshot; the usage example of the README finds both targets; without noise and in opposite phase SBL stops outside a pair 8 deg apart, unchanged with 20 times more iterations, while ESPRIT finds it (a known limitation, kept visible) |
| `TestEval` | statistics | Wilson intervals and quantiles against hand values; matched errors and the resolution rule; bootstrap RMSE against a direct computation; the cluster bootstrap resamples whole groups |
| `TestTdm` | motion phase | the Doppler at `v_max` is half a cycle; the motion phase `4 pi v t T_c / lambda`; the correction undoes it exactly; one wrap leaves pi on the second of two blocks and steps of `2 pi / 3` on three; the hypothesis test picks the right wrap |
| `TestImpair` | imperfections | symmetric Toeplitz coupling with unit diagonal; the virtual error is the Kronecker product; no errors give the ideal array; random errors follow the requested spreads |
| `TestCalib` | pilot and angle-dependent calibration | noise-free pilots give the gains up to a common factor; the structured fits recover transmit, receive and coupling values; the full matrix is exact with enough noise-free pilots; gains alone cannot remove coupling; the table reproduces the responses at the calibration angles and the Fourier series a smooth response; calibrated manifolds have norm `sqrt(M)` |
| `TestBumper` | bumper | a lossless slab conserves energy, a lossy one absorbs; a half-wave slab is transparent at normal incidence; air has unit insertion transmission; one pass through the published measured sheet is about -153 deg; a flat bumper without bounces gives no angle error at any tilt; tilt or curvature changes the phase differences |
| `TestPartcal` | partly calibrated array | offsets applied and removed per block; one-source offsets from the snapshot exact without noise; offsets from shared antennas exact for two sources; RARE and ESPRIT inside blocks exact without noise, also with a different offset per source; both within 0.15 deg at 60 dB with random offsets |
| `TestFrontend` | front end | radar limits against the hand calculation; a periodic Hann window; range FFT amplitude; transmitter-major virtual array; simulated targets land in the right range, Doppler and angle cells; the TDM correction removes the motion bias; the OS-CFAR factor against its closed form and its false-alarm rate on Gamma noise; matching, label speeds, file reading and the extraction of a synthetic recording; a web page served instead of the archive is caught; one folder downloaded out of a remote zip archive unpacks to the original files, and the directory of an archive over 4 GB is read; thread workers give the same rows as a serial run (tagged `Slow`) |
| `TestReal` | calibration chain for the recordings | on synthetic snapshots with known values: the mean resultant length, the circular slope fit, the transmitter distance, the motion-phase slope and its correction, known gains, an angle scale, the transmitter and receiver phase split, the chain order, the canonical JSON and its hash |
| `TestScene` | maps of one recorded moment | on synthetic frames: two walkers 9 deg apart merge in the angle FFT and show as two directions in SBL, standing targets and noise are left out, channel phases are removed before both methods; the blur changes nothing outside its ellipse |
| `TestUtil` | utilities | SHA-256 against the standard test vectors and against the system tool |

The tests run on synthetic data only, so they need neither the recordings nor any toolbox.

## 5.2 Design predictions checked by the simulation studies

The design calculations (step 2) predicted several numbers before any study ran. The studies measure the same quantities with noise, random angles and finite trials.

| Prediction (design table) | Measured in simulation | Agreement |
| --- | --- | --- |
| Angle FFT resolution at broadside 14.5 deg on 8 antennas | The angle FFT resolves a coherent pair from 12 deg on (0.43 at 10 deg) and two one-snapshot sources in 0.61 to 0.64 of trials at 16 deg (`reports/sim/resolution.csv`) | the threshold sits near the predicted limit: one-snapshot sources are resolved in 0.26 to 0.53 of trials from 10 to 14 deg and at most 0.06 at 8 deg or closer |
| Largest unambiguous speed 8.08 m/s on the recordings' layout (8.11 m/s at 77 GHz, the frequency of the motion-phase study) | The measured-Doppler correction keeps the 90th percentile at 0.33 to 0.40 deg up to 8 m/s and fails from 9 m/s on (13.2 to 14.6 deg); on the board layout (5.41 m/s) it fails from 6 m/s on (`reports/tdm/tdm_vs_speed.csv`) | the failure starts at the first speed above `v_max` on both layouts |
| Angle error without motion correction 0.68 deg per m/s at broadside, 5.5 deg at `v_max` | Median error without correction 0.73, 1.47, 2.87 and 5.67 deg at 1, 2, 4 and 8 m/s, targets spread over +-40 deg (same table) | about 0.7 deg per m/s; slightly above the broadside value, as expected, because the same phase error is a larger angle error away from broadside |
| Standard deviation ratio with unknown block offsets: 2.05 (2 x 4) and 1.77 (3 x 4) | The bound itself (`reports/partcal/bounds.csv`), and the angle FFT after offsets from the snapshot against offsets known: 0.42 to 0.47 against 0.20 to 0.22 deg on the 2 x 4 line, 0.34 to 0.40 against 0.19 to 0.22 on the 3 x 4 layout (`reports/partcal/offset.csv`) | the measured ratios (about 2.1 and 1.8) match the predicted price of the unknown offsets |
| Calibration-angle spacing that samples the two-way first bounce: 2.9 deg | On the tilted bumpers, every interpolating method (lookup table, Fourier series, GP residual) stays above 1.6 deg RMS at 5 deg spacing or wider, is at 0.99 to 1.94 deg at 3 deg, and reaches 0.27 to 1.14 at 2 deg, over 20 noise draws (`reports/bumper/calibration.csv`) | the gain grows steadily as the spacing shrinks, with no sharp threshold: at 3 deg, about the predicted spacing, the best method is already 1.8 to 3.4 times below no calibration (0.99 deg on the 10 deg tilt, 1.45 on the 5 deg tilt); below 1 deg on both tilts needs 2 deg |
| One pass through the published measured sheet: -153.3 deg; half-wave thickness 1.24 mm | `TestBumper` (5.1) | exact checks of the slab model |
| Trials for a +-10 % RMSE interval: 193; for a +-0.06 probability interval: 267 | At 300 trials, ESPRIT's one-snapshot RMSE at 20 dB is 0.282 (0.258 to 0.306), about +-9 %; SBL's probability of resolution at 10 dB and 8 deg is 0.77 (0.72 to 0.81), about +-0.05 (`reports/sim/rmse_vs_snr.csv`, `resolution.csv`) | as designed when the errors have no outliers; RMSE intervals widen where a few trials miss (the angle FFT at 20 dB: 2.50, 1.37 to 3.60), which is why medians are reported too |

## 5.3 Estimators against the Cramer-Rao bound

An estimator that is implemented correctly should approach the bound at high SNR and many snapshots, and leave it below a threshold SNR. From `reports/sim/rmse_vs_snr.csv` and `rmse_vs_snapshots.csv` (two sources 20 deg apart near broadside, one random common offset per trial):

- **One snapshot, 10 to 30 dB:** maximum likelihood stays at 0.99 to 1.05 times the deterministic bound, as theory says it should once the SNR is high enough. ESPRIT stays at 1.03 to 1.15 times it, MUSIC at 1.14 to 1.23, SBL at 0.98 to 1.32 and IAA at 1.14 to 1.45. SBL's 0.757 deg at 10 dB is just below the averaged bound of 0.776; the bound lies inside its interval (0.71 to 0.80), so this is within Monte Carlo noise, and the same holds for maximum likelihood (0.772, interval 0.72 to 0.82).
- **Threshold:** with one snapshot, at 0 dB and below every method is 3 to 7 times above the bound, the threshold effect that the theory predicts (`docs/01_theory.md`, section 1.4).
- **Phase difference:** for two sources 8 deg apart, one snapshot at 20 dB, maximum likelihood stays within 0.97 to 1.10 times the bound at every phase difference of the echoes and ESPRIT within 1.08 to 1.59; SBL within 0.97 to 1.36 up to 165 deg (below 1 only inside its interval) and 1.67 in opposite phase, where it is biased (`reports/sim/resolution_vs_phase.csv`, S14).
- **Many snapshots:** at 10 dB and 64 snapshots ESPRIT (0.0858 deg), SBL (0.0807) and maximum likelihood (0.0804) are consistent with the stochastic bound (0.0806), which lies inside all three intervals.
- **Angle FFT:** with one snapshot its RMSE levels off near 0.8 deg at 25 and 30 dB (6 and 10 times the bound); with 16 snapshots it stays at 0.12 to 0.13 deg from 20 dB on while the bound keeps falling (7.8 times the bound at 30 dB). This is the expected bias from the second source's sidelobe on the beam peak, not a fault: the bias does not shrink with SNR.

The settings that these curves depend on (subarray length, SBL noise handling) were fixed before the comparison (S1 in [EXPERIMENTS.md](EXPERIMENTS.md)).

## 5.4 Known-truth checks inside the studies

Some study outputs have an exact answer and serve as checks of the whole study code, not only of single functions:

- **A flat bumper parallel to the array gives no angle error.** The study's largest error over +-60 deg is 3e-7 deg, rounding (`reports/bumper/error_summary.csv`).
- **The wrap hypothesis test picks the true wrap count.** It does so in every trial at every speed to 24 m/s on both layouts (`wrap_correct` column of `reports/tdm/tdm_vs_speed.csv`).
- **Offsets known give the calibrated bound; offsets estimated from the snapshot give the offset-unknown bound.** The angle FFT with offsets known reaches 0.20 to 0.22 deg against a calibrated bound of 0.22 on the 2 x 4 line; with offsets from the snapshot it reaches 0.42 to 0.47 deg against an offset-unknown bound of 0.44 to 0.45 (`reports/partcal/offset.csv`), as section 1.15 of the theory says it must.
- **The wrap hypothesis test equals the true-Doppler correction for one target.** The angle FFT reaches 0.19 to 0.23 deg with either on the 2 x 4 line at every speed (`reports/partcal/speed.csv`).

## 5.5 What the simulation does not verify

- **Elevation:** every partly calibrated and motion-phase study uses zero elevation. On the 3 x 4 layout an elevation adds a phase to the raised block that the shared-antenna offset estimate reads as an offset.
- **The bumper:** the model is analytic, with an assumed array-face reflection and swept tilt and curvature. It shows how calibration behaves against an error that changes with angle; it is not a prediction for a real bumper.
- **Hardware and labels:** real channel mismatch, coupling, the front end on real frames and the error of the labels themselves are only seen on the recordings (5.6).

## 5.6 Recordings

The recordings have no exact truth, so these are checks of consistency, not of accuracy.

- **Transmitter geometry (RD1).** Of six assumed distances between the transmitters, the four half wavelengths of the 8-antenna line fit best: mean resultant length 0.83 (0.76 to 0.89), against 0.61 (0.50 to 0.71) for the next best (`reports/real/tuning_checks.json`).
- **Motion phase (RD2).** The fit gives 0.057 rad per m/s (0.039 to 0.104) against 0.194 in theory. It removes the labelled angle first, so with labels that carry the radar's own uncorrected angle it would show 0.046 for a full motion phase. This check can neither confirm nor contradict the theory; one without labels is needed.
- **Receiver mismatch (RD5).** Both criteria fixed before the run hold on the test days (`reports/real/receiver_mismatch.json`, section 6.8 of the results). They would also hold for a pure transmitter offset if the labels carry the radar's own angle, so the cause of the jump is open. The field `supported` in that file only says that both criteria hold.
- **What was scored.** `reports/real/test_scored.json` stores the SHA-256 of the frozen chain and of the front-end settings, equal to those in `reports/real/frozen_chain.json`, the recordings scored, the one without a detection, and the date. The file stops a second scoring.
