# Experiments

One row per run that produces a number used anywhere. Baseline first, then one change at a time, each with its settings file, seed and output file. Every simulated study uses a fixed seed and one random substream per trial, so rerunning it reproduces its table. Every number below is read from the table named in its row; `run_all('full')` writes them all. Choices and their reasons are in [DECISIONS.md](DECISIONS.md).

Intervals are 95 %: bootstrap over Monte Carlo trials for RMSE, Wilson intervals for probabilities, and resampling of whole recordings for the recordings. Run times are from MATLAB Online with 8 computation threads (the `machine` column of `reports/runtime/runtime.csv`).

## Simulation

Array for the estimator studies: 8-element half-wavelength line (the virtual array of the recordings' 2 x 4 layout). Two sources unless stated. Bounds are the deterministic Cramer-Rao bound for one snapshot and the stochastic bound for more, averaged over the trials' angles.

| ID | What | Main result |
| --- | --- | --- |
| [S1](#s1) | Subarray length `L` for MUSIC and ESPRIT; SBL noise known or learned | `L = 6` for MUSIC and ESPRIT; SBL learns the noise power (its intervals overlap those with the noise known) |
| [S2](#s2) | RMSE against SNR | one snapshot, 20 dB: maximum likelihood 0.258 deg, SBL 0.268, ESPRIT 0.282, bound 0.246; angle FFT 2.50 |
| [S3](#s3) | RMSE against snapshots | 64 snapshots, 10 dB: maximum likelihood 0.0804 deg, SBL 0.0807 and ESPRIT 0.0858 on the stochastic bound (0.0806); angle FFT 0.124 |
| [S4](#s4) | Probability of resolution against separation | one snapshot, 10 dB, 8 deg apart: maximum likelihood 0.79, SBL 0.77, ESPRIT 0.66, angle FFT 0.03 |
| [S5](#s5) | Angle error from the TDM motion phase against radial speed | wrap test 0.33 to 0.41 deg (90th percentile) at every speed to 24 m/s; measured Doppler alone 13.2 to 14.6 above `v_max` |
| [S6](#s6) | Angle error against array imperfections, no calibration | ESPRIT median 0.16 to 0.20 deg on a perfect array, 0.79 at 10 deg phase spread, 0.88 at -10 dB coupling |
| [S7](#s7) | Pilot calibration against number of pilots and pilot SNR; structured and unstructured truth | gain-phase plus coupling 0.40 to 0.43 deg (90th percentile) from 3 pilots; no calibration 3.1 to 3.8 |
| [S8](#s8) | Angle error caused by the bumper model, no calibration | tilt 5 deg: RMS 2.88 deg, largest 9.31; an untilted flat bumper causes none |
| [S9](#s9) | Calibration that varies with angle, against calibration-angle density | tilt 5 deg, 2 deg spacing: RMS 2.69 deg without calibration, 0.62 with the full matrix plus GP residual, 0.83 with the lookup table |
| [S10](#s10) | Bumper calibration with every estimator | tilt 5 deg, 2 deg spacing: angle FFT with the GP residual and SBL with the table 0.42 deg; MUSIC and ESPRIT 2.43 to 2.64 |
| [S11](#s11) | Run time per call | 8 antennas, one snapshot: ESPRIT 0.11 ms, angle FFT 0.78, maximum likelihood 1.5, SBL 10.4 |
| [S12](#s12) | Partly calibrated array: an unknown phase on every transmitter block after the first | unknown offsets raise the one-target bound 2.05 times (2 x 4 line); ESPRIT inside the blocks resolves 0.97 to 0.99 of pairs |
| [S13](#s13) | The TDM motion phase as a block offset, with one or two targets per cell | speeds one Doppler span apart: single corrections resolve at most 0.06, ESPRIT inside the blocks 0.92 (2 TX) and 0.99 (3 TX) |
| [S14](#s14) | Probability of resolution and RMSE against the phase difference of two echoes | 8 deg apart, one snapshot, 20 dB: SBL resolves 0.91 to 1.00 at every phase but has 3.00 deg RMSE in opposite phase (bound 1.79, ESPRIT 1.98); MUSIC 0.36 and IAA 0.30 in phase |
| [S15](#s15) | Maximum likelihood as a sixth estimator in S2 to S4, S11 and S14 | on the bound from 10 dB on (0.99 to 1.05 times, one snapshot) and at every phase difference (0.97 to 1.10); worse than SBL at 0 dB (9.55 against 7.24 deg) |
| [S16](#s16) | Two targets in one cell, each with its own wrap count | 10 deg apart, 20 dB: resolves 1.00 on both layouts, with equal speeds and with speeds one span apart (before: 0.985 and 0.92 at best on 2 TX) |

### S1

Subarray length `L` for MUSIC and ESPRIT; SBL noise known or learned.

- **Settings:** `configs/studies/estimators.json` (`settings_choice`): 1 snapshot, 20 dB, separations 6 and 8 deg, `L` = 4 to 7, 200 trials
- **Seed:** 2026
- **Output:** `reports/sim/settings_choice.csv`
- **Result:**
  - At 8 deg, `L = 6` gives the lowest RMSE of both methods (ESPRIT 1.05 deg, MUSIC 8.8; MUSIC's median error 0.67).
  - At 6 deg the lowest RMSE is ESPRIT 4.2 (`L = 5`) and MUSIC 15.2 (`L = 7`), against 6.1 and 15.6 with `L = 6`, intervals overlapping; the probability of resolution at 6 deg is highest or joint highest with `L = 6` (ESPRIT 0.84, MUSIC 0.715).
  - MUSIC's large RMSE comes from a few trials far off (median 1.03 deg at 6 deg).
  - SBL with known noise 1.78 and 1.11 deg, learned 2.71 and 1.14 (6 and 8 deg), intervals overlapping; learned is used (D6).

### S2

RMSE against SNR.

- **Settings:** `rmse_vs_snr`: angles -10 and +10 deg plus one common offset uniform in +-2 deg per trial, SNR -5 to 30 dB, 1 and 16 snapshots, 300 trials
- **Seed:** 2026
- **Output:** `reports/sim/rmse_vs_snr.csv`, `reports/figures/estimators_rmse_vs_snr.png`
- **Result:**
  - One snapshot, 20 dB: angle FFT 2.50 deg (1.37 to 3.60; median 0.30), MUSIC 0.301, ESPRIT 0.282, IAA 0.356, SBL 0.268; bound 0.246.
  - The angle FFT levels off near 0.8 deg at 25 and 30 dB (6 and 10 times the bound), the bias that the other source's sidelobe puts on its peak.
  - One snapshot from 10 dB on: ESPRIT 1.03 to 1.15 times the bound, MUSIC 1.14 to 1.23, SBL 0.98 to 1.32, IAA 1.14 to 1.45 (SBL's 0.757 deg at 10 dB is just below the averaged bound of 0.776, which lies inside its interval, 0.71 to 0.80).
  - At 0 dB and below every method is 3 to 7 times above the bound (threshold effect). 16 snapshots, 30 dB: ESPRIT 0.0172, SBL 0.0181, MUSIC 0.0195, IAA 0.0294, angle FFT 0.125; bound 0.0160.

### S3

RMSE against snapshots.

- **Settings:** `rmse_vs_snapshots`: 10 dB, 1 to 64 snapshots, angle offset as S2, 200 trials
- **Seed:** 2026
- **Output:** `reports/sim/rmse_vs_snapshots.csv`, `reports/figures/estimators_rmse_vs_snapshots.png`
- **Result:**
  - One snapshot: angle FFT 7.30 deg, SBL 0.781, ESPRIT 0.820, MUSIC 0.901, IAA 0.949; deterministic bound 0.777.
  - With 2 snapshots MUSIC, ESPRIT, IAA and SBL have a higher RMSE than with one (1.39 to 1.92 deg), with wide intervals (lower ends 0.61 to 0.75) that include the one-snapshot values, while the angle FFT improves (4.85).
  - The source model changes at this step: one snapshot carries constant-modulus waveforms at the set SNR, two or more carry Gaussian waveforms, under which a source can be weak in both snapshots.
  - The step from 1 to 2 snapshots therefore compares two models, and the rise was not tested further.
  - At 8 snapshots the angle FFT (0.276) matches the others (0.265 to 0.296); beyond that it falls more slowly (0.181, 0.157 and 0.124 at 16, 32 and 64) while ESPRIT (0.0858) and SBL (0.0807) follow the stochastic bound (0.0806, inside both intervals); MUSIC 0.0977, IAA 0.126.

### S4

Probability of resolution against separation.

- **Settings:** `resolution`: 1 snapshot at 10 and 20 dB, separations 2 to 16 deg, centre uniform in +-20 deg, 300 trials; fully coherent pair, 16 snapshots, 20 dB, 200 trials
- **Seed:** 2026
- **Output:** `reports/sim/resolution.csv`, `reports/figures/estimators_resolution.png`
- **Result:**
  - One snapshot, 10 dB, 8 deg apart: SBL 0.77 (0.72 to 0.81), ESPRIT 0.66, IAA 0.53, MUSIC 0.49, angle FFT 0.03.
  - At 20 dB, 6 deg apart: ESPRIT 0.89, SBL 0.87, MUSIC 0.75, IAA 0.61, angle FFT 0.01.
  - The angle FFT reaches 0.64 at 16 deg (10 dB), just beyond its 14.5 deg resolution.
  - Coherent pair: ESPRIT and MUSIC with smoothing resolve 4 deg (0.995 each), SBL from 6 deg (0.31 at 4), IAA from 8 deg (0.145 at 6), the angle FFT from 12 deg (0.43 at 10).
  - The phases of the two one-snapshot echoes are drawn at random in every trial, so these probabilities average over their phase difference; S14 holds it fixed.

### S5

Angle error from the TDM motion phase against radial speed.

- **Settings:** `configs/studies/tdm.json`: one target uniform in +-40 deg, 20 dB, one snapshot, 77 GHz, 60 us chirps, Doppler quantised to 255 bins, speeds 0 to 24 m/s in 1 m/s steps, 150 trials per speed, angle FFT
- **Seed:** 2026
- **Output:** `reports/tdm/tdm_vs_speed.csv`, `reports/figures/tdm_motion_phase.png`
- **Result:**
  - 90th percentile error; the table gives each a 95 % interval from a bootstrap over trials.
  - Recordings' layout (2 TX, unambiguous to 8.11 m/s): static 0.37 deg; no correction 3.37 deg at 4 m/s and 6.49 at 8; correction with the measured Doppler 0.33 to 0.40 up to 8 m/s, then 13.2 to 14.6 once the speed wraps; measured Doppler plus the wrap hypothesis with the highest beam peak 0.33 to 0.41 at every speed to 24 m/s, with the true wrap count chosen in every trial.
  - Board layout (3 TX, 5.41 m/s): no correction 5.86 deg at 4 m/s; measured Doppler 0.30 to 0.38 below 5.41 m/s and 15.4 to 17.5 above; wrap hypotheses 0.27 to 0.38 at every speed.
  - One target per cell; two targets in one cell are in S13.

### S6

Angle error against array imperfections, no calibration.

- **Settings:** `configs/studies/calibration.json` (`imperfection`): two sources 20 deg apart, centre uniform in +-30 deg, one snapshot, 20 dB, 100 trials per level, each with a new random array; gain-phase error (phase std 0 to 30 deg, gain std phase / 20 dB), receiver coupling at one spacing (-40 to -10 dB), position error (std 0 to 0.2 half wavelengths)
- **Seed:** 2026
- **Output:** `reports/sim/imperfections.csv`, `reports/figures/imperfections.png`
- **Result:**
  - Median error of ESPRIT: 0.16 to 0.20 deg with a perfect array, 0.47 at 5 deg phase error, 0.79 at 10, 1.93 at 20, 3.34 at 30; coupling at -20 dB 0.31 and at -10 dB 0.88; positions at 0.1 half wavelengths 0.49 and at 0.2 0.80.
  - MUSIC, IAA and SBL stay within 0.76 to 1.45 times ESPRIT's median at every level (the widest ratio: IAA 0.236 against 0.162 with no position error; SBL is lowest at large gain-phase errors, 2.61 at 30 deg).
  - The angle FFT's median error (0.55 and 0.60 deg on a perfect array, set by the second source) grows with gain-phase error (2.94 at 30 deg) and less with coupling (0.94 at -10 dB) or position error (0.87 at 0.2); its RMSE (5.3 to 15.8 deg) is dominated by trials in which it misses a source.

### S7

Pilot calibration against number of pilots and pilot SNR; structured and unstructured truth.

- **Settings:** `calibration`: truth gain 1 dB and phase 20 deg std per physical antenna, receiver coupling -20 dB at one spacing and -26 dB at two, no transmitter coupling; pilots spread over +-60 deg; 20 test targets in +-50 deg at 20 dB per trial, scored with the angle FFT; 100 trials (2,000 test targets) per point. Sweeps: pilots 1 to 20 at 30 dB; pilot SNR 10 to 40 dB with 8 pilots; pilots 1 to 20 with an unstructured truth (independent gain per virtual antenna, no coupling)
- **Seed:** 2026
- **Output:** `reports/sim/calibration_vs_pilots.csv`, `calibration_vs_snr.csv`, `calibration_unstructured_truth.csv`, `reports/figures/calibration_pilots.png`
- **Result:**
  - 90th percentile error at 30 dB: none 3.1 to 3.8 deg; gain-phase (either model) 0.51 to 0.61 from one pilot; gain-phase plus coupling (TX kron RX) 0.40 to 0.43 from 3 pilots, but unstable at 2 (RMSE 7.8).
  - The full matrix is as good as gains with 1 to 3 pilots (0.60 to 0.64), fails at 8 pilots (24.5 deg; with 8 antennas its least-squares system of 64 matrix entries plus one amplitude per pilot becomes square near 9 pilots, where noise is amplified; 1.19 at 12) and comes close to the coupling model only at 20 pilots (0.456 against 0.399).
  - Pilot SNR, 8 pilots: coupling model 0.68, 0.44, 0.40, 0.39 deg at 10, 20, 30, 40 dB; gains 0.72 to 0.52; full matrix 57.7 to 3.18.
  - With an unstructured truth, the TX kron RX gain model keeps a model error (median array error 0.19 to 0.22 against 0.006 to 0.030 for per-antenna gains) and a 90th percentile of 0.49 to 0.60 deg against 0.38 to 0.40.
  - The 90th percentiles carry 95 % intervals from a bootstrap that resamples whole trials, since the 20 test targets of a trial share one array.

### S8

Angle error caused by the bumper model, no calibration.

- **Settings:** `configs/bumper.json` (painted polypropylene 2.9 mm, 11 mm in front of the array, face reflection -0.6, two round trips, TE, 77 GHz) and `configs/studies/bumper.json`; sweeps of tilt, curvature, face reflection and plastic permittivity; angle FFT, one noise-free source, 0.5 deg steps over +-60 deg
- **Seed:** none (noise-free)
- **Output:** `reports/bumper/transmission.csv`, `error_vs_angle.csv`, `error_summary.csv`, `reports/figures/bumper_transmission.png`, `bumper_error.png`
- **Result:**
  - One pass through the painted bumper costs 1.97 dB at normal incidence (0.77 dB without paint).
  - Untilted flat bumper: no angle error (largest 3e-7 deg, rounding; it adds the same phase to every antenna).
  - Tilt 5 deg: RMS error 2.88 deg over +-60 deg, largest 9.31; tilt 10: 3.42 and 9.68; tilt 15: 2.63 and 8.68.
  - Curved, radius 0.5 m: 0.19 and 0.54; 0.2 m: 0.45 and 1.17.
  - Face reflection -0.3, -0.6, -0.9 at 5 deg tilt: RMS 1.26, 2.88, 5.43 deg.
  - Plastic permittivity 2.23 to 3.25: RMS 2.41 to 2.88 deg.
  - In this model the errors come from the bounces between bumper and array face, which arrive from other angles once the bumper is tilted.

### S9

Calibration that varies with angle, against calibration-angle density.

- **Settings:** `calibration`: cases tilt 5 deg, tilt 10 deg, curved 0.2 m; 9 to 121 calibration angles over +-60 deg at 40 dB; held-out test angles every 0.5 deg in +-55 deg at 30 dB; methods none, gain-phase at 0 deg only, full matrix, lookup table, Fourier series (highest order the angles support; leave-one-out order as a variant), full matrix plus GP residual; 20 noise draws per point, RMS with a 95 % interval from a bootstrap over draws. SNR sweep: tilt 5, 61 angles (2 deg), 20 to 50 dB
- **Seed:** 2026
- **Output:** `reports/bumper/calibration.csv`, `reports/figures/bumper_calibration.png`
- **Result:**
  - RMS error on held-out angles, mean of 20 noise draws, with its 95 % interval in the table.
  - No calibration 2.66 to 2.69 (tilt 5) and 3.33 to 3.37 (tilt 10) deg; gain-phase at 0 deg 2.69 to 3.90; full matrix 2.48 to 2.98 from 17 angles on, and it fails at 9 angles (4.26 and 32.3), the near-square case of S7.
  - Tilt 5, 2 deg spacing: GP residual 0.62 (0.53 to 0.69), table 0.83 (0.77 to 0.89), Fourier 1.14; 1.5 deg: GP 0.33 (0.25 to 0.38), table 0.39 (0.33 to 0.44), Fourier 0.65; 1 deg: table 0.27, Fourier 0.32, GP 0.34.
  - On the 5 deg tilt a few test angles keep errors of 6.8 to 8.6 deg for every interpolating method at 1 to 2 deg spacing, so the RMS is several times the median (0.06 to 0.20) and the 90th percentile (0.20 to 0.65).
  - Tilt 10, 2 deg spacing: GP 0.27 (0.17 to 0.36), Fourier 0.43, table 0.52 (0.48 to 0.55); 1.5 deg: table 0.091 (0.089 to 0.094), GP 0.110 (0.106 to 0.114), Fourier 0.146.
  - At 3 deg spacing the GP is lowest on the 10 deg tilt (0.99 against the table's 1.36) and ties with the table on the 5 deg tilt (1.45 each); at 5 deg spacing or wider no method gets below 1.6 deg on the tilted bumpers.
  - Curved bumper: every model with more than one unknown per antenna reaches 0.21 to 0.26 at any density, against 0.46 to 0.47 without calibration or with gain-phase at 0 deg.
  - Calibration SNR (tilt 5, 2 deg spacing): GP 1.50, 0.75, 0.61, 0.69 and table 1.32, 0.85, 0.83, 0.82 at 20, 30, 40, 50 dB; the table's 0.83 at 40 dB matches the density sweep.

### S10

Bumper calibration with every estimator.

- **Settings:** `estimators`: tilt 5 deg, 61 calibration angles (2 deg spacing), test angles every 1 deg; the angle FFT, IAA and SBL use the corrected data and the calibrated manifold, MUSIC and ESPRIT the corrected data only
- **Seed:** 2026
- **Output:** `reports/bumper/calibration_estimators.csv`
- **Result:**
  - RMS error over 20 noise draws; without calibration 2.60 to 2.98 deg for every estimator.
  - With the full matrix plus GP: angle FFT 0.42 (0.30 to 0.52), SBL 0.52, IAA 0.85; with the lookup table: SBL 0.42 (0.30 to 0.51), angle FFT 0.60, IAA 1.02; with the Fourier series: IAA 0.97, angle FFT 1.04, SBL 1.10.
  - S10 scores its own test angles (every 1 deg) and draws, so its numbers are compared with each other, not with S9's.
  - MUSIC and ESPRIT get the corrected data only (as implemented here, with forward-backward averaging and smoothing, they assume a uniform line), so the table and Fourier, which correct the manifold, leave them at 2.60 to 2.64; the full matrix, alone or under the GP, takes them to 2.43 to 2.54.

### S11

Run time per call.

- **Settings:** `studies/timing.m`: two sources, 20 dB, line arrays of 8, 16 and 32 antennas, 1 and 16 snapshots, 25 repeats, median; settings as in S1 to S4 (`L = 3M/4`, SBL learning the noise)
- **Seed:** 2026
- **Output:** `reports/runtime/runtime.csv`, `reports/figures/estimators_runtime.png`
- **Result:**
  - 8 antennas, one snapshot: ESPRIT 0.11 ms, MUSIC 0.68, angle FFT 0.78, maximum likelihood 1.5, IAA 3.3, SBL 10.4. 32 antennas: ESPRIT 0.26, MUSIC 1.18, angle FFT 1.27, IAA 7.7, SBL 12.1, maximum likelihood 14.9.
  - The angle FFT here is a search on a 0.25 deg grid with refinement of each peak (as for MUSIC), not a single FFT, so its time is that of the search; ESPRIT needs no search.
  - The 90th percentiles are 1.03 to 2.28 times the medians.
  - The timing is measured again whenever the estimator code or `configs/studies/estimators.json` changes, so these medians come from the latest such run, on the machine named in the table.

### S12

Partly calibrated array: an unknown phase on every transmitter block after the first, against its size (one target, RMSE; two targets 10 deg apart, probability of resolution) and against SNR with random offsets, next to the bound with the offsets known and unknown.

- **Settings:** `configs/studies/partcal.json` parts `bounds`, `offset` and `snr`: one snapshot, zero elevation, 2 x 4 line and 3 x 4 board layout; offset size 0 to 180 deg with a random sign per block, 20 dB; SNR 0 to 30 dB with offsets uniform per block; 300 trials per point; RARE and ESPRIT inside blocks with 3 receivers per shifted sub-array, forward-backward averaging on the 2 x 4 line only; full-array ESPRIT with `L = 6` on the azimuth line
- **Seed:** 2026
- **Output:** `reports/partcal/bounds.csv`, `offset.csv`, `snr.csv`, `reports/figures/partcal_offset.png`
- **Result:**
  - Bound: unknown offsets raise the one-target bound 2.05 times in standard deviation on the 2 x 4 line and 1.77 times on the 3 x 4 layout (the square roots of 42 / 10 and 47 / 15), but only 1.21 and 1.23 times for two targets 10 deg apart.
  - One target, 20 dB, over all offset sizes (angle FFT unless named): offset known 0.20 to 0.22 deg (2 x 4) and 0.19 to 0.22 (3 x 4), on the calibrated bound (0.22 and 0.21); offset ignored grows by about 1 deg per 15 deg of offset, to 11.9 deg at 180 deg on the 2 x 4 line, and jumps to 11.1 to 11.7 from 90 deg on (3 x 4); offset from the snapshot then the angle FFT 0.42 to 0.47 and 0.34 to 0.40, on the offset-unknown bound (0.44 to 0.45 and 0.36 to 0.37); RARE and ESPRIT inside blocks 0.47 to 0.53 and 0.38 to 0.44; offset from shared antennas (3 x 4) then ESPRIT 0.38 to 0.44.
  - Against SNR the same order holds from 10 dB on (2 x 4 at 10 dB: offset known 0.68, bound 0.69; from the snapshot 1.36, bound 1.41; RARE and ESPRIT inside blocks 1.56); at 0 dB every method is well above its bound.
  - Two targets 10 deg apart, 20 dB: offset-known ESPRIT 0.99 to 1.00 on both layouts; offset ignored (ESPRIT) falls from 1.00 with no offset to 0.36 to 0.37 at 90 deg and 0.01 to 0.09 from 105 deg; offset from the snapshot then ESPRIT 0.68 to 0.79 (2 x 4) and 0.71 to 0.80 (3 x 4) at every size, because the one-target estimate is pulled by the second target; 2 x 4: RARE 0.96 to 0.98, ESPRIT inside blocks 0.97 to 0.99; 3 x 4 (no forward-backward): ESPRIT inside blocks 0.85 to 0.93, RARE 0.36 to 0.45, offset from shared antennas then ESPRIT 0.99 to 1.00.
  - The angle FFT resolves 10 deg in at most 0.27 of trials even with the offset known.

### S13

The TDM motion phase as a block offset: one target against radial speed, and two targets in one range-Doppler cell whose speeds differ by one whole Doppler span (same Doppler bin, different wrap count, so a different offset per target) against equal speeds.

- **Settings:** parts `speed` and `wraps`: 77 GHz, 60 us chirps, 255 Doppler bins (as S5), 20 dB; speed 0 to 24 m/s in 2 m/s steps, 200 trials; two targets 10 deg apart at 2 m/s and at 2 m/s plus `2 v_max` (16.2 m/s more with 2 TX, 10.8 with 3 TX), 400 trials; every method starts from the measured-Doppler correction except "offset known" (true Doppler) and the wrap hypothesis test (S5); forward-backward averaging on for both layouts (motion phases grow linearly with the block index)
- **Seed:** 2026
- **Output:** `reports/partcal/speed.csv`, `wraps.csv`, `reports/figures/partcal_speed.png`
- **Result:**
  - One target: the measured-Doppler correction alone fails beyond `v_max` (angle FFT 11.9 to 12.2 deg with 2 TX, 13.9 to 14.4 with 3 TX); the wrap hypothesis test matches the true-Doppler correction at every speed (0.19 to 0.23 and 0.19 to 0.22 deg); offset from the snapshot 0.41 to 0.48 and 0.35 to 0.42; RARE and ESPRIT inside blocks 0.44 to 0.53 and 0.39 to 0.46.
  - For one target per cell the hypothesis test is the fix, and the robust estimators only cost some accuracy.
  - Two targets, equal speeds: measured-correction ESPRIT 1.00 on both layouts; with the hypothesis test, which keeps the hypothesis with the highest beam peak, 0.685 (0.64 to 0.73) on 2 TX and 1.00 on 3 TX; offset from the snapshot 0.70 and 0.78; RARE 0.98 and 0.92; ESPRIT inside blocks 0.985 and 0.98.
  - Speeds one span apart: every method that applies one correction to the snapshot resolves 0.00 to 0.06 (shared antennas 0.035); ESPRIT inside blocks 0.92 (0.89 to 0.94) with 2 TX and 0.99 (0.97 to 1.00) with 3 TX; RARE 0.86 and 0.99.

### S14

Probability of resolution and RMSE against the phase difference of two echoes at the array centre.

- **Settings:** `configs/studies/estimators.json` (`resolution_vs_phase`): 1 snapshot, 20 dB, two sources 8 deg apart, centre uniform in +-20 deg; phase difference of the two echoes at the array centre 0 to 180 deg in 15 deg steps, with one common phase uniform per trial; 300 trials per phase; deterministic bound; settings of the estimators as in S1 to S4
- **Seed:** 2026 + 95000 + the phase difference in deg
- **Output:** `reports/sim/resolution_vs_phase.csv`, `reports/figures/estimators_phase.png`
- **Result:**
  - The bound depends on the phase difference: 0.46 deg at 90 deg, 1.79 at 0 and 180 deg.
  - SBL resolves 0.91 (0 deg) to 1.00 of pairs at every phase. Its RMSE is 0.97 to 1.36 times the bound up to 165 deg; the three points below 1 (90, 105 and 135 deg) have the bound inside their intervals. At 180 deg it is biased: RMSE 3.00 deg, median 2.98, 1.67 times the bound.
  - ESPRIT resolves 0.79 at 0 deg and 0.86 at 180 deg, and its RMSE stays within 1.08 to 1.59 times the bound at every phase (1.98 deg at 180).
  - MUSIC resolves 0.36 at 0 deg (RMSE 25.3), at least 0.95 from 30 to 150 deg and 0.83 at 180. IAA resolves 0.30 at 0 deg (RMSE 30.3), at least 0.91 from 60 deg on, and is within 0.97 to 1.21 times the bound from 120 deg on (2.02 deg at 180).
  - The angle FFT resolves no pair except at 120 deg (0.017) and 135 deg (0.90), where the two lobes of its split beam lie within 4 deg of the sources; its RMSE there is 3.25 deg, and 13.5 to 18.0 deg up to 120 deg.
  - The unit test `sbl_stops_outside_an_opposite_phase_pair` keeps the noise-free case of the SBL bias: both estimates more than 1 deg outside a pair at +-4 deg, unchanged with 20 times more iterations, while ESPRIT is within 0.1 deg.

### S15

Maximum likelihood added to the estimator studies. Written before the run.

- **Why:** the comparison against the bound lacked the estimator that is known to reach it, and S14 shows a case (opposite phase) where SBL is biased for a reason that a joint search does not have.
- **Settings:** `mimo.doa.ml` joins S1 to S4, S11 and S14 as a sixth method on the same trials, seeds and settings. It is run last at every point, so the rows of the other five methods must not change. It has no setting tuned for accuracy: the start grid (32 angles per antenna) only has to be fine enough to find the highest maximum, and was fixed on scenes with other seeds before the run.
- **Not changed:** the evaluation of the recordings keeps the five methods fixed in advance (RD1 to RD6, E1).
- **To report whatever the outcome:** the SNR below which it is worse than SBL, its rate at 10 dB, and its run time.
- **Output:** the tables and figures of S2, S3, S4, S11 and S14 (S1 chooses settings that maximum likelihood does not have, so it has no row there)
- **Result:**
  - The rows of the other five methods did not change in any table.
  - One snapshot, 20 deg apart: 0.99 to 1.05 times the bound from 10 dB on (0.258 deg at 20 dB). At 5 dB it is level with SBL (1.61 against 1.49 deg, bound 1.37). At 0 dB it is worse in RMSE, 9.55 deg (7.83 to 11.21) against 7.24 (5.52 to 8.94), and at -5 dB 24.2 against 18.5: below the threshold the highest maximum can sit far from the truth.
  - 16 snapshots: 0.98 to 1.09 times the bound from 10 dB on. 64 snapshots, 10 dB: 0.0804 deg, bound 0.0806.
  - Resolution at 10 dB: 0.79 (0.74 to 0.83) at 8 deg against SBL 0.77; 0.147 at 4 deg against SBL 0.193, intervals overlapping. At 20 dB and 6 deg: 0.92 (0.88 to 0.94), RMSE 1.33 deg (1.18 to 1.50) against a bound of 1.34, ESPRIT 2.44 and SBL 2.97.
  - Coherent pair, 16 snapshots: 1.00 at 4 deg, 0.31 at 2 deg (ESPRIT 0.15, the other methods 0.00).
  - Phase difference, 8 deg apart: 0.97 to 1.10 times the bound at every phase. In opposite phase RMSE 1.93 deg (SBL 3.00, ESPRIT 1.98, bound 1.79) but probability of resolution 0.88 (0.84 to 0.91) against SBL 0.96 (0.94 to 0.98): SBL's two estimates are biased outwards by about 3 deg, which still counts as resolved under the 4 deg rule.
  - Run time: 1.5 ms on 8 antennas, 3.2 on 16, 14.9 on 32 (one snapshot).

### S16

Two targets in one cell, each with its own wrap count (`mimo.tdm.joint_wraps`). Written before the run.

- **Why:** S13 needs a different method for each case: one common correction resolves targets with equal speeds, only ESPRIT inside the blocks (half the aperture or less) resolves targets one Doppler span apart, and the wrap hypothesis test loses pairs on the 2 TX layout. The radar does not know which case it has.
- **Settings:** `configs/studies/partcal.json` (`wraps`, `wraps_vs_separation`): one snapshot, both layouts, equal speeds and speeds one span apart; S13 as before with the new method run last, and a new sweep over separations of 2 to 20 deg at 10 and 20 dB, 300 trials per point
- **Seed:** 2026 + 500000 + 1000 (layout - 1) + 10 (point - 1) + 2 for the sweep
- **Output:** `reports/partcal/wraps.csv`, `reports/partcal/wraps_vs_separation.csv`, `reports/figures/partcal_joint.png`
- **Limits known in advance:** the number of targets is given, both have the same SNR and zero elevation, and both share one measured Doppler.
- **Result:**
  - 10 deg apart, 20 dB, 400 trials: 1.00 (0.990 to 1.000) in all four cases. RMSE with equal speeds 0.71 deg (2 TX) and 0.63 (3 TX), with speeds one span apart 0.41 and 0.24; ESPRIT inside the blocks 1.22, 1.55, 2.25 and 1.03.
  - Speeds one span apart, 10 dB, 4 deg apart: 0.75 (0.70 to 0.80) on 2 TX and 0.96 (0.93 to 0.97) on 3 TX; ESPRIT inside the blocks 0.33 and 0.43, RARE 0.22 and 0.30. At 20 dB and 2 deg: 0.93 and 1.00, against 0.55 and 0.70.
  - Equal speeds, 20 dB, 6 deg apart: 0.88 (2 TX) and 0.92 (3 TX), against 0.84 and 0.85 for ESPRIT after the measured-Doppler correction alone. At 10 dB and 16 deg on 2 TX that plain correction is as good (0.997 against 0.990): when the speeds are known to be equal, the search over wraps is not needed.
  - Two targets one span apart are easier to tell apart than two with equal speeds (0.24 to 0.41 deg against 0.63 to 0.71): the different motion phases make their responses less alike, which is extra information once it is modelled.

## Recordings: evaluation fixed in advance

### Tuning days

The settings, criteria and outputs in the rows below were written before the recordings run of 2026-12-25 and are unchanged; only the results were filled in after it.

Days 2019-04-09 and 2019-04-30, 12 recordings, every third frame. Choices only; intervals resample whole recordings. The results come from `reports/real/`.

| ID | What | Settings | Output | Result | Decision |
| --- | --- | --- | --- | --- | --- |
| RD1 | Which transmitter geometry the recordings use | `studies/real_calibration.m`: residual phase between the two transmitter blocks for an assumed distance of 1 to 6 half wavelengths, receiver gains cancelled; pilots = label-matched detections with SNR at least 15 dB | `reports/real/tuning_checks.json`, `reports/figures/real_calibration.png` | four half wavelengths fit best: mean resultant length 0.83 (0.76 to 0.89); three 0.61 (0.54 to 0.68), five 0.61 (0.50 to 0.71) | the line layout `uw_2x4` is frozen (D4, D14); the fit shows whether the data support it |
| RD2 | TDM motion phase on the recordings | same study: circular regression of the TX2 block phase on the labelled radial speed of moving pilots, against the theoretical 0.19 rad per m/s | same files, `reports/real/tuning_motion_phase.csv` | slope 0.057 rad per m/s (0.039 to 0.104), neither zero nor the theoretical 0.194; mean resultant length 0.860, against 0.853 without a slope | frozen chain has no motion-phase correction (D13, D14) |
| RD3 | Calibration chain, leave one recording out | same study, angle FFT, every candidate chain of `mimo.real.chain_candidates`, simplest first (none, motion phase, TX kron RX gains, gains per channel, TX kron RX gains plus angle scale, motion phase plus gains), selection rule of `configs/frozen_choices.json` | `reports/real/tuning_selection.csv`, `frozen_chain.json` | the rule still picks TX kron RX gains: 1.227 deg (0.89 to 2.28) against 1.250 deg (0.99 to 2.13) without calibration, 1.586 deg (1.23 to 2.43) with the motion phase only and 1.226 deg (0.89 to 2.28) with gains per channel | TX kron RX gains, frozen (D14); the table shows whether the rule still picks it |
| RD4 | Error against label angle | same study, each chain refitted with the detection's recording left out | `reports/real/tuning_error_vs_angle.csv`, `reports/figures/real_spectra.png` | median signed error -0.36 to 0.48 deg within 20 deg of boresight, 3.6 deg at -50 to -40 and -2.4 deg at 30 to 40 | none (a description of the error over the field of view) |
| RD5 | Is the phase jump between virtual antennas 4 and 5, which my FMCW processing chain read as a transmitter offset, mostly receiver mismatch? Criteria fixed before the run: C1, the four TX2-minus-TX1 channel phase differences (one per receiver) span less than 0.15 rad on both day sets; C2, on the test days the receiver phases fitted on the tuning days at least halve the mean jump, and the interval of the reduction excludes zero | `studies/real_receiver_mismatch.m`: label-matched detections with SNR at least 20 dB, moving, label azimuth within +-40 deg; per-channel phases fitted against the label angles; jump = phase of antenna 5 against antenna 4 after removing the mean in-half phase step. The test days are read for this hardware check only, not to score or choose a chain | `reports/real/receiver_mismatch.csv`, `receiver_mismatch.json`, `reports/figures/real_receiver_mismatch.png` | supported. C1 holds: spans of 0.007 rad (tuning) and 0.053 rad (test). C2 holds: the jump falls from -0.667 to -0.158 rad, a reduction of 0.510 (0.504 to 0.514) rad | none (a hardware check; the hypothesis is supported only if both criteria hold) |
| RD6 | Example pairs for the README pictures (illustration only, no choice) | `studies/real_evaluate.m`: frozen chain, tuning-day detections with SNR at least 20 dB, two from different frames scaled to unit norm and added, as in E1; per separation the first pair drawn; for the hero at 10 deg the first pair drawn in which SBL and ESPRIT resolve and the angle FFT does not | `reports/real/demo_pairs.csv`, `demo_snapshots.csv` | nine pairs and the hero pair, the first one drawn at 10 deg (single pairs: no rate is read from them) | none |

**Note added in v1.0.1 on RD2, RD3 and RD5.** The rows above stay as they were written. Their reading has changed: they use the labelled angles as truth, and the results of RD2 and RD5 are close to what a full motion phase and a pure transmitter offset would give if the labels carried the radar's own uncorrected angle (`docs/01_theory.md`, section 1.16). RD2 does not show a weak motion phase, RD3 does not show that leaving it uncorrected is right, and RD5 does not show receiver mismatch, although its criteria hold.

**Note added in v1.0.1 on S4, S14 and E1.** The rule for "resolved" is lenient: an answer that puts its two angles a little to each side of a single peak can pass it. The share such an answer reaches was not computed, so a share alone is no proof of separation; the RMS error next to it is the stricter test.

The picture at the top of the README is not an experiment. `studies/real_scene.m` takes one frame of a tuning day (`configs/scene.json`: recording 2019_04_09_pms2000, frame 890), applies the frozen chain, and adds the angle FFT and SBL spectra of every moving cell at least 30 times stronger than the median cell. SBL learns the noise power for two targets, as in E1. I chose the frame by eye because two people walk side by side about 15 deg apart and the two methods differ clearly there, so no rate can be read from it.

### Test days: scored once by this code, with the frozen chain

Days 2019-05-09 and 2019-05-29, every third frame (frame number divisible by 3, fixed before the recordings run). An earlier version of this project already scored these days once, on 2026-12-08, with the same frozen choices, so this scoring is not a first look at them. Its numbers are not quoted in this version because the code that produced them is not in this repository. Two objects: measured snapshots of two separately labelled detections (SNR at least 20 dB, never from the same frame) scaled to equal power and added, label separation within 1 deg of the nominal value; resolved when two angles are each within half the separation of their label angles.

| ID | Chain | Output | Result (95 % interval over recordings) |
| --- | --- | --- | --- |
| E1 | TX kron RX gains (RD3), every estimator raw and calibrated, scored once | `reports/real/test_scores.csv`, `test_by_class.csv`, `two_objects.csv`, `test_error_quantiles.csv`, `test_scored.json`, `reports/figures/real_errors.png`, `real_two_objects.png` | 6,768 detections, nine recordings (2019_05_29_pcms005 has none). One object, median error: uncalibrated angle FFT 2.25 deg (1.82 to 2.96); all other combinations 2.20 to 2.49 deg, no clear gain. Two objects 10 deg apart (Wilson interval): SBL and ESPRIT calibrated 0.49 (0.39 to 0.59), uncalibrated angle FFT 0.07 (0.03 to 0.14) |
