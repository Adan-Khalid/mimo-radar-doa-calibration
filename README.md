# MIMO radar direction finding and calibration

**Five ways to find the direction of a target with an 8-antenna, 77 GHz car radar, built and tested in MATLAB against the theoretical limit, together with the corrections a real radar needs for moving targets, channel errors and a bumper in front of the antennas. With one snapshot at 10 dB, SBL separates two targets 8° apart in 77 % of trials, where the classic angle FFT manages 3 %.**

![MATLAB R2026b](https://img.shields.io/badge/MATLAB-R2026b-blue)
![License: MIT](https://img.shields.io/badge/license-MIT-green)
[![CI](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml/badge.svg)](https://github.com/Adan-Khalid/mimo-radar-doa-calibration/actions/workflows/ci.yml)

<p align="center">
  <img src="assets/hero.png" alt="Three panels: probability of resolving two targets against their separation, angle error of a moving target against speed, and angle error behind a tilted bumper against calibration angle spacing" width="900">
</p>
<p align="center"><em>Three problems of the radar in simulation, each method against its baseline: two close targets in one snapshot, a moving target while the transmitters take turns, and a bumper tilted 5° in front of the antennas.</em></p>

**Scope of this version.** Every result here comes from simulation with known truth. The code for recorded road scenes is included: the front end, the calibration against camera labels, a receiver-mismatch check and a one-time scoring of held-out test days. Its results are not in this version and will follow in an update. Its settings and pass criteria were fixed before the recordings run ([docs/EXPERIMENTS.md](docs/EXPERIMENTS.md), [configs/frozen_choices.json](configs/frozen_choices.json)), and they stay as written. The calibration choices are those an earlier version of this project made on the tuning days; it scored the test days once with them, on 2026-12-08, so the test-day scores of the update will not be a first look at those days.

## Results at a glance

| Problem (simulation) | Metric | Baseline | This project | Source |
| --- | --- | --- | --- | --- |
| Two targets 8° apart, one snapshot, 10 dB | Probability of resolving them | Angle FFT 0.03 | **SBL 0.77** (ESPRIT 0.66) | `reports/sim/resolution.csv` |
| Two targets 20° apart, one snapshot, 20 dB | RMSE (Cramer-Rao bound 0.246°) | Angle FFT 2.50° (median 0.30°, set by a few large misses) | **SBL 0.268°** (ESPRIT 0.282°) | `reports/sim/rmse_vs_snr.csv` |
| Moving target, 2 transmitters taking turns, 0 to 24 m/s | Worst 90th percentile angle error | Measured Doppler alone 14.6° | **0.41°** with the wrap hypothesis test | `reports/tdm/tdm_vs_speed.csv` |
| Gain, phase and coupling errors, 3 pilot targets | 90th percentile angle error | No calibration 3.35° | **0.43°** (gain-phase plus coupling) | `reports/sim/calibration_vs_pilots.csv` |
| Bumper tilted 5°, calibration angles 1.5° apart | RMS error on held-out angles | No calibration 2.68° | **0.15°** with a lookup table (GP residual 0.48°, Fourier series 0.79°) | `reports/bumper/calibration.csv` |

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
    COR --> DOA["+doa<br/>angle FFT, MUSIC, ESPRIT, IAA, SBL"]
    DOA --> EV["+eval, +bounds<br/>RMSE, resolution, Cramer-Rao bound,<br/>95 % intervals"]
    EV --> REP["+report<br/>tables and figures in reports/"]
    REC[("Recordings<br/>next update")] -.-> FE["+frontend<br/>range-Doppler FFT, OS-CFAR,<br/>label matching"]
    FE -.-> COR
```

Each box is one subpackage of `src/+mimo`. Snapshots come from the positions of the real antennas, so the transmit-receive structure of the virtual array is kept. On that model I add the errors a car radar has. The motion phase comes from transmitters taking turns. Gain, phase, coupling and position errors come from the hardware. A dielectric slab model stands in for the bumper, with bounces between the slab and the array face. Each error is then corrected or worked around:

- the measured Doppler plus a test of the possible wrap counts, for the motion phase;
- gain-phase and coupling models fitted to pilot targets, for the hardware errors;
- a lookup table, a Fourier series or a matrix with a Gaussian-process residual over calibration angles, for the bumper;
- ESPRIT inside the transmitter blocks and RARE, which need no phase between blocks.

The five estimators are compared against the Cramer-Rao bound with 95 % intervals, and every study uses fixed seeds. Every estimator and calibration is written in base MATLAB; the maths, the design choices and the alternatives I rejected are in [docs/LEARNING.md](docs/LEARNING.md) and [docs/DECISIONS.md](docs/DECISIONS.md).

The documentation follows the engineering order of the work:

1. [Theory](docs/01_theory.md): virtual arrays, estimators, bounds, errors and calibration.
2. [Design calculations](docs/02_design.md) from the problem statement ([design/design_calculations.m](design/design_calculations.m)).
3. [Block diagram](docs/03_block_diagram.md), which is also the code layout.
4. [Implementation](docs/04_implementation.md): conventions and numerical routes in base MATLAB.
5. [Verification](docs/05_verification.md): unit tests against known truth and the design predictions checked by simulation.
6. [Results](docs/06_results.md): every study with its figures and numbers.

## Results

<p align="center"><img src="reports/figures/estimators_resolution.png" alt="Probability of resolving two sources against their separation for five estimators, at 10 and 20 dB with one snapshot and for a coherent pair" width="800"></p>
<p align="center"><em>At its own resolution limit (dashed line) the angle FFT separates about half the pairs; SBL and ESPRIT separate most pairs 8° apart from a single snapshot at 10 dB.</em></p>

<p align="center"><img src="reports/figures/tdm_motion_phase.png" alt="90th percentile angle error against radial speed for no correction, measured Doppler and the wrap hypothesis test, on two layouts" width="720"></p>
<p align="center"><em>The measured Doppler corrects the motion phase until the speed wraps; testing the wrap counts keeps the error flat to 24 m/s.</em></p>

<p align="center"><img src="reports/figures/bumper_calibration.png" alt="RMS angle error on held-out angles against calibration angle spacing for six calibration methods and three bumper models" width="800"></p>
<p align="center"><em>Behind a tilted bumper, one calibration matrix barely helps; calibration that changes with angle does, more the closer the calibration angles are. Behind the curved bumper every method stays below 0.5°.</em></p>

300 Monte Carlo trials per point unless stated, seeds fixed in the settings files:

| Study | Metric | Baseline | Best result | Settings | Table |
| --- | --- | --- | --- | --- | --- |
| Accuracy, one snapshot, 20 dB, two sources 20° apart | RMSE | Angle FFT 2.50° (median 0.30°) | ESPRIT 0.282°, SBL 0.268°, MUSIC 0.301°, IAA 0.356°; bound 0.246° | `configs/studies/estimators.json` | `reports/sim/rmse_vs_snr.csv` |
| Accuracy, 64 snapshots, 10 dB (200 trials) | RMSE | Angle FFT 0.124° | SBL 0.0807°, ESPRIT 0.0858°; bound 0.0806° | `configs/studies/estimators.json` | `reports/sim/rmse_vs_snapshots.csv` |
| Resolution, one snapshot, 20 dB, 6° apart | Probability of resolution | Angle FFT 0.01 | ESPRIT 0.89, SBL 0.87 | `configs/studies/estimators.json` | `reports/sim/resolution.csv` |
| Coherent pair, 16 snapshots, 20 dB (200 trials) | Smallest separation resolved | Angle FFT 12° | MUSIC and ESPRIT with smoothing 4° | `configs/studies/estimators.json` | `reports/sim/resolution.csv` |
| Motion phase, 2 TX, 0 to 24 m/s (150 trials per speed) | 90th percentile error | No correction 6.49° at 8 m/s; measured Doppler alone 13.2° to 14.6° above v_max | Wrap test 0.33° to 0.41° at every speed | `configs/studies/tdm.json` | `reports/tdm/tdm_vs_speed.csv` |
| Channel errors without calibration, ESPRIT, 100 random arrays | Median error | Perfect array 0.16° to 0.20° | No method here, the cost of the errors: 0.79° at 10° phase spread, 0.88° at -10 dB coupling | `configs/studies/calibration.json` | `reports/sim/imperfections.csv` |
| Pilot calibration, 30 dB, 100 arrays x 20 test targets | 90th percentile error | No calibration 3.1° to 3.8° | Gain-phase plus coupling 0.40° to 0.43° from 3 pilots | `configs/studies/calibration.json` | `reports/sim/calibration_vs_pilots.csv` |
| Bumper tilted 10°, calibration angles 1.5° apart (one noise draw) | RMS error, held-out angles | No calibration 3.32° to 3.38° | Lookup table 0.092° | `configs/bumper.json`, `configs/studies/bumper.json` | `reports/bumper/calibration.csv` |
| Bumper tilted 5°, 2° spacing, every estimator (one noise draw) | RMS error, held-out angles | No calibration 2.61° to 3.09° | Angle FFT with GP residual 0.21°, SBL 0.22° | `configs/studies/bumper.json` | `reports/bumper/calibration_estimators.csv` |
| Two targets in one cell, speeds one Doppler span apart, 2 TX (400 trials) | Probability of resolution | Any single correction 0.00 to 0.02 | ESPRIT inside the blocks 0.92 | `configs/studies/partcal.json` | `reports/partcal/wraps.csv` |
| Run time, 8 antennas, one snapshot (25 repeats) | Median time per call | Angle FFT as a 0.25° grid search with peak refinement 0.80 ms | ESPRIT 0.10 ms (SBL 9.6 ms) | `studies/timing.m` | `reports/runtime/runtime.csv` |

The simulation needs no split of a dataset: every point uses its own fixed seed, with one random stream per trial, and every fitted calibration is scored on separate test targets (pilot study) or held-out angles (bumper studies). The recordings update will use a split by recording day, also fixed in advance.

Every figure, with the full numbers and what they mean, is in [docs/06_results.md](docs/06_results.md); settings and seeds per study in [docs/EXPERIMENTS.md](docs/EXPERIMENTS.md).

**Failure cases.** With two targets of equal speed in one cell, the wrap hypothesis test keeps the hypothesis with the highest beam peak and resolves the pair in only 0.685 of trials on the 2 TX layout (1.00 on 3 TX), where the measured-Doppler correction alone resolves 1.00. One full calibration matrix is unstable near 9 pilots, where its least-squares system of 64 matrix entries plus one amplitude per pilot becomes square (24.5° at 8 pilots). MUSIC and ESPRIT as implemented here (forward-backward averaging and smoothing, which assume a uniform line) take only corrected data, not a calibrated manifold, so they stay at 2.42° to 2.65° behind the tilted bumper.

## Quickstart

```bash
git clone https://github.com/Adan-Khalid/mimo-radar-doa-calibration.git
cd mimo-radar-doa-calibration
```

Then, in MATLAB R2026b (base MATLAB, no toolboxes), from the repository folder:

```matlab
run_all('quick')   % a few minutes: design table, tests, every study with few trials, figures (reports/quick/)
run_all('full')    % the published results: about 10 minutes with 8 threads (reports/, assets/)
```

To run only the unit tests:

```matlab
addpath('src'); results = runtests('tests'); table(results)
```

`run_all` is resumable: a step whose code and settings have not changed is skipped, and `reports/logs/progress.csv` logs each step. `reports/figures/figures.csv` lists every figure as PASS or SKIPPED; the figures of the recordings are skipped in this version.

## Data

This version needs no download: every result is simulated with fixed seeds from the settings in `configs/`.

The recordings update will use the University of Washington raw ADC recordings of a TI AWR1843 radar:

| Dataset | Size | Licence | Citation |
| --- | --- | --- | --- |
| [Raw ADC Data of 77GHz MMWave radar for Automotive Object Detection](https://github.com/Xiangyu-Gao/Raw_ADC_radar_dataset_for_automotive_object_detection) | about 16 GB zipped | CC BY 4.0 | Gao, Luo, Xing, Roy, Liu, IEEE DataPort, 2022, doi 10.21227/xm40-jx59 |

Its radar settings are copied, with their source, into `configs/radar.json`. Download steps, the front end and the checks are in [data/README.md](data/README.md), and source, licence and known limits in [docs/DATA_CARD.md](docs/DATA_CARD.md). No recordings are in this repository.

## Limitations and next steps

- Everything here is simulated. Real channel mismatch, real coupling, the front end on real frames and the error of the camera labels are not measured in this version.
- The bumper is an analytic model: a dielectric slab with an assumed tilt, curvature and array-face reflection. It shows how calibration behaves against an error that changes with angle, not what a given bumper does.
- The partly calibrated and motion-phase studies assume targets at zero elevation. On the 3 TX layout an elevation would read as a block offset.
- The bumper calibration studies use one noise draw per point, so gaps smaller than about 0.2° between methods are not read as findings.
- The estimators are given the number of targets; estimating it is not part of these studies.
- Run times are from MATLAB Online with 8 threads and depend on the machine.
- Next is the recordings evaluation, with the rules already fixed in [docs/EXPERIMENTS.md](docs/EXPERIMENTS.md): which transmitter geometry and motion phase the data show, the frozen calibration chain scored once on the held-out test days, a check of whether the phase jump in the middle of the virtual array is receiver mismatch, and pairs of measured objects added together to test resolution on real data.

## Tool experience summary

- **MATLAB (base, no toolboxes):** array model, five estimators, Cramer-Rao bounds, calibration and bumper model, written from the equations ([src/+mimo](src/+mimo)).
- **matlab.unittest:** 12 test classes, checked against closed forms and noise-free cases ([tests/](tests), results in [reports/tests/test_results.csv](reports/tests/test_results.csv)).
- **Monte Carlo with reproducible random streams:** one `mrg32k3a` substream per trial, so results do not depend on the order trials run in ([studies/private/trial_stream.m](studies/private/trial_stream.m)).
- **Parallel runs on thread workers:** independent sweep points on `backgroundPool` ([src/+mimo/+util/run_points.m](src/+mimo/+util/run_points.m)).
- **Resumable pipeline:** hashed inputs per step and checkpoints for long runs ([run_all.m](run_all.m)).
- **MISS_HIT:** style, lint and code metrics ([miss_hit.cfg](miss_hit.cfg)).
- **GitHub Actions with the MATLAB actions:** tests and MISS_HIT on every push ([.github/workflows/ci.yml](.github/workflows/ci.yml)).

## Citation and licence

If this repository helps your work, please cite it with [CITATION.cff](CITATION.cff), and cite the dataset authors above for anything that uses the recordings.

Code: MIT ([LICENSE](LICENSE)). The recordings keep their own licence, CC BY 4.0.

**Author:** Adan Khalid
