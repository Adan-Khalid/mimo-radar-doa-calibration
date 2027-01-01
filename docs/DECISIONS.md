# Decisions

One entry per design decision: what was chosen, the alternatives, and why. Entries marked "set before the runs" were fixed before any study was run and are checked against the results below them. Evidence IDs (S1 to S13, RD1 to RD6, E1) refer to [EXPERIMENTS.md](EXPERIMENTS.md). The decisions that rest on the recordings quote `reports/real/`.

## D1. One tool, own implementations

Everything is written in MATLAB from the equations: the front end, every estimator, the bounds, the imperfection models, every calibration step, the bumper model, the statistics, and every table and figure (`src/+mimo`, `studies/`, `run_all.m`). Base MATLAB only, no toolbox, so each step can be explained and tested against closed forms (`tests/`). No third-party implementation serves as a reference (`docs/RESEARCH_LOG.md`, section 4.2).

## D2. Where the runs happen

All runs, quick and full, are made in MATLAB Online with 8 computation threads. The code is uploaded as one zip and unpacked into `tempdir`; the run downloads the recordings there itself, one at a time (D14); checkpoints go to MATLAB Drive, and `run_all('full')` resumes from them after a dropped session. Run times in `reports/runtime/` are therefore from that machine (its processor and thread count are in the table's `machine` column).

Full-wave electromagnetic simulation of the bumper was considered and not used: a method-of-moments model of an array behind a 3 mm slab needs far more memory than a laptop has, and its results could not be reproduced without commercial software (`docs/RESEARCH_LOG.md`, section 4.1). The bumper results come from the analytic model (D12).

## D3. Array model built from positions, with the MIMO structure kept (set before the runs)

Arrays are described by transmitter and receiver positions; the virtual array is every sum of a TX and an RX position, in transmitter-major order (the order the front end uses). Imperfections act on the physical antennas: receiver gain-phase errors and receiver coupling apply to the 4 receivers, transmitter ones to the transmitters, so the virtual-array error is a Kronecker product (`C_tx kron C_rx`, `G_tx kron G_rx`). This is how a MIMO radar's hardware errs, and it gives calibration fewer unknowns (on the 3 x 4 board, 4 + 3 - 1 complex gains instead of 12; on the recordings' 2 x 4 line, 4 + 2 - 1 = 5 instead of 8). An unstructured model with an independent error per virtual antenna is also run, because much of the literature uses it, so results can be compared both ways (S7).

An early check on two tuning-day recordings (`docs/RESEARCH_LOG.md`, section 7.1; scratch code, outputs not kept) suggested the structured model: the phase errors of the 8 virtual channels seemed to repeat by receiver in both transmitter halves. RD5 then tested it on all tuning days and on the test days: the transmitter offset is the same on every receiver to within 0.007 and 0.053 rad, as the structure requires.

## D4. Two layouts

