# Changelog

## v1.0.1

- Corrected: version 1.0.0 took the labelled angles of the recordings as an independent reference. The checks do not support that. Withdrawn: "the motion phase is much weaker than theory", "the phase jump is mostly receiver mismatch", and the use of the single-object numbers as accuracy. The measured numbers, the two-object rates and all simulation results are unchanged. The derivation is in `docs/01_theory.md`, section 1.16.
- Narrowed: the rule that counts two objects as separated is lenient, and the share reached by an answer that separates nothing was not measured, so the shares alone are no proof of separation. The text now says so. The social preview picture still shows 49 % against 7 % without this condition; it will be redrawn.
- Corrected: the angle FFT also has a peak near each person in the opening picture; the order of lookup table and GP residual behind the bumper tilted 10° is not settled; one function name in the block diagram.

- The picture at the top of the README and the social preview now show one recorded moment (camera, angle FFT, SBL) instead of simulation charts: `studies/real_scene.m`, `configs/scene.json` and the `mimo.scene` package, with 5 unit tests.

## v1.0.0

First public version: the simulation studies and an evaluation on recorded road scenes.

- Six estimators (angle FFT, MUSIC, ESPRIT, IAA, SBL, and maximum likelihood for one or two targets) with one calling convention, and the deterministic and stochastic Cramer-Rao bounds.
- Accuracy against SNR and snapshots, and probability of resolution against separation and against the phase difference of two echoes, with 95 % intervals.
- The motion phase of time-division MIMO, corrected with the measured Doppler and a test of the wrap counts.
- Gain, phase and coupling errors, and pilot calibration with structured and unstructured models.
- An analytic bumper model and calibration that varies with angle, repeated over 20 noise draws per point.
- Partly calibrated arrays: ESPRIT inside the transmitter blocks and RARE; for two targets in one cell, a joint search over the angle and wrap count of each.
- The code for the recordings (front end, calibration against labels, receiver-mismatch check, one-time scoring of the test days), with its settings fixed in advance, and its results: SBL and ESPRIT separate two objects more often than the angle FFT, and no method is clearly better for one object.
- Unit tests, MISS_HIT style and lint, CI on every push, and a resumable `run_all`.
