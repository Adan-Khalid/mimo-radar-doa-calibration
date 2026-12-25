# 2. Design calculations

Before writing any processing code, the problem statement is turned into numbers. `design/problem_statement.json` states the problem: the radar and its two antenna layouts, the scenario (ranges, angles, speeds, one snapshot per detection at 20 dB), the targets (1° angle standard deviation, two road users 10° apart, 0.5° after calibration with 8 pilots), the bumper and the statistics wanted from the Monte Carlo studies.

`design/design_calculations.m` reads it with the configs in `configs/`, prints the table and saves it:

```matlab
design_calculations()          % prints the table, writes reports/design/design_table.csv
```

Each row of `reports/design/design_table.csv` has the quantity, its value and unit, the formula (equations in [01_theory.md](01_theory.md)) and what it means for the design. The rows, by section:

| Section | What is computed | Why it matters |
| --- | --- | --- |
| radar | sampled bandwidth, wavelength, range resolution, largest range, loop time, largest unambiguous speed, speed resolution, range shift per m/s | the front end's axes; road users faster than the speed limit wrap in Doppler, which the motion-phase study has to handle |
| array | virtual antennas and whether the line is filled, aperture, grating-lobe-free field of view, angle FFT resolution at broadside and off broadside, half-power beamwidth | the angle FFT's resolution is larger than the target separation, so two close road users need the high-resolution estimators |
| accuracy | Cramer-Rao bound for one source at broadside and off broadside, the SNR at which the bound meets the target, the bound for two sources at the target separation | where the target is reachable at all; the estimator study compares each method with these bounds |
| motion | phase between transmitters per m/s, angle error per m/s and at the speed limit without correction | whether the TDM motion phase must be corrected |
| partly calibrated | cost (standard deviation ratio) of not knowing the phase offsets between transmitter blocks, for both layouts | the price of the offset-robust methods |
| calibration | channel phase standard deviation that keeps the angle error at the target; pilot SNR that reaches it with the planned number of pilots | how good the calibration must be, and what it needs |
| bumper | half-wave thickness of the plastic, one-pass phase of a published measured sheet, the bounce ripple period in angle, the calibration-angle spacing that samples it | a check of the slab model and the density of calibration angles |
| statistics | Monte Carlo trials for a given RMSE interval and for a given probability interval | the trial counts of the studies (`configs/*.json`) |
| detection | OS-CFAR training cells, order statistic and threshold factor for the design false-alarm rate with 8 summed channels | the front end's detector setting |

The numbers themselves are in the generated table; the results pages quote them from there.

## Choices that follow

- **High-resolution estimators are needed.** The target separation is below the angle FFT's resolution on 8 antennas, so MUSIC, ESPRIT, IAA, SBL and maximum likelihood are compared with the FFT, each against the Cramer-Rao bound.
- **Monte Carlo sizes** come from the statistics rows: about 200 trials for RMSE curves and about 300 for probabilities of resolution, rounded to the values in the study configs.
- **The motion phase is corrected or treated as unknown.** The uncorrected error near the speed limit is larger than the angle target, so the TDM study corrects it with the measured Doppler and tests the wrap hypotheses; the partly calibrated study treats it as an unknown block offset instead.
- **Calibration angles for the bumper** are spaced from the bounce ripple period, and every calibrated method is scored on angles it was not calibrated on.
