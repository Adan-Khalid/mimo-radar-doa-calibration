# MIMO radar direction finding and calibration

**Six direction-finding methods (angle FFT, MUSIC, ESPRIT, IAA, SBL, maximum likelihood) for an 8-antenna, 77 GHz car radar, written from the equations in MATLAB and measured against the Cramer-Rao bound, with the corrections a real radar needs for moving targets, channel errors and a bumper.**

In simulation, with one snapshot at 20 dB, maximum likelihood finds two targets 6° apart with an RMS error of 1.33°, at the Cramer-Rao bound (1.34°); the classic angle FFT, the baseline, is off by 13.7° (median 6.0°), because its second peak is often a sidelobe. On recorded road scenes I add two measured detections labelled 10° apart: SBL and ESPRIT place both angles within half that distance of the labels in 49 % of pairs, the angle FFT in 7 %. How much of that share is real separation is not settled yet ([limitations](#limitations-and-next-steps)).

![MATLAB R2026b](https://img.shields.io/badge/MATLAB-R2026b-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml/badge.svg)](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml)

<p align="center">
  <img src="assets/hero.png" alt="One recorded moment in three panels: a camera picture of two people walking side by side, the angle FFT map with one long arc that has a peak near each person, and the SBL map with a separate spot for each person" width="900">
</p>
<p align="center"><em>One radar frame from the recordings: two people walking about 15° apart, seen from above with the angle FFT and with SBL, both after the same calibration. Both methods find the two people: the angle FFT has a peak near each, inside one long arc, and SBL draws two spots. I picked this moment, on a tuning day, because it shows how the two pictures differ; it is no rate. Recording: <a href="https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection">Gao et al.</a>, CC BY 4.0, cropped, faces blurred.</em></p>

**Scope.** Most results are from simulation, where the truth is known. The recorded part uses public raw data of the same kind of radar: calibration is fitted on two recording days, and two other days are scored once by this code, under settings and criteria fixed before the run (an earlier version of this project had already scored those days once: see [Limitations](#limitations-and-next-steps)). Maximum likelihood was added after that evaluation was fixed, so it has simulation results only.

## Results at a glance

| Problem | Metric | Baseline | This project | Source |
| --- | --- | --- | --- | --- |
| Simulation: two targets 8° apart, one snapshot, 10 dB | Share of trials with both estimates within half the separation; RMS error | Angle FFT 0.03; 20.5° | Maximum likelihood 0.79; 6.70° (SBL 0.77; 5.09°). Large errors remain: the bound is 2.75° | `reports/sim/resolution.csv` |
| Recordings: two measured detections 10° apart, added (100 pairs) | Share of pairs with both estimates within half the separation of the labels | Angle FFT, uncalibrated 0.07 (0.03 to 0.14) | **SBL and ESPRIT, calibrated, 0.49 (0.39 to 0.59)** | `reports/real/two_objects.csv` |
| Recordings: one object, 6,768 detections of 9 test recordings | Median difference from the dataset's labels, which are not an independent angle reference ([why](#on-recorded-road-scenes)) | Angle FFT, uncalibrated 2.25° (1.82 to 2.96) | 2.24° to 2.46° for the five methods after calibration; not a measure of accuracy | `reports/real/test_scores.csv` |
| Simulation: moving target, 2 transmitters taking turns, 0 to 24 m/s | Worst 90th percentile angle error | Measured Doppler alone 14.6° | **0.41°** with the wrap hypothesis test | `reports/tdm/tdm_vs_speed.csv` |
| Simulation: bumper tilted 5°, calibration angles 2° apart, 20 noise draws | RMS error on held-out angles | No calibration 2.69° | **0.62°** with a full matrix plus GP residual (lookup table 0.83°) | `reports/bumper/calibration.csv` |

## The problem

A car radar must tell where each object is, not only how far away it is and how fast it moves. A MIMO radar with 2 transmitters and 4 receivers builds a virtual line of 8 antennas, and the classic angle FFT on that line separates two targets only when they are about 14.5° apart or more (asin(2/8) at broadside): two cars side by side far ahead look like one. High-resolution estimators can separate them, but only when the array model is right, and in a car it is not. The transmitters take turns while the targets move, the channels differ in gain and phase and leak into each other, and the bumper in front of the antennas changes the phase differently at each angle.

This repository measures, with known truth, how much each of these effects costs and which correction recovers it. The radar parameters follow a public 77 GHz automotive dataset, and its recordings show how much of this carries over to the road.

## Approach

```mermaid
flowchart LR
    CFG["configs/*.json<br/>radar, arrays, studies"] --> SIG["+array, +signal<br/>virtual array, snapshots"]
    SIG --> ERR["Model errors<br/>+tdm motion phase<br/>+impair gain, phase, coupling<br/>+bumper slab model"]
    ERR --> COR["Corrections<br/>Doppler and wrap test, pilot calibration,<br/>angle-dependent calibration, +partcal"]
    SIG --> DOA
    ERR --> DOA
    COR --> DOA["+doa<br/>angle FFT, MUSIC, ESPRIT,<br/>IAA, SBL, maximum likelihood"]
    DOA --> EV["+eval, +bounds<br/>RMSE, resolution, Cramer-Rao bound,<br/>95 % intervals"]
    EV --> REP["+report<br/>tables and figures in reports/"]
    REC[("Recordings<br/>two tuning days,<br/>two test days")] --> FE["+frontend<br/>range-Doppler FFT, OS-CFAR,<br/>label matching"]
    FE --> COR
```

Each box is one subpackage of `src/+mimo`. Snapshots come from the positions of the real antennas, so the transmit-receive structure of the virtual array is kept. On that model I add the errors a car radar has. The motion phase comes from transmitters taking turns. Gain, phase, coupling and position errors come from the hardware. A dielectric slab model stands in for the bumper, with bounces between the slab and the array face. Each error is then corrected or worked around:

- the measured Doppler plus a test of the possible wrap counts, for the motion phase (a known approach: the dataset authors' code and earlier papers compensate this phase, see [docs/RESEARCH_LOG.md](docs/RESEARCH_LOG.md), sections 2.5 and 6);
- gain-phase and coupling models fitted to pilot targets, for the hardware errors;
- a lookup table, a Fourier series or a full matrix with a Gaussian-process (GP) residual, fitted over calibration angles, for the bumper;
- ESPRIT inside the transmitter blocks and RARE (the rank reduction estimator), which need no phase between blocks;
- maximum likelihood over the angle and the wrap count of each target, for two targets that share a range-Doppler cell but not a speed.

The six estimators are compared against the Cramer-Rao bound with 95 % intervals, and every study uses fixed seeds. Every estimator and calibration is written in base MATLAB; the maths, the design choices and the alternatives I rejected are in [docs/LEARNING.md](docs/LEARNING.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

The documentation follows the engineering order of the work:

1. [Theory](docs/01_theory.md): virtual arrays, estimators, bounds, errors and calibration.
2. [Design calculations](docs/02_design.md) from the problem statement ([design/design_calculations.m](design/design_calculations.m)).
3. [Block diagram](docs/03_block_diagram.md), which is also the code layout.
4. [Implementation](docs/04_implementation.md): conventions and numerical routes in base MATLAB.
5. [Verification](docs/05_verification.md): unit tests against known truth and the design predictions checked by simulation.
6. [Results](docs/06_results.md): every study with its figures and numbers.

## Results

<p align="center"><img src="reports/figures/estimators_rmse_vs_snr.png" alt="RMSE against SNR for six estimators and the Cramer-Rao bound, with 1 and 16 snapshots" width="800"></p>
<p align="center"><em>Two targets 20° apart. From 10 dB on, maximum likelihood lies on the Cramer-Rao bound with a single snapshot and the other high-resolution methods stay close to it; the angle FFT levels off, biased by the other target's sidelobe.</em></p>

<p align="center"><img src="reports/figures/estimators_resolution.png" alt="Probability of resolving two sources against their separation for six estimators, at 10 and 20 dB with one snapshot and for a coherent pair" width="800"></p>
<p align="center"><em>At its own resolution limit (dashed line) the angle FFT separates about half the pairs; maximum likelihood, SBL and ESPRIT separate most pairs 8° apart from a single snapshot at 10 dB, with some large errors (RMS error of maximum likelihood 6.70°, bound 2.75°).</em></p>

<p align="center"><img src="reports/figures/estimators_phase.png" alt="Probability of resolution and RMSE of six estimators against the phase difference of two echoes 8 degrees apart, with the Cramer-Rao bound" width="800"></p>
<p align="center"><em>Two targets 8° apart, one snapshot, 20 dB, against the phase difference of their echoes at the array centre. Maximum likelihood stays within 10 % of the bound at every phase. SBL resolves at least 91 % of pairs everywhere, but in opposite phase it is biased by about 3° (RMSE 3.00° against 1.93° for maximum likelihood, bound 1.79°). The angle FFT's spike at 135° is two lobes of a split beam that happen to fall within 4° of the targets.</em></p>

<p align="center"><img src="reports/figures/tdm_motion_phase.png" alt="90th percentile angle error against radial speed for no correction, measured Doppler and the wrap hypothesis test, on two layouts" width="720"></p>
<p align="center"><em>The measured Doppler corrects the motion phase until the speed wraps; testing the wrap counts keeps the error flat to 24 m/s.</em></p>

<p align="center"><img src="reports/figures/partcal_joint.png" alt="Probability of resolving two targets in one range-Doppler cell against their separation, for equal speeds and speeds one Doppler span apart, at 10 and 20 dB, for five methods" width="760"></p>
<p align="center"><em>Two targets in one range-Doppler cell, 2 transmitters. When their speeds differ by one Doppler span (right), a single motion correction cannot fit both; giving each target its own wrap count resolves them, and also works when the speeds are equal (left), though less well for close pairs.</em></p>

<p align="center"><img src="reports/figures/bumper_calibration.png" alt="RMS angle error on held-out angles against calibration angle spacing for six calibration methods and three bumper models" width="800"></p>
<p align="center"><em>Behind a tilted bumper, one calibration matrix barely helps; calibration that changes with angle does, more the closer the calibration angles are. Behind the curved bumper every method stays below 0.5°.</em></p>

### On recorded road scenes

<p align="center"><img src="reports/figures/real_two_objects.png" alt="Share of measured object pairs separated against their label separation, for five estimators, raw and calibrated, on the test days" width="620"></p>
<p align="center"><em>Two detections from different frames of the test days, scaled to equal power and added, 100 pairs per separation. Solid lines are calibrated, dotted lines raw.</em></p>

The front end finds 25,858 label-matched detections in the recordings, mostly of pedestrians, cyclists and cars. What they show ([docs/06_results.md](docs/06_results.md), section 6.8):

**Corrected in v1.0.1.** Version 1.0.0 took the labelled angles as an independent reference. The last two points below come out as they would if the labels carried the radar's own uncorrected angle, so the conclusions drawn from them are withdrawn. The measured numbers have not changed.

- **Two objects: the high-resolution methods land near both labels more often than the angle FFT, at lower rates than in simulation.** At 10° apart SBL and ESPRIT place both angles within half the separation in 0.49 of pairs and the angle FFT in 0.07; the simulation gives 1.00 and 0.29 at 20 dB. At 20° apart the calibrated high-resolution methods reach 0.96 to 0.99 and the angle FFT 0.82. The snapshots are not corrected for the motion phase, for any method, and every method is judged by the same labels.
- **One object: these labels cannot show whether calibration helps.** Every combination of method and calibration lies a median of 2.20° to 2.49° from the labels, all inside each other's intervals (uncalibrated angle FFT 2.25°, 1.82 to 2.96). If the labels carry the radar's own uncorrected angle, this comparison favours the uncalibrated radar, so it does not measure accuracy.
- **Where the phase jump in the middle of the virtual array comes from is open.** On the test days it is -0.67 rad, and removing the receiver phases fitted on the tuning days leaves -0.16 rad. Both criteria set before the run hold, and version 1.0.0 concluded that the cause is receiver mismatch. That does not follow: with labels that carry the radar's own angle, a pure transmitter offset would also pass both criteria and leave about -0.22 rad, at the edge of the measured interval (-0.22 to -0.09; [docs/01_theory.md](docs/01_theory.md), section 1.16).
- **A fit against the labels cannot measure the motion phase.** On the tuning days the phase between the transmitter blocks grows by 0.057 (0.039 to 0.104) rad per m/s; theory says 0.194. Version 1.0.0 called the motion phase weak. But the fit first removes the labelled angle, and a label that carries the radar's own uncorrected angle takes 16/21 of the motion phase with it. That leaves 0.046 rad per m/s, inside the interval. The frozen calibration does not correct this phase, a choice made against the same labels.

**Checked against known truth.** Before any comparison, the code is checked where the answer is known ([docs/05_verification.md](docs/05_verification.md)):

- 135 unit tests in 13 classes compare each block with a closed form or a noise-free case, and all pass in the latest full run ([reports/tests/test_results.csv](reports/tests/test_results.csv)).
- With one snapshot from 10 dB on and targets 20° apart, maximum likelihood stays within 0.99 to 1.05 times the Cramer-Rao bound and ESPRIT within 1.03 to 1.15; with 64 snapshots at 10 dB, maximum likelihood (0.0804°), SBL (0.0807°) and ESPRIT (0.0858°) sit on the stochastic bound (0.0806°), which lies inside their intervals.
- The design step predicted that the measured-Doppler correction fails above about 8.1 m/s on the 2 TX layout; it holds 0.33 to 0.40° (90th percentile) up to 8 m/s and fails from 9 m/s on. The wrap hypothesis test picks the true wrap count in every trial.
- A flat bumper parallel to the array gives no angle error (largest 3e-7°, rounding). Unknown block phases raise the one-target bound 2.05 times on the 2 TX line, and estimating them from the snapshot reaches that bound (0.42 to 0.47° against 0.44 to 0.45°).

300 Monte Carlo trials per point unless stated, seeds fixed in the settings files; the last two rows are measured:

| Study | Metric | Baseline | Best result | Settings | Table |
| --- | --- | --- | --- | --- | --- |
| Accuracy, one snapshot, 20 dB, two sources 20° apart | RMSE | Angle FFT 2.50° (median 0.30°) | Maximum likelihood 0.258°, SBL 0.268°, ESPRIT 0.282°, MUSIC 0.301°, IAA 0.356°; bound 0.246° | `configs/studies/estimators.json` | `reports/sim/rmse_vs_snr.csv` |
| Accuracy, 64 snapshots, 10 dB (200 trials) | RMSE | Angle FFT 0.124° | Maximum likelihood 0.0804°, SBL 0.0807°, ESPRIT 0.0858°; bound 0.0806° | `configs/studies/estimators.json` | `reports/sim/rmse_vs_snapshots.csv` |
| Resolution, one snapshot, 20 dB, 6° apart | Probability of resolution; RMSE | Angle FFT 0.01; 13.7° | Maximum likelihood 0.92, ESPRIT 0.89, SBL 0.87; 1.33°, 2.44°, 2.97° (bound 1.34°) | `configs/studies/estimators.json` | `reports/sim/resolution.csv` |
| Coherent pair, 16 snapshots, 20 dB (200 trials) | Smallest separation resolved | Angle FFT 12° | Maximum likelihood, and MUSIC and ESPRIT with smoothing, 4° | `configs/studies/estimators.json` | `reports/sim/resolution.csv` |
| Phase difference of two echoes 8° apart, one snapshot, 20 dB | Probability of resolution at the worst phase; RMSE in opposite phase | Angle FFT 0.00 (0.90 at 135° only) | SBL 0.91 (ESPRIT 0.79, MUSIC 0.36, IAA 0.30, all in phase; maximum likelihood 0.88, in opposite phase); in opposite phase maximum likelihood 1.93°, ESPRIT 1.98°, IAA 2.02°, SBL 3.00°, bound 1.79° | `configs/studies/estimators.json` | `reports/sim/resolution_vs_phase.csv` |
| Motion phase, 2 TX, 0 to 24 m/s (150 trials per speed) | 90th percentile error | No correction 6.49° at 8 m/s; measured Doppler alone 13.2° to 14.6° above v_max | Wrap test 0.33° to 0.41° at every speed | `configs/studies/tdm.json` | `reports/tdm/tdm_vs_speed.csv` |
| Channel errors without calibration, ESPRIT, 100 random arrays | Median error | Perfect array 0.16° to 0.20° | No method here, the cost of the errors: 0.79° at 10° phase spread, 0.88° at -10 dB coupling | `configs/studies/calibration.json` | `reports/sim/imperfections.csv` |
| Pilot calibration, 30 dB, 100 arrays x 20 test targets | 90th percentile error | No calibration 3.1° to 3.8° | Gain-phase plus coupling 0.40° to 0.43° from 3 pilots | `configs/studies/calibration.json` | `reports/sim/calibration_vs_pilots.csv` |
| Bumper tilted 10°, calibration angles 1.5° apart (20 noise draws) | RMS error, held-out angles | No calibration 3.33° | Lookup table 0.091° (0.089° to 0.094°), GP residual 0.110°; the order is not settled, because rows at other spacings hold single errors of about 8° that would raise either number | `configs/bumper.json`, `configs/studies/bumper.json` | `reports/bumper/calibration.csv` |
| Bumper tilted 5°, 2° spacing, every estimator (20 noise draws) | RMS error, held-out angles | No calibration 2.60° to 2.98° | Angle FFT with GP residual 0.42°, SBL with lookup table 0.42° (own test angles and noise draws, so not comparable with the 0.62° above) | `configs/studies/bumper.json` | `reports/bumper/calibration_estimators.csv` |
| Two targets in one cell, speeds one Doppler span apart, 2 TX (400 trials) | Probability of resolution | Any single correction 0.00 to 0.02 | Joint maximum likelihood 1.00, ESPRIT inside the blocks 0.92 | `configs/studies/partcal.json` | `reports/partcal/wraps.csv` |
| The same, 4° apart at 10 dB | Probability of resolution | Any single correction 0.05 at most | Joint maximum likelihood 0.75 (0.16 when the speeds are equal), ESPRIT inside the blocks 0.33 | `configs/studies/partcal.json` | `reports/partcal/wraps_vs_separation.csv` |
| Run time, 8 antennas, one snapshot (25 repeats) | Median time per call | Angle FFT as a 0.25° grid search with peak refinement 0.78 ms | ESPRIT 0.11 ms (maximum likelihood 1.5 ms, SBL 10.4 ms) | `studies/timing.m` | `reports/runtime/runtime.csv` |
| Recordings, one object, test days (6,768 detections, 9 recordings) | Median difference from the labels (not accuracy) | Angle FFT, uncalibrated 2.25° (1.82 to 2.96) | Calibrated: MUSIC 2.24°, IAA 2.31°, ESPRIT 2.35°, SBL 2.45°, angle FFT 2.46° | `configs/frozen_choices.json` | `reports/real/test_scores.csv` |
| Recordings, two detections added, 10° and 14° apart, test days (100 pairs each) | Share of pairs with both estimates within half the separation (lenient, see the limitations) | Angle FFT, uncalibrated 0.07 and 0.45 | Calibrated: SBL 0.49 and 0.84, ESPRIT 0.49 and 0.78, IAA 0.42 and 0.72, MUSIC 0.38 and 0.69 | `configs/frozen_choices.json` | `reports/real/two_objects.csv` |

The simulation needs no split of a dataset: within each study every point has its own fixed seed, with one random stream per trial, and every fitted calibration is scored on separate test targets (pilot study) or held-out angles (bumper studies). The recordings are split by day: 2019-04-09 and 2019-04-30 for calibration and every choice, 2019-05-09 and 2019-05-29 for the test.

Every figure, with the full numbers and what they mean, is in [docs/06_results.md](docs/06_results.md); settings and seeds per study in [docs/EXPERIMENTS.md](docs/EXPERIMENTS.md).

**Failure cases.** With two targets of equal speed in one cell, the wrap hypothesis test keeps the hypothesis with the highest beam peak and resolves the pair in only 0.685 of trials on the 2 TX layout (1.00 on 3 TX), where the measured-Doppler correction alone resolves 1.00; the joint search over both wrap counts resolves 1.00 as well. Maximum likelihood loses its lead at low SNR: with one snapshot at 0 dB its RMSE is 9.55° against SBL's 7.24° (bound 2.45°), and in opposite phase it resolves 0.88 of pairs 8° apart against SBL's 0.96. It handles two targets at most, and on 32 antennas it is the slowest method (14.9 ms). One full calibration matrix is unstable near 9 pilots, where its least-squares system of 64 matrix entries plus one amplitude per pilot becomes square (24.5° at 8 pilots). MUSIC and ESPRIT as implemented here (forward-backward averaging and smoothing, which assume a uniform line) take only corrected data, not a calibrated manifold, so they stay at 2.43° to 2.64° behind the tilted bumper. Behind the 5° tilt, a few held-out angles keep errors of 6.8° to 8.6° for every interpolating calibration at 1° to 2° spacing, so the RMS there (0.27° to 1.14°) is several times the median (0.06° to 0.20°). With one snapshot the phase difference of two echoes matters: in opposite phase at the array centre, SBL misses a pair 8° apart by 2.98° (median), 1.67 times the bound in RMSE, and without noise it settles outside the true pair however long it iterates (`sbl_stops_outside_an_opposite_phase_pair`); MUSIC and IAA resolve an in-phase pair in only 0.36 and 0.30 of trials.

## Quickstart

```bash
git clone https://github.com/Adan-Khalid/mimo-radar-doa-calibration.git
cd mimo-radar-doa-calibration
```

Then, in MATLAB R2026b (base MATLAB, no toolboxes), from the repository folder:

```matlab
run_all('quick')   % a few minutes: design table, tests, every study with few trials, figures (reports/quick/)
run_all('full')    % the published simulation results (reports/, assets/)
run_all('full', 'fetch', true)   % the recordings as well: downloads about 10 GB, one recording at a time
```

Run from scratch, the simulation steps add up to about 28 minutes in MATLAB Online with 8 threads, 12 of them for the bumper calibration (step times in `reports/logs/progress.csv`). Outside MATLAB Online, `run_all` uses 2 threads and one worker unless told otherwise, for example `run_all('full', 'threads', 8, 'workers', 8)`. The recordings add about 15 minutes there. Their test days are scored once: the committed `reports/real/test_scored.json` stops a second scoring, so to reproduce the scores in your own clone, delete that file first.

To run only the unit tests:

```matlab
addpath('src'); results = runtests('tests'); table(results)
```

`run_all` is resumable: a step whose code and settings have not changed is skipped. `reports/logs/progress.csv` gets one row per step and run, appended, so it also keeps earlier runs. `reports/figures/figures.csv` lists every figure as PASS or SKIPPED.

### Using the estimators

Every estimator has the same call. Two targets 8° apart, closer than the angle FFT can separate, in one snapshot at 30 dB:

```matlab
addpath('src')
rs = RandStream('mrg32k3a', 'Seed', 1);
pos = mimo.array.ula(8);                       % 8 antennas, half a wavelength apart
s = [1; 1] * 10^(30 / 20);                     % two targets, 30 dB per antenna
x = mimo.array.steering(pos, deg2rad([-4, 4])) * s + mimo.signal.complex_noise(rs, 8);
espRes = mimo.doa.estimate('esprit', x, 2, 'L', 6);   % subarrays of 6 for smoothing
sblRes = mimo.doa.estimate('sbl', x, 2);
rad2deg(sblRes.angles)                         % close to -4 and 4
```

Each result holds `angles` (radians, ascending), `grid`, `spectrum` and `info`. The same lines are a unit test (`readme_example_finds_both_targets` in [tests/TestDoa.m](tests/TestDoa.m)), which checks both methods to within 1.5°. With one snapshot the result depends on the phase difference of the two echoes: here they arrive about a quarter cycle apart at the centre of the array. In opposite phase SBL stops at a pair outside the true one (a second test, `sbl_stops_outside_an_opposite_phase_pair`, keeps this limitation visible); the phase study in [Results](#results) measures it for every method.

### Repository layout

```text
configs/        radar, arrays, bumper and study settings (JSON)
design/         design calculations from the problem statement
docs/           theory, design, block diagram, implementation, verification, results
src/+mimo/      the package, one subpackage per block of the diagram
studies/        one file per study, and the figures
tests/          matlab.unittest classes
reports/        tables, figures, test results and run logs written by run_all
assets/         hero figure and social preview
run_all.m       the whole pipeline, resumable
```

## Data

The simulation needs no download: it runs with fixed seeds from the settings in `configs/`.

The measured part uses the University of Washington raw ADC recordings of a TI AWR1843 radar:

| Dataset | Size | Licence | Citation |
| --- | --- | --- | --- |
| [Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection](https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection) | about 16 GB zipped | CC BY 4.0 | Gao, Luo, Xing, Roy, Liu, IEEE DataPort, 2022, doi 10.21227/xm40-jx59 |

Its radar settings are copied, with their source, into `configs/radar.json`. The front end uses the final settings of my [FMCW processing chain](https://github.com/Adan-Khalid/fmcw-radar-pipeline) on the same recordings. Download steps, the front end and the checks are in [data/README.md](data/README.md), and source, licence and known limits in [docs/DATA_CARD.md](docs/DATA_CARD.md). No recordings are in this repository, apart from one camera picture (cropped, faces blurred) in the figure at the top; the snapshot file made from them (one 8-channel snapshot per detection, 4.7 MB) is attached to the v1.0.0 release, so the measured results can be checked without the 16 GB archive.

## Limitations and next steps

- The recordings have no survey truth, and their labels cannot be treated as an independent angle reference: they behave as if they carry the radar's own uncorrected angle. Differences from them are not the radar's error, and an angle offset shared by both would stay invisible. The dataset's documents describe camera labels with manual correction; how the radar's angle could have entered them is not documented. The gains of the frozen calibration are fitted to the same labels.
- The pairs are sums of two measured snapshots from different frames, not two objects recorded in one cell, and both can show the same road user at different times. An estimate counts as right when it lies within half the separation of its label, so label errors lower the rate.
- Every method is told that there are two targets, and the rule for counting them as resolved is lenient: an answer that puts its two angles a little to each side of a single peak can pass it without telling two echoes apart. The angle FFT is no guide to how often that happens: it always reports two peaks, and at these separations the second is often a sidelobe far from both targets. I have not measured that level, so the 0.49 against 0.07 for measured pairs 10° apart has no reference yet, and the social preview picture still shows it without this condition until it is redrawn. A share alone, above all at small separations, is therefore no proof of separation, on the recordings or in simulation; the RMS error next to it is the stricter test. The pairs of one separation also reuse detections of the same nine recordings, so their intervals are probably too narrow.
- A detection enters the scoring only if its position, computed with the uncalibrated angle FFT, lies within 1.5 to 4 m of a label. That cuts off large errors and may favour the uncalibrated angle FFT in the single-object comparison.
- One radar board, one campus, daylight, four days. One of the ten test recordings gave no label-matched detection. The intervals come from nine recordings and are wide.
- On the tuning days the calibration beat no calibration by 0.023° in median error, just over the 0.02° the selection rule asks for, and the test days show no clear difference for a single object. Both compare with the labels, so neither shows whether the calibration is right.
- The bumper is an analytic model: a dielectric slab with an assumed tilt, curvature and array-face reflection. It shows how calibration behaves against an error that changes with angle, not what a given bumper does.
- The bumper calibration is fitted and scored on the same simulated bumper at 40 dB, with no mounting tolerance or drift between calibration and use.
- The partly calibrated and motion-phase studies assume targets at zero elevation. On the 3 TX layout an elevation would read as a block offset.
- Each bumper calibration point is repeated over 20 noise draws of one simulated bumper: the intervals cover the noise, not differences between bumpers.
- The estimators are given the number of targets; estimating it is not part of these studies. Maximum likelihood is written for one or two targets.
- The study of two targets in one cell gives both the same SNR and one shared measured Doppler.
- Run times are from MATLAB Online with 8 threads and depend on the machine.
- The test-day scores are not a first look at those days. The calibration choices were made on the tuning days by an earlier version of this project, which also scored the test days once with them, on 2026-12-08. Those numbers are not quoted because the code that produced them is not in this repository. The settings and pass criteria of the run reported here were fixed before it ([docs/EXPERIMENTS.md](docs/EXPERIMENTS.md), [configs/frozen_choices.json](configs/frozen_choices.json)).
- Next: the motion phase measured without labels and corrected in the recorded snapshots; recordings with a corner reflector at surveyed angles, which would separate radar error from label error, and maximum likelihood on recordings that no version of this project has scored.

## Tool experience summary

- **MATLAB (base, no toolboxes):** array model, six estimators, Cramer-Rao bounds, calibration and bumper model, written from the equations ([src/+mimo](src/+mimo)).
- **Raw radar data:** range and Doppler FFTs, OS-CFAR and label matching on 22 recordings, downloaded one at a time by byte range ([src/+mimo/+frontend](src/+mimo/+frontend), [reports/real/extraction.csv](reports/real/extraction.csv)).
- **matlab.unittest:** 135 tests in 13 classes, checked against closed forms and noise-free cases, all passing in the latest full run ([tests/](tests), results in [reports/tests/test_results.csv](reports/tests/test_results.csv)).
- **Monte Carlo with reproducible random streams:** one `mrg32k3a` substream per trial, so results do not depend on the order trials run in ([studies/private/trial_stream.m](studies/private/trial_stream.m)).
- **Bootstrap and Wilson intervals:** 95 % intervals on RMSE, probabilities of resolution and 90th percentile errors, resampling whole trials or draws where errors share them ([src/+mimo/+eval](src/+mimo/+eval)).
- **Parallel runs on thread workers:** independent sweep points on `backgroundPool` ([src/+mimo/+util/run_points.m](src/+mimo/+util/run_points.m)).
- **Resumable pipeline:** hashed inputs per step and checkpoints for long runs ([run_all.m](run_all.m)).
- **MISS_HIT:** style, lint and code metrics ([miss_hit.cfg](miss_hit.cfg)).
- **GitHub Actions with the MATLAB actions:** tests and MISS_HIT on every push ([.github/workflows/ci.yml](.github/workflows/ci.yml)).

## Citation and licence

If this repository helps your work, please cite it with [CITATION.cff](CITATION.cff), and cite the dataset authors above for anything that uses the recordings.

Code: MIT ([LICENSE](LICENSE)). The recordings keep their own licence, CC BY 4.0.

**Author:** Adan Khalid
