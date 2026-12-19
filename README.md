# MIMO radar direction finding and calibration

Angle estimation for a 77 GHz TDM-MIMO automotive radar in MATLAB: high-resolution estimators against the Cramer-Rao bound, the motion phase of time-division MIMO, channel and bumper calibration, and the same chain on recorded road scenes scored against labels.

## How this repository is organised

The work follows one engineering order, and so does the documentation:

1. [Theory](docs/01_theory.md): the virtual array, the estimators, the bounds, the imperfections and the calibration methods.
2. [Design calculations](docs/02_design.md): the numbers that follow from the problem statement (`design/design_calculations.m`).
3. [Block diagram](docs/03_block_diagram.md): the processing chain; each block is one subpackage of `src/+mimo`.

```mermaid
flowchart LR
    SIM["Simulation<br/>known truth"] --> CAL["Calibration"]
    REC["Recordings<br/>FMCW front end"] --> CAL
    CAL --> DOA["Estimators<br/>FFT, MUSIC, ESPRIT, IAA, SBL"]
    DOA --> EVAL["Evaluation<br/>against the bound and the labels"]
```

## Licence

Code: MIT (see `LICENSE`). The recordings used for the real-data part keep their own licence, CC BY 4.0.