- **2 TX x 4 RX (the recordings):** two transmitters four receiver spacings apart, 8 virtual antennas in one horizontal line at half a wavelength. Which two of the board's three transmitters these are is not documented (dataset issue #9). The 4-spacing line with no height step matches the board's TX1 and TX3 (an inference); the alternative, TX1 and TX2, would shift the second half by 2 spacings and raise it. Both geometries are fitted to strong single-object detections on the tuning days (RD1).
- **3 TX x 4 RX (the AWR1843 board):** receivers at 0 to 3, TX1 at 0, TX2 at 2 and raised by one spacing, TX3 at 4 (units of half a wavelength; TI user's guide SPRUIM4B, section 2.7), so TX1 and TX3 give an 8-element line and TX2 a raised row of 4. Positions and their source are in `configs/arrays.json`. Used in simulation for the motion-phase and partly calibrated studies; there are no recordings with this layout here.

## D5. Signal regimes (set before the runs)

- **Many snapshots** (Gaussian waveforms): RMSE against the number of snapshots, with the stochastic Cramer-Rao bound.
- **One snapshot** (constant-modulus waveforms): the automotive setting, where each detection gives one snapshot of the virtual array after the range and Doppler FFTs. Subspace methods then need forward-backward averaging and spatial smoothing; IAA and SBL work on the single snapshot directly. Bound: the deterministic Cramer-Rao bound.

The recordings are single-snapshot by construction (D14).

## D6. Estimators

| Method | Role | Settings |
| --- | --- | --- |
| Bartlett beamformer (angle FFT) | baseline; what my [FMCW processing chain](https://github.com/Adan-Khalid/fmcw-radar-pipeline) uses | 0.25 deg grid, each peak refined on the spectrum |
| MUSIC | subspace method | forward-backward averaging, spatial smoothing with subarray length `L`, known source count |
| ESPRIT | subspace method without a grid | total least squares on the same smoothed covariance |
| IAA | single-snapshot adaptive method | 0.25 deg grid, at most 30 iterations, tolerance `1e-4` |
| Sparse Bayesian learning | the sparse-recovery method (D7) | 0.5 deg grid, off-grid refinement, tolerance `1e-4` or 100 iterations, noise power learned |
| Maximum likelihood | the method that should reach the bound; added after the first five (S15) | one or two sources, every pair on a grid of 32 angles per antenna, then Gauss-Newton refinement |

All spectral methods share one peak finder (local maxima, then the method's own spectrum maximised within one grid step), so differences come from the method, not the peak picking.

- **Grids.** 0.25 deg for the angle FFT, MUSIC and IAA; 0.5 deg for SBL, because on a finer grid neighbouring columns are nearly identical and the fixed-point update needs many more iterations, while the off-grid refinement recovers the precision.
- **Subarray length 6 of 8 for MUSIC and ESPRIT** (`configs/studies/estimators.json`, `configs/frozen_choices.json`). Evidence (S1, one snapshot, 20 dB): at 8 deg separation `L = 6` gives the lowest RMSE of both methods (ESPRIT 1.05 deg, MUSIC 8.8); at 6 deg the interval of `L = 6` overlaps that of the lowest value of each method (ESPRIT `L = 5`, MUSIC `L = 7`), and `L = 6` has the highest or joint-highest probability of resolution of both methods (ESPRIT 0.84, MUSIC 0.715). MUSIC's RMSE here is driven by a few trials far off: its median error is 1.03 and 0.67 deg.
- **SBL learns the noise power.** The intervals of known and learned noise overlap at both separations in S1 (8 deg: 1.11 and 1.14 deg), and learning it means no method gets information the others lack; on the recordings the noise estimate of a detection is not reliable enough to fix it.
- **Random angle offset per trial.** In the accuracy studies the source angles get one random common offset per trial (uniform in +-2 deg): a grid method scored on angles that sit on its grid looks better than it is.

## D7. Which sparse method (set before the runs)

Sparse Bayesian learning (Wipf and Rao 2004 and 2007; for direction finding with a learned noise variance, Gerstoft et al. 2016), because it works on a single snapshot, handles fully coherent sources, and has no regularisation weight to tune: the weight in l1-SVD or LASSO must follow the noise level, which differs between detections, and orthogonal matching pursuit needs the source count or a stopping threshold and resolves close sources poorly. The l2,1 mixed-norm family, in particular its compact reformulation SPARROW (Steffens, Pesavento, Pfetsch 2018), is the recorded alternative and ties the sparse part to the partly calibrated array work (D17). A first quick SBL in the scratch checks resolved close sources poorly (`docs/RESEARCH_LOG.md`, section 7.3), so its noise handling and iteration count were settled and tested before any comparison.

## D8. Metrics and intervals (set before the runs)

- **Accuracy:** RMSE in degrees against SNR, snapshots and separation, next to the Cramer-Rao bound (deterministic for one snapshot, stochastic for several). Intervals: bootstrap over Monte Carlo trials. Median errors are reported too, because a few outliers can dominate an RMSE.
- **Resolution:** two sources are resolved when the method returns two angles and each lies within half the separation of its true angle. Reported as a probability with a Wilson interval, the metric used in the partly calibrated and high-resolution array literature (Schenck, Mestre, Pesavento 2022), next to RMSE rather than instead of it. One definition for every method. Added in v1.0.1: the rule needs a reference level, the share reached by one peak reported as two angles; it was not computed for v1.0.0.
- **Run time:** median time per call on line arrays of 8, 16 and 32 antennas with 1 and 16 snapshots, one call at a time, 25 repeats (S11).
- **Recordings:** absolute angle error against the labelled angle, median and 90th percentile, 95 % intervals from resampling whole recordings; the uncalibrated angle FFT is the baseline in every table.

## D9. Monte Carlo design

Fixed seeds per study (`seed` in `configs/studies/*.json`), one random substream per trial, so the results do not depend on the order or the number of workers. Trial counts follow the statistics rows of the design table (`reports/design/design_table.csv`): 193 trials give an RMSE interval of about +-10 %, 267 a probability interval of about +-0.06. As run: 200 to 300 trials per point for the estimators, 150 per speed for the motion phase, 100 per point for imperfections and pilot calibration (each trial a new random array, and 20 test targets per trial, so 2,000 test targets per point), 200 to 400 for the partly calibrated array. Every simulation table reports 95 % intervals: on RMSE and probabilities for the estimators, imperfections and partly calibrated arrays; on the 90th percentile for the motion phase and pilot calibration (resampling whole trials); on the RMS for the bumper calibration, whose every point is repeated over 20 noise draws (resampling whole draws).

## D10. Imperfection models (set before the runs)

- **Gain-phase:** gain error in dB and phase error in degrees, drawn per physical antenna with a set spread.
- **Mutual coupling:** banded symmetric Toeplitz matrix with diagonal 1 and complex coefficients for the first one or two neighbours, applied to the receive and transmit arrays (D3).
- **Position errors:** independent shifts of each physical antenna along the array, in half wavelengths.

Each is swept on its own (S6), then combined in the pilot calibration study (S7).

## D11. Calibration methods

Set before the runs:
- **Gain and phase from pilot sources:** sources at known angles, least squares per virtual channel (unstructured) or per physical antenna (structured, TX and RX gains, D3). Separate TX and RX least-squares calibration on a commercial automotive radar is prior work (Petrov and Yarovoy 2022); here both versions are compared on the same data, against the number of pilots and their SNR.
- **Boresight-only calibration:** a single pilot straight ahead, as in the boresight-only channel calibration of TI's radome guide SWRA705 (it moves the error curve to zero at boresight without flattening it). A baseline for the bumper study.
- **Coupling:** with pilots at several known angles, the physical gains and Toeplitz coupling coefficients are fitted by nonlinear least squares and removed by inverting the estimated matrix.
- **Angle-dependent calibration (bumper):** a global calibration matrix cannot fully remove an error that changes with angle. Ways to carry measurements at calibration angles over to new angles are compared on held-out angles, against the number of calibration angles: one global matrix; interpolation of the measured responses across angle (a lookup table, and a Fourier-series description of the measured response, the EADF idea of Landmann and Del Galdo 2004); and a learned model of what the global matrix leaves over (Gaussian-process regression of the residual against angle; a Gaussian-process correction behind a bumper has precedent in Suzuki et al. 2017). Rule: the learned model is kept only if it beats the best interpolation baseline (the lookup table) on held-out angles; if it does not, that is the result.

As built:
- A pilot-free coupling estimate was dropped: on a 4-element receive array, banded coupling leaves at most two middle antennas with a clean steering vector, and the method needs many snapshots of several sources, which neither single-snapshot pilots nor the recordings provide.
- Fourier series: the order is the highest the calibration angles support, `(P - 1) / 2` capped at 60, with a small ridge. Choosing the order by leave-one-out is kept only as a reported variant (`fourier_loo`), because near the ends of the sector the leverage of high orders approaches 1 and the rule often picks order 0 (`docs/LEARNING.md`, section 14).
- Gaussian-process residual: RBF kernel, length scale from 0.5 to 60 deg and noise ratio chosen by the marginal likelihood on a grid.
- Every calibrated manifold is scaled to the norm of an ideal steering vector, because the angle FFT divides by the norm to the fourth power and would otherwise favour angles of low modelled gain.
- Scoring uses only test angles that are not calibration angles.

## D12. Bumper model (set before the runs)

Analytic, with published inputs where they exist:

- **Slab:** transfer-matrix transmission and reflection of a multilayer dielectric slab (plastic plus paint layers) against incidence angle and polarisation, with material values from published measurements (`docs/RESEARCH_LOG.md`, section 3.2): polypropylene with relative permittivity about 2.2 to 3.3 and loss tangent up to about 0.01, a clear coat of 25 to 30 um, and a metallic-flake base coat of 10 to 25 um with a much higher permittivity. A sweep over the published permittivity range shows how much the conclusions depend on it (S8).
- **Geometry:** a bumper about 11 mm in front of the array (10 to 12 mm in published set-ups), tilted and optionally curved; each antenna's ray crosses the bumper at its own point and local angle (the ray picture with the local flat-slab coefficient, the classic radome method of Burks, Graf and Fahey 1982). No published tilt value for a real bumper was found, so tilt is a swept parameter, not a claim about any car.
- **Bounce:** the wave reflected by the array face and then by the bumper's inner face returns from a shifted angle (a slab tilted by `alpha` sends it back from `theta + 2 alpha`); first and second round trips are kept.
- **Two way:** the radar's wave crosses the bumper going out and its echo coming back, so the virtual array's response is the transmitters' one-way response kron the receivers'.
- **Assumed and swept:** the array face reflection coefficient has no published value; it is assumed (-0.6) and swept (-0.3, -0.6, -0.9).

Tests before any claim (`tests/TestBumper.m`): a lossless slab conserves energy; a lossy slab absorbs; a half-wave-thick lossless slab transmits fully at normal incidence; a slab of air has unit insertion transmission; one pass through a 2.92 mm sheet with relative permittivity 2.47 at 76.5 GHz is about -153 degrees, a value published with a measured polypropylene sheet; a flat bumper parallel to the array keeps the phase differences across the array, and a flat bumper without bounces causes no angle error at any tilt. An early scratch check showed angle errors once the bumper was tilted (`docs/RESEARCH_LOG.md`, section 7.2), which is why tilt and curvature are part of the model.

Stated plainly with every result: this is simulation of a simplified model, not a measured bumper.

## D13. TDM motion phase

**Simulation:** the motion phase of each later transmitter, its correction from the measured Doppler, and the failure when the speed wraps (for 2 transmitters an odd wrap leaves a pi error on half the array; for 3 a `2 pi / 3` step pattern), with the wrap hypothesis test as the fix (S5).

**Recordings (set before the runs):** my FMCW processing chain reported that the textbook correction makes measured angles worse, and read a phase step of about -0.67 rad between the TX1 and TX2 halves as a fixed transmitter offset (its outputs are not part of this repository). An early check (`docs/RESEARCH_LOG.md`, section 7.1; scratch code, outputs not kept) suggested a much weaker phase-against-speed slope than theory predicts and a small step between the halves once the receiver pattern was removed. These are hypotheses, not results. That led to two checks on the tuning days: the residual phase of the TX2 block is fitted against the labelled radial speed (RD2; a slope near the theoretical value of about 0.19 rad per m/s means the motion phase is present, a slope near zero means it is not), and a receiver-mismatch test with criteria fixed before it runs (RD5). The frozen chain applies no motion-phase correction (D14); whether the tuning-day evidence still supports that is reported with RD2 and RD3.

**What the run showed:** the slope is 0.057 rad per m/s (0.039 to 0.104), far below 0.194 but not zero, and correcting the theoretical phase raises the median error (1.59 against 1.25 deg, intervals overlapping). Not correcting it is the better of the two options tested; why most of the phase is missing is open. The -0.67 rad step is mostly receiver mismatch (RD5, both criteria met).

**Corrected in v1.0.1:** both readings assumed labels that are independent of the radar. That assumption does not hold up: a full motion phase, and a pure transmitter offset, would give similar numbers if the labels carry the radar's own uncorrected angle (`docs/01_theory.md`, section 1.16). The slope says nothing against theory, the cause of the -0.67 rad step is open, and "the better of the two options" only means closer to the labels. The frozen chain and its scores stay as they were run. The next step is to measure the phase from the angle seen inside each transmitter block, without labels, and to correct it.

## D14. Recordings: front end, split and frozen chain

- **Front end in this repo** (`src/+mimo/+frontend`, `configs/frontend.json`): the final settings of my FMCW processing chain (Hann windows, OS-CFAR at `1e-4` on the sum over 8 channels, peak grouping, class gates, strongest moving point per labelled object, no static removal, no motion-phase correction). Tests run it on synthetic frames with known targets (`tests/TestFrontend.m`).
- **One recording at a time:** a MATLAB Online session ends when its files grow to the size of the archive (15.8 GB), so the archive is never stored. A zip file lists its members at its end. The run downloads that list first and then, per recording, only the bytes that hold its radar frames and labels (`mimo.frontend.zip_directory`, `fetch_member`), 10.3 GB instead of 15.8 GB in all. Each recording is processed and deleted, and one cache file per recording lets an interrupted run continue. The merged snapshot file (`data/export/mimo_snapshots.mat`) is published with the release (D16).
- **Split by recording day:** tuning days 2019-04-09 and 2019-04-30 for every calibration estimate and every choice; test days 2019-05-09 and 2019-05-29, scored once by this code with the frozen chain on every third frame (frame number divisible by 3). Recordings with no matched detection on the scored frames are listed in `reports/real/test_scored.json`.
- **Frozen chain:** transmit kron receive gains, no motion-phase correction, no angle scale, pilots = label-matched detections with an SNR of at least 15 dB (`configs/frozen_choices.json`). These choices were made on the tuning days by an earlier version of this project, which then scored the test days with them once ([EXPERIMENTS.md](EXPERIMENTS.md#test-days-scored-once-by-this-code-with-the-frozen-chain)); this version keeps them unchanged and does not choose again. `studies/real_calibration.m` fits only the gain values to all tuning-day pilots, reruns the leave-one-recording-out comparison of the candidate chains for the record (RD3), and states whether the selection rule (lowest pooled median error; a more complex chain must beat every simpler one by more than 0.02 deg) still picks the frozen chain. If it does not, the frozen chain stays and the difference is reported. In the run it did, by 0.023 deg over no calibration.
- **Scoring once:** `studies/real_evaluate.m` checks the hash of the frozen chain and of the front-end settings, scores the test days, and writes `reports/real/test_scored.json`, which stops any second scoring.
- **Baseline:** the uncalibrated angle FFT, as in my FMCW processing chain.
- **Angle scale candidate:** an error that grows towards the sides of the field of view cannot be removed by channel gains (`docs/LEARNING.md`, section 16), so one scale factor on `sin(theta)` is among the candidate chains of RD3. It is not part of the frozen chain.

## D15. Two objects on the recordings (set before the runs)

Detections almost always hold one object per range-Doppler cell. Two-object cases are built by adding the measured snapshots of two separately labelled detections (SNR at least 20 dB, never from the same frame), each scaled to unit norm so the two objects have equal power, with label separations within 1 deg of each chosen separation. The array is linear, so the sum carries the real array's imperfections; the noise power doubles, which is stated with the results (E1).

## D16. Public file of derived snapshots

The label-matched snapshot file written by the front end (a `.mat` file, small next to the archive) is attached to the v1.0.0 release as `mimo_snapshots.mat` (4,682,967 bytes, SHA-256 `5017c6e0a90c8d6ab74b996e50b5354f39b527dc31fe17aae27b78e456e3dd66`), so the results on the recordings can be checked without the 15.8 GB archive. The dataset's CC BY 4.0 licence allows sharing adapted material with attribution (`docs/DATA_CARD.md`).

## D17. The TDM virtual array as a partly calibrated array

Each transmitter's block of the virtual array is a copy of the receive array: well calibrated inside the block, but the blocks can carry an unknown phase offset between them (a transmitter's hardware phase, or the motion phase left after a wrong Doppler correction, D13). That is the partly calibrated array setting (Pesavento, Gershman, Wong 2002: RARE; later blind offset estimation and the l2,1 formulation). Two ways to handle it are compared in simulation:

- **Calibrate the offset**, then use any estimator on the full array: offsets known (as with pilots, D11), estimated from the snapshot by maximum likelihood for one target, or, on the 3 x 4 layout, read from the antennas the blocks share.
- **Be robust to it:** estimators that need only the calibration inside each block, RARE and ESPRIT with the shift taken inside each block, using smoothing with the same shift in every block; forward-backward averaging only where it keeps the block phases (two blocks, or phases linear in the block index).

Bound: the deterministic Cramer-Rao bound with the offsets as extra unknown parameters, next to the fully calibrated bound, to show what robustness costs. On the 2 x 4 line the blocks share no position, so identifiability was settled first: one block alone fixes the angle, so the offset is identifiable, and the bound with unknown offsets is finite for one and two targets (`tests/TestBounds.m`).

What the runs show (S12, S13; one snapshot, 20 dB):

- The price of robustness is the aperture between the blocks. For one target the bound grows 2.05 times in standard deviation on the 2 x 4 line and 1.77 times on the 3 x 4 layout, but only 1.21 and 1.23 times for two targets 10 deg apart. RARE and ESPRIT inside blocks reach 0.47 to 0.53 deg on the 2 x 4 line against an offset-unknown bound of 0.44 to 0.45 deg; with the offset known the angle FFT reaches 0.20 to 0.22 deg, on the calibrated bound.
- An offset estimated from the same snapshot does not beat robustness by much for one target: it lands on the offset-unknown bound (0.42 to 0.47 deg on the 2 x 4 line), as the maths says it must (`docs/LEARNING.md`, section 15). Only outside information recovers the calibrated accuracy: pilots for a hardware offset, or, for the motion phase, the wrap hypothesis test, which matches the true-Doppler correction at every speed (0.19 to 0.23 deg on the 2 x 4 line, S13).
- With two targets 10 deg apart and a common offset, the one-target offset estimate drops the probability of resolution to 0.68 to 0.80, while ESPRIT inside blocks keeps 0.97 to 0.99 on the 2 x 4 line, and the shared antennas of the 3 x 4 layout give 0.99 to 1.00.
- When the two targets in a cell carry different offsets (speeds one Doppler span apart), every single correction of the snapshot fails (0.00 to 0.06) and only the estimators that need no offset resolve them: ESPRIT inside blocks 0.92 with 2 TX and 0.99 with 3 TX. With equal speeds on 2 TX, the wrap hypothesis test lowers ESPRIT's resolution from 1.00 to 0.685.

The case left open by S13 was the radar that does not know whether two objects in a cell share a speed: each case needed a different method. The joint search over both angles and both wrap counts (`mimo.tdm.joint_wraps`, S16) covers both: 1.00 with equal speeds and with speeds one span apart, on both layouts, 10 deg apart at 20 dB. It uses the whole aperture, because the motion phase is not an arbitrary offset: it takes only as many values as there are transmitters.

Reading for a TDM-MIMO radar: calibrate the hardware offset once with pilots, use the wrap hypothesis test for one object per cell and the joint search for two. ESPRIT inside the blocks stays the choice when the phase between blocks can take any value. Simulation only, zero elevation (on the 3 x 4 layout an elevation adds a phase to the raised TX2 block that looks like an offset).

## D18. Chosen estimator and calibration, by situation

Rows that rest on simulation are filled in from the committed tables. Rows for the recordings rest on the one-time scoring of the test days (E1).

| Situation | Choice | Evidence | Runner-up and why not |
| --- | --- | --- | --- |
| One object per cell, the recordings (one snapshot) | angle FFT | E1: every method, calibrated or not, has a median error of 2.20 to 2.49 deg against the labels, with overlapping intervals | none on this evidence: the labels cannot rank the methods for one object (D13) |
| Two objects 6 to 20 deg apart, the recordings (one snapshot) | SBL or ESPRIT, calibrated | E1: at 10 deg both place their angles within half the separation in 0.49 of pairs, the uncalibrated angle FFT in 0.07; the level of a rule that separates nothing is not measured | IAA and MUSIC: 0.42 and 0.38, inside the same intervals. Maximum likelihood was not scored (added after the evaluation was fixed) |
| Calibration of the recordings | the frozen chain (D14) for two objects; not needed for one | RD3, E1: no measurable effect on one object; for pairs it raises the share separated in 27 of 36 cases, by at most 0.15 | gains per channel: the same median error on the tuning days (1.226 against 1.227 deg) with more unknowns |
| Two objects closer than the beamwidth, one snapshot, 10 dB or more (simulation) | maximum likelihood | S15: on the bound at 20 dB and 6 deg (1.33 deg, bound 1.34) where ESPRIT has 2.44 and SBL 2.97; 0.79 resolved at 10 dB and 8 deg (SBL 0.77, ESPRIT 0.66), but with an RMSE of 6.70 deg against a bound of 2.75 (SBL 5.09); 1.5 ms per call on 8 antennas | SBL: level at 10 dB, better at 0 dB (7.24 against 9.55 deg), but biased in opposite phase (3.00 against 1.93 deg) and slower (10.4 ms). ESPRIT: fastest (0.11 ms), the choice when time matters, with large arrays or with more than two targets |
| Coherent sources with several snapshots | maximum likelihood, or MUSIC or ESPRIT with forward-backward smoothing, `L = 6` | S4: all three resolve 4 deg (1.00, 0.995 and 0.995); SBL needs 6 deg, IAA 8, the angle FFT 12 | SBL: resolves from 6 deg and costs far more per call |
| Gain-phase and coupling errors, pilots available | gain-phase plus coupling, TX kron RX, from at least 3 pilots | S7: 90th percentile 0.40 to 0.43 deg from 3 pilots at 30 dB, against 0.51 to 0.61 for gains only and 3.1 to 3.8 without calibration | Per-antenna gains: the safe choice when the TX kron RX structure is in doubt (better under an unstructured truth, S7). Full matrix: fails when the number of pilots is close to the number of antennas plus one (8 pilots: 24.5 deg) |
| Unknown phase between transmitter blocks (hardware, or motion phase of a wrapped speed) | pilots for the hardware phase; wrap hypothesis test for one object per cell, joint search over angles and wraps for two; ESPRIT inside blocks where the phase can take any value | S12, S13, S16 (simulation) | Offset estimated from the snapshot: on the offset-unknown bound for one target, but 0.68 to 0.80 for two targets |
| Bumper, error changing with angle | calibration angles 2 deg apart or closer; at 2 deg the full matrix plus GP residual, from 1.5 deg the lookup table (simpler, and as good or better there) | S9, 20 noise draws: at 2 deg spacing the GP residual reaches 0.62 and 0.27 deg RMS on the 5 and 10 deg tilts, the table 0.83 and 0.52; at 1.5 deg the table 0.39 and 0.091, the GP residual 0.33 and 0.110; at 5 deg spacing or wider no method gets below 1.6 deg; the global matrix (from 17 calibration angles on) and boresight-only calibration stay at 2.5 to 3.9 deg. S10: the angle FFT with the GP residual and SBL with the table 0.42 | By the rule in D11 a learned model is kept only where it beats the table: the GP residual does at 2 deg spacing on both tilts and at 3 to 3.75 deg on the 10 deg tilt; at 1 to 1.5 deg on the 10 deg tilt the table is lower; elsewhere the intervals overlap or the order changes |
| TDM-MIMO motion phase (simulation) | correction from the measured Doppler with the wrap hypothesis test | S5: 90th percentile 0.27 to 0.41 deg at every speed to 24 m/s on both layouts, the right wrap in every trial | Measured Doppler alone: fails once the speed wraps (13 to 18 deg) |

What the simulation rows do not show: the bumper results come from an analytic model with an assumed tilt and face reflection, not from a measured bumper; the partly calibrated results assume zero elevation.
