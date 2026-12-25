# MIMO radar direction finding and calibration

**Six direction-finding methods (angle FFT, MUSIC, ESPRIT, IAA, SBL, maximum likelihood) for an 8-antenna, 77 GHz car radar, written from the equations in MATLAB and measured against the Cramer-Rao bound, with the corrections a real radar needs for moving targets, channel errors and a bumper.**

With one snapshot at 10 dB, maximum likelihood separates two targets 8° apart in 79 % of trials; the classic angle FFT, the baseline, manages 3 %.

![MATLAB R2026b](https://img.shields.io/badge/MATLAB-R2026b-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml/badge.svg)](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml)

<p align="center">
  <img src="assets/hero.png" alt="Three panels: probability of resolving two targets against their separation, angle error of a moving target against speed, and angle error behind a tilted bumper against calibration angle spacing" width="900">
</p>
<p align="center"><em>Three problems of the radar in simulation, each method against its baseline: two close targets in one snapshot, a moving target while the transmitters take turns, and a bumper tilted 5° in front of the antennas. Bands are 95 % intervals.</em></p>

**Scope.** Every result here is from simulation with known truth. The code for recorded road scenes is included; its results follow in an update, under settings fixed in advance (an earlier version of this project already scored the test days once: see [Limitations](#limitations-and-next-steps)).

## Results at a glance

| Problem (simulation) | Metric | Baseline | This project | Source |
| --- | --- | --- | --- | --- |
| Two targets 8° apart, one snapshot, 10 dB | Probability of resolving them | Angle FFT 0.03 | **Maximum likelihood 0.79** (SBL 0.77, ESPRIT 0.66) | `reports/sim/resolution.csv` |
| Two targets 20° apart, one snapshot, 20 dB | RMSE (Cramer-Rao bound 0.246°) | Angle FFT 2.50° (median 0.30°, set by a few large misses) | **Maximum likelihood 0.258°** (SBL 0.268°, ESPRIT 0.282°) | `reports/sim/rmse_vs_snr.csv` |
| Moving target, 2 transmitters taking turns, 0 to 24 m/s | Worst 90th percentile angle error | Measured Doppler alone 14.6° | **0.41°** with the wrap hypothesis test | `reports/tdm/tdm_vs_speed.csv` |
| Two targets 10° apart in one range-Doppler cell, speeds one Doppler span apart, 2 transmitters | Probability of resolving them | Any single motion correction 0.00 to 0.02 | **1.00** with one wrap count per target (ESPRIT inside the blocks 0.92) | `reports/partcal/wraps.csv` |
| Bumper tilted 5°, calibration angles 2° apart, 20 noise draws | RMS error on held-out angles | No calibration 2.69° | **0.62°** with a full matrix plus GP residual (lookup table 0.83°) | `reports/bumper/calibration.csv` |

## The problem

A car radar must tell where each object is, not only how far away it is and how fast it moves. A MIMO radar with 2 transmitters and 4 receivers builds a virtual line of 8 antennas, and the classic angle FFT on that line separates two targets only when they are about 14.5° apart or more (asin(2/8) at broadside): two cars side by side far ahead look like one. High-resolution estimators can separate them, but only when the array model is right, and in a car it is not. The transmitters take turns while the targets move, the channels differ in gain and phase and leak into each other, and the bumper in front of the antennas changes the phase differently at each angle.

This repository measures, with known truth, how much each of these effects costs and which correction recovers it. The radar parameters follow a public 77 GHz automotive dataset, which the recordings update will use.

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
    REC[("Recordings<br/>next update")] -.-> FE["+frontend<br/>range-Doppler FFT, OS-CFAR,<br/>label matching"]
    FE -.-> COR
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
<p align="center"><em>At its own resolution limit (dashed line) the angle FFT separates about half the pairs; maximum likelihood, SBL and ESPRIT separate most pairs 8° apart from a single snapshot at 10 dB.</em></p>

<p align="center"><img src="reports/figures/estimators_phase.png" alt="Probability of resolution and RMSE of six estimators against the phase difference of two echoes 8 degrees apart, with the Cramer-Rao bound" width="800"></p>
<p align="center"><em>Two targets 8° apart, one snapshot, 20 dB, against the phase difference of their echoes at the array centre. Maximum likelihood stays within 10 % of the bound at every phase. SBL resolves at least 91 % of pairs everywhere, but in opposite phase it is biased by about 3° (RMSE 3.00° against 1.93° for maximum likelihood, bound 1.79°). The angle FFT's spike at 135° is two lobes of a split beam that happen to fall within 4° of the targets.</em></p>

<p align="center"><img src="reports/figures/tdm_motion_phase.png" alt="90th percentile angle error against radial speed for no correction, measured Doppler and the wrap hypothesis test, on two layouts" width="720"></p>
<p align="center"><em>The measured Doppler corrects the motion phase until the speed wraps; testing the wrap counts keeps the error flat to 24 m/s.</em></p>

<p align="center"><img src="reports/figures/partcal_joint.png" alt="Probability of resolving two targets in one range-Doppler cell against their separation, for equal speeds and speeds one Doppler span apart, at 10 and 20 dB, for five methods" width="760"></p>
<p align="center"><em>Two targets in one range-Doppler cell, 2 transmitters. When their speeds differ by one Doppler span (right), a single motion correction cannot fit both; giving each target its own wrap count resolves them, and also works when the speeds are equal (left).</em></p>

<p align="center"><img src="reports/figures/bumper_calibration.png" alt="RMS angle error on held-out angles against calibration angle spacing for six calibration methods and three bumper models" width="800"></p>
<p align="center"><em>Behind a tilted bumper, one calibration matrix barely helps; calibration that changes with angle does, more the closer the calibration angles are. Behind the curved bumper every method stays below 0.5°.</em></p>

**Checked against known truth.** Before any comparison, the code is checked where the answer is known ([docs/05_verification.md](docs/05_verification.md)):

- 130 unit tests in 12 classes compare each block with a closed form or a noise-free case, and all pass in the release run ([reports/tests/test_results.csv](reports/tests/test_results.csv)).
- With one snapshot from 10 dB on, maximum likelihood stays within 0.99 to 1.05 times the Cramer-Rao bound and ESPRIT within 1.03 to 1.15; with 64 snapshots at 10 dB, maximum likelihood (0.0804°), SBL (0.0807°) and ESPRIT (0.0858°) sit on the stochastic bound (0.0806°), which lies inside their intervals.
- The design step predicted that the measured-Doppler correction fails above 8.11 m/s on the 2 TX layout; it holds 0.33 to 0.40° (90th percentile) up to 8 m/s and fails from 9 m/s on. The wrap hypothesis test picks the true wrap count in every trial.
- A flat bumper parallel to the array gives no angle error (largest 3e-7°, rounding). Unknown block phases raise the one-target bound 2.05 times on the 2 TX line, and estimating them from the snapshot reaches that bound (0.42 to 0.47° against 0.44 to 0.45°).

300 Monte Carlo trials per point unless stated, seeds fixed in the settings files:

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
| Bumper tilted 10°, calibration angles 1.5° apart (20 noise draws) | RMS error, held-out angles | No calibration 3.33° | Lookup table 0.091° (0.089° to 0.094°), GP residual 0.110° | `configs/bumper.json`, `configs/studies/bumper.json` | `reports/bumper/calibration.csv` |
| Bumper tilted 5°, 2° spacing, every estimator (20 noise draws) | RMS error, held-out angles | No calibration 2.60° to 2.98° | Angle FFT with GP residual 0.42°, SBL with lookup table 0.42° | `configs/studies/bumper.json` | `reports/bumper/calibration_estimators.csv` |
| Two targets in one cell, speeds one Doppler span apart, 2 TX (400 trials) | Probability of resolution | Any single correction 0.00 to 0.02 | Joint maximum likelihood 1.00, ESPRIT inside the blocks 0.92 | `configs/studies/partcal.json` | `reports/partcal/wraps.csv` |
| The same, 4° apart at 10 dB | Probability of resolution | Any single correction 0.05 at most | Joint maximum likelihood 0.75, ESPRIT inside the blocks 0.33 | `configs/studies/partcal.json` | `reports/partcal/wraps_vs_separation.csv` |
| Run time, 8 antennas, one snapshot (25 repeats) | Median time per call | Angle FFT as a 0.25° grid search with peak refinement 0.78 ms | ESPRIT 0.11 ms (maximum likelihood 1.5 ms, SBL 10.4 ms) | `studies/timing.m` | `reports/runtime/runtime.csv` |

The simulation needs no split of a dataset: within each study every point has its own fixed seed, with one random stream per trial, and every fitted calibration is scored on separate test targets (pilot study) or held-out angles (bumper studies). The recordings update will use a split by recording day, also fixed in advance.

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
run_all('full')    % the published results (reports/, assets/)
```

Run from scratch, the simulation steps add up to about 28 minutes in MATLAB Online with 8 threads, 12 of them for the bumper calibration (step times in `reports/logs/progress.csv`). Outside MATLAB Online, `run_all` uses 2 threads and one worker unless told otherwise, for example `run_all('full', 'threads', 8, 'workers', 8)`.

To run only the unit tests:

```matlab
addpath('src'); results = runtests('tests'); table(results)
```

`run_all` is resumable: a step whose code and settings have not changed is skipped. `reports/logs/progress.csv` gets one row per step and run, appended, so it also keeps earlier runs. `reports/figures/figures.csv` lists every figure as PASS or SKIPPED; the figures of the recordings are skipped in this version.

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

This version needs no download: every result is simulated with fixed seeds from the settings in `configs/`.

The recordings update will use the University of Washington raw ADC recordings of a TI AWR1843 radar:

| Dataset | Size | Licence | Citation |
| --- | --- | --- | --- |
| [Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection](https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection) | about 16 GB zipped | CC BY 4.0 | Gao, Luo, Xing, Roy, Liu, IEEE DataPort, 2022, doi 10.21227/xm40-jx59 |

Its radar settings are copied, with their source, into `configs/radar.json`. The front end uses the final settings of my [FMCW processing chain](https://github.com/Adan-Khalid/fmcw-radar-pipeline) on the same recordings. Download steps, the front end and the checks are in [data/README.md](data/README.md), and source, licence and known limits in [docs/DATA_CARD.md](docs/DATA_CARD.md). No recordings are in this repository.

## Limitations and next steps

- Everything here is simulated. Real channel mismatch, real coupling, the front end on real frames and the error of the camera labels are not measured in this version.
- The bumper is an analytic model: a dielectric slab with an assumed tilt, curvature and array-face reflection. It shows how calibration behaves against an error that changes with angle, not what a given bumper does.
- The bumper calibration is fitted and scored on the same simulated bumper at 40 dB, with no mounting tolerance or drift between calibration and use.
- The partly calibrated and motion-phase studies assume targets at zero elevation. On the 3 TX layout an elevation would read as a block offset.
- Each bumper calibration point is repeated over 20 noise draws of one simulated bumper: the intervals cover the noise, not differences between bumpers.
- The estimators are given the number of targets; estimating it is not part of these studies. Maximum likelihood is written for one or two targets.
- The study of two targets in one cell gives both the same SNR and one shared measured Doppler.
- Run times are from MATLAB Online with 8 threads and depend on the machine.
- The recordings code is included but not run in this version. Its settings and pass criteria were fixed before the recordings run ([docs/EXPERIMENTS.md](docs/EXPERIMENTS.md), [configs/frozen_choices.json](configs/frozen_choices.json)). The calibration choices it uses were made on the tuning days by an earlier version of this project, which also scored the test days once with them, on 2026-12-08. Those numbers are not quoted here because the code that produced them is not in this repository, and the test-day scores of the update will not be a first look at those days.
- Next is the recordings evaluation: which transmitter geometry and motion phase the data show, the frozen calibration chain scored once by this code on the held-out test days, a check of whether the phase jump in the middle of the virtual array is receiver mismatch, and pairs of measured objects added together to test resolution on real data.

## Tool experience summary

- **MATLAB (base, no toolboxes):** array model, six estimators, Cramer-Rao bounds, calibration and bumper model, written from the equations ([src/+mimo](src/+mimo)).
- **matlab.unittest:** 130 tests in 12 classes, checked against closed forms and noise-free cases, all passing in the release run ([tests/](tests), results in [reports/tests/test_results.csv](reports/tests/test_results.csv)).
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
