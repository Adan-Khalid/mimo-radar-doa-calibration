# 6. Results

Sections 6.1 to 6.7 are simulation studies, section 6.8 is measured. Every number on this page is read from a table in `reports/` that `run_all('full')` writes, and every figure is drawn from those tables by `studies/figures.m`. The settings, seed and output file of each study are in [EXPERIMENTS.md](EXPERIMENTS.md) (rows S1 to S16), the checks against known truth in [05_verification.md](05_verification.md), and the reasons behind each choice in [DECISIONS.md](DECISIONS.md).

The evaluation on recorded road scenes is in section 6.8. Its settings, the calibration chain it scores and its pass criteria were fixed before the recordings run (`configs/frozen_choices.json`; rows RD1 to RD6 and E1 of [EXPERIMENTS.md](EXPERIMENTS.md)). The calibration choices were made on the tuning days by an earlier version of this project, which also scored the test days once with them ([EXPERIMENTS.md](EXPERIMENTS.md#test-days-scored-once-by-this-code-with-the-frozen-chain)).

Intervals are 95 %: bootstrap over Monte Carlo trials for RMSE, Wilson intervals for probabilities. "Angle FFT" is the classic beamformer (Bartlett), the baseline throughout.

## 6.1 The arrays

<p align="center"><img src="../reports/figures/arrays.png" alt="Transmitter, receiver and virtual antenna positions of three layouts, in half wavelengths" width="560"></p>

*The 2 TX x 4 RX layout of the recordings gives 8 virtual antennas on one line, half a wavelength apart (top). The middle panel is the other transmitter placement the recordings could have used, and the bottom panel is the 3 TX x 4 RX board layout with a raised row.*

The estimator, imperfection and calibration studies use the 8-antenna line. The motion-phase and partly calibrated studies also run on the 3 TX board layout.

## 6.2 Six estimators on a perfect array (S1 to S4, S11, S14, S15)

<p align="center"><img src="../reports/figures/estimators_rmse_vs_snr.png" alt="RMSE against SNR for six estimators and the Cramer-Rao bound, with 1 and 16 snapshots" width="760"></p>

*Two sources 20 deg apart. With one snapshot, maximum likelihood lies on the bound from 10 dB on and the other four high-resolution methods stay close to it. The angle FFT levels off, because the other source's sidelobe biases its peak.*

<p align="center"><img src="../reports/figures/estimators_resolution.png" alt="Probability of resolving two sources against their separation for six estimators" width="760"></p>

*Probability of resolving two sources against their separation. The dashed line marks asin(2/M) = 14.5 deg, the resolution limit of the angle FFT at broadside on the 8-antenna line.*

<p align="center"><img src="../reports/figures/estimators_phase.png" alt="Probability of resolution and RMSE of six estimators against the phase difference of two echoes 8 deg apart, with the Cramer-Rao bound" width="760"></p>

*Two sources 8 deg apart, one snapshot, 20 dB, against the phase difference of the two echoes at the array centre. In S4 this phase is random in every trial; here it is held fixed.*

- **Maximum likelihood (S15).** Scoring every pair of angles at once is the only method here that stays on the bound: 0.99 to 1.05 times it from 10 dB on (one snapshot, sources 20 deg apart), and 0.97 to 1.10 times it at every phase difference of two echoes 8 deg apart (values below 1 only inside the interval). The gain is largest where the others start to fail. At 20 dB and 6 deg its RMSE is 1.33 deg against a bound of 1.34, where ESPRIT has 2.44 and SBL 2.97. For the coherent pair with 16 snapshots it resolves 4 deg in every trial and 2 deg in 0.31 of them (ESPRIT 0.15, all others 0.00). It is not the best everywhere: with one snapshot at 0 dB its RMSE is 9.55 deg (7.83 to 11.21) against SBL's 7.24 (5.52 to 8.94), and in opposite phase it resolves 0.88 of pairs against SBL's 0.96.
- **Accuracy (S2, S3).** With one snapshot at 20 dB, maximum likelihood reaches an RMSE of 0.258 deg, ESPRIT 0.282, SBL 0.268, MUSIC 0.301 and IAA 0.356, against a bound of 0.246. The angle FFT reaches 2.50 deg (median 0.30). From 10 dB on, ESPRIT stays within 1.03 to 1.15 times the bound, MUSIC within 1.14 to 1.23, SBL within 0.98 to 1.32 and IAA within 1.14 to 1.45. The values just below 1 at 10 dB (SBL 0.98, maximum likelihood 0.99) are Monte Carlo noise: the bound, averaged over the trials' angles, lies inside both intervals. With one snapshot at 0 dB and below, every method is 3 to 7 times above the bound: this is the threshold region. With 64 snapshots at 10 dB, ESPRIT (0.0858 deg), SBL (0.0807) and maximum likelihood (0.0804) are consistent with the stochastic bound (0.0806, inside all three intervals), while the angle FFT is at 0.124.
- **Resolution (S4).** With one snapshot at 10 dB and the sources 8 deg apart, maximum likelihood resolves them in 0.79 of trials (0.74 to 0.83), SBL in 0.77 (0.72 to 0.81), ESPRIT in 0.66, IAA in 0.53, MUSIC in 0.49 and the angle FFT in 0.03. The rule for "resolved" is lenient and the RMSE is stricter: here it is 6.70 deg for maximum likelihood and 5.09 for SBL against a bound of 2.75, because some trials keep large errors (medians 1.44 and 1.66 deg). At 20 dB and 6 deg, maximum likelihood (0.92), ESPRIT (0.89) and SBL (0.87) lead, with overlapping intervals. The angle FFT needs about its beamwidth: it resolves 0.64 of pairs at 16 deg (10 dB).
- **Coherent sources (S4).** With 16 snapshots of fully coherent sources at 20 dB, MUSIC and ESPRIT with forward-backward smoothing resolve 4 deg (0.995 each). SBL needs 6 deg, IAA 8 and the angle FFT 12.
- **Phase difference (S14).** With one snapshot, the phase difference of the two echoes changes both the bound and the methods. For sources 8 deg apart at 20 dB the bound is 0.46 deg a quarter cycle apart (90 deg) and 1.79 deg in phase or in opposite phase. SBL resolves 0.91 to 1.00 of pairs at every phase and stays within 0.97 to 1.36 times the bound up to 165 deg (below 1 only inside its interval, at 90, 105 and 135 deg). In opposite phase it is biased: RMSE 3.00 deg and median error 2.98, 1.67 times the bound, while ESPRIT (1.98) and IAA (2.02) stay within 1.13 times it. Without noise the same pair puts SBL outside the true angles, and 20 times more iterations do not move it (test `sbl_stops_outside_an_opposite_phase_pair`): its update starts from the beam spectrum, whose lobes lie outside the pair when the echoes cancel at the midpoint, and the refinement of each peak only searches near its grid point. ESPRIT resolves 0.79 in phase and 0.86 in opposite phase and stays within 1.08 to 1.59 times the bound at every phase. MUSIC and IAA lose an in-phase pair (0.36 and 0.30, RMSE 25.3 and 30.3 deg); MUSIC resolves at least 0.95 from 30 to 150 deg and IAA at least 0.91 from 60 deg on. The angle FFT resolves no pair except near 135 deg (0.90), where the two lobes of its split beam happen to lie within 4 deg of the sources; its RMSE there is still 3.25 deg.
- **Run time (S11).** These are medians per call in MATLAB Online with 8 threads, for 8 antennas and one snapshot: ESPRIT 0.11 ms, MUSIC 0.68, angle FFT 0.78, maximum likelihood 1.5, IAA 3.3, SBL 10.4. ESPRIT needs no search over angles; the angle FFT and MUSIC search a 0.25 deg grid. Maximum likelihood searches pairs of angles on a grid that grows with the array, so its time grows fastest: 14.9 ms on 32 antennas, the slowest of the six there.
- **Settings (S1).** The subarray length `L = 6` for MUSIC and ESPRIT gives the lowest RMSE at 8 deg; at 6 deg its interval overlaps the best length. SBL learns the noise power: at 8 deg its RMSE is 1.14 deg, against 1.11 deg with the noise known, and the two intervals overlap.

ESPRIT is close to the bound at every SNR above the threshold and is the fastest, so it is the default. When one or two targets share a cell and the array is small, maximum likelihood is the most accurate at 20 dB for close pairs, for 1.5 ms per call on 8 antennas. At 10 dB it is level with SBL, which has the lower RMSE for pairs 4 to 16 deg apart, with overlapping intervals. Below that SNR, SBL makes fewer large errors, at the highest cost per call (10.4 ms).

## 6.3 Moving targets with time-division MIMO (S5)

<p align="center"><img src="../reports/figures/tdm_motion_phase.png" alt="90th percentile angle error against radial speed for three motion corrections, on two layouts" width="700"></p>

*With transmitters taking turns, a moving target adds a phase step between transmitter blocks. The dotted lines mark the speeds where the Doppler wraps.*

- **No correction.** The error grows with speed: on the recordings' layout (2 TX), the median error is 0.73 deg at 1 m/s and 5.67 deg at 8 m/s, about the 0.68 deg per m/s of the design calculation. It peaks at 16 m/s (11.6 deg) and falls beyond (6.0 deg at 24 m/s).
- **Measured Doppler.** Correcting with the measured Doppler keeps the 90th percentile error at 0.33 to 0.40 deg up to the largest unambiguous speed (8.11 m/s). Above that the Doppler wraps, and the correction is wrong: 13.2 to 14.6 deg.
- **Wrap hypothesis test.** Measured Doppler plus a test of the possible wrap counts (keep the one with the highest beam peak) holds 0.33 to 0.41 deg at every speed up to 24 m/s, and picks the true wrap count in every trial. On the 3 TX AWR1843 board layout (5.41 m/s) the same test holds 0.27 to 0.38 deg, where the measured Doppler alone reaches 15.4 to 17.5 deg above 5.41 m/s.

This holds for one target per range-Doppler cell. Two targets in one cell are in 6.7.

## 6.4 Array imperfections without calibration (S6)

<p align="center"><img src="../reports/figures/imperfections.png" alt="Median angle error against gain-phase error, receiver coupling and position error for five estimators" width="760"></p>

*Two sources 20 deg apart, one snapshot, 20 dB, a new random array in every trial.*

- **Gain and phase.** The median error of ESPRIT grows from 0.16 to 0.20 deg on a perfect array to 0.79 deg at a channel phase spread of 10 deg, and to 3.34 deg at 30 deg.
- **Coupling.** Receiver coupling at -20 dB gives 0.31 deg and at -10 dB 0.88 deg.
- **Position errors.** Errors of 0.1 half wavelengths give 0.49 deg and of 0.2 give 0.80 deg.
- **All methods.** MUSIC, IAA and SBL stay within 0.76 to 1.45 times ESPRIT's median at every level. None of the estimators is robust to these errors on its own: they need calibration.

## 6.5 Calibration from pilot targets (S7)

<p align="center"><img src="../reports/figures/calibration_pilots.png" alt="90th percentile angle error after calibration against the number of pilots and the pilot SNR, for five calibration models" width="760"></p>

*Truth in the first two panels: gain 1 dB and phase 20 deg spread per physical antenna, plus receiver coupling; in the third, an independent gain per virtual antenna. Test targets are scored with the angle FFT.*

- **Without calibration** the 90th percentile error is 3.1 to 3.8 deg at a pilot SNR of 30 dB.
- **Gain-phase models.** Gain-phase correction reaches 0.60 deg with a single pilot, and 0.51 to 0.61 deg from 1 to 20 pilots. Adding coupling with the transmit-receive (TX kron RX) structure reaches 0.40 to 0.43 deg from 3 pilots. With 8 pilots it reaches 0.68, 0.44 and 0.40 deg at pilot SNRs of 10, 20 and 30 dB.
- **Full matrix.** With 8 antennas, its least-squares system of 64 matrix entries plus one amplitude per pilot becomes square near 9 pilots, where noise is amplified: 24.5 deg at 8 pilots. It only comes close to the structured model at 20 pilots (0.456 against 0.399 deg).
- **Wrong structure.** When the truth has an independent gain per virtual antenna, per-antenna gains reach 0.38 to 0.40 deg and the TX kron RX model 0.49 to 0.60 deg.

A structured model needs few pilots. Per-antenna gains are the safe fallback when the TX kron RX structure is in doubt.

## 6.6 A bumper in front of the array (S8 to S10)

<p align="center"><img src="../reports/figures/bumper_error.png" alt="Angle error of the angle FFT against true angle behind flat, curved and reflecting bumper models" width="760"></p>

*Angle error caused by the bumper model, noise-free. The errors come from bounces between the bumper and the array face, which arrive from other angles once the bumper is tilted.*

<p align="center"><img src="../reports/figures/bumper_calibration.png" alt="RMS angle error on held-out angles against calibration angle spacing, for six calibration methods and three bumpers" width="760"></p>

*Calibration measured at angles over +-60 deg, scored on angles in between.*

- **The error (S8).** One pass through the painted bumper costs 1.97 dB at normal incidence. A flat bumper parallel to the array adds the same phase to every antenna and causes no angle error. Tilted by 5 deg, it gives an RMS error of 2.88 deg over +-60 deg (largest 9.31); tilted by 10 deg, 3.42 deg. A curved bumper gives 0.19 deg at 0.5 m radius and 0.45 deg at 0.2 m, the radius of the calibration study. The reflection of the array face sets the size: 1.26, 2.88 and 5.43 deg RMS for face reflections of -0.3, -0.6 and -0.9 at 5 deg tilt.
- **One correction for all angles does not remove a tilted bumper's error (S9).** Every point is repeated over 20 noise draws. Without calibration the RMS error on held-out angles is 2.66 to 2.69 deg (tilt 5) and 3.33 to 3.37 deg (tilt 10). Gain-phase measured at 0 deg only gives 2.69 to 3.90 deg. One full matrix fitted over all angles gives 2.48 to 2.98 deg from 17 calibration angles on, and fails with 9 angles. Behind the curved bumper, where the error barely changes with angle, it does as well as the angle-dependent methods.
- **Calibration that changes with angle (S9).** This works once the calibration angles are close enough. At 2 deg spacing the full matrix with a GP residual reaches 0.62 deg on the 5 deg tilt and 0.27 deg on the 10 deg tilt, the lookup table 0.83 and 0.52, the Fourier series 1.14 and 0.43; at 1.5 deg the table reaches 0.39 and 0.091 deg. At 5 deg spacing or wider, no method gets below 1.6 deg. The gain grows steadily as the spacing shrinks: at 3 deg the best method is already 1.8 to 3.4 times below no calibration (GP residual 0.99 deg on the 10 deg tilt, 1.45 on the 5 deg tilt). The design calculation put the needed spacing at 2.9 deg.
- **Table against GP residual (S9).** The GP residual is lower at 2 deg spacing on both tilts and at 3 to 3.75 deg on the 10 deg tilt, with intervals apart; the table is lower at 1 to 1.5 deg on the 10 deg tilt (0.091 against 0.110 deg at 1.5 deg); elsewhere the intervals overlap or the order changes. On the 5 deg tilt a few held-out angles keep errors of 6.8 to 8.6 deg for every interpolating method at 1 to 2 deg spacing, so the RMS is several times the median (0.06 to 0.20 deg). On the 10 deg tilt single errors of about 8 deg appear at neighbouring spacings as well (table at 2 deg, GP residual at 1 deg), so the order at 1 to 1.5 deg can change with the noise draws.
- **With every estimator (S10).** At 2 deg spacing on the 5 deg tilt, the angle FFT with the GP residual and SBL with the table both reach 0.42 deg, SBL with the GP residual 0.52, and IAA 0.85 and 1.02. S10 scores its own test angles (every 1 deg) and draws, so its numbers are compared with each other, not with S9's. MUSIC and ESPRIT as implemented here (forward-backward averaging and smoothing, which assume a uniform line) take only the corrected data, not a calibrated manifold, and stay at 2.43 to 2.64 deg.

## 6.7 Partly calibrated arrays: an unknown phase per transmitter block (S12, S13, S16)

<p align="center"><img src="../reports/figures/partcal_offset.png" alt="RMSE and probability of resolution against the size of an unknown phase offset per transmitter block, and RMSE against SNR" width="760"></p>

*An unknown phase on each transmitter block after the first, on the 2 TX line (top) and the 3 TX board layout (bottom). Dashed and dotted lines: the bound with the offset known and unknown.*

<p align="center"><img src="../reports/figures/partcal_speed.png" alt="RMSE of one target against radial speed, and probability of resolving two targets in one cell with equal speeds and with speeds one Doppler span apart" width="700"></p>

*The motion phase of time-division MIMO is such an offset. Filled markers: two targets with equal speeds. Open markers: speeds one Doppler span apart, which need a different correction per target.*

- **The cost of not knowing the offset (S12).** It raises the one-target bound 2.05 times in standard deviation on the 2 TX line and 1.77 times on the 3 TX layout, but only 1.21 and 1.23 times for two targets 10 deg apart.
- **One target.** Estimating the offset from the snapshot reaches the offset-unknown bound: 0.42 to 0.47 deg against a bound of 0.44 to 0.45 deg on the 2 TX line. Ignoring the offset costs about 1 deg per 15 deg of offset.
- **Two targets 10 deg apart.** An offset estimated from the snapshot is pulled by the second target, so ESPRIT resolves only 0.68 to 0.80 of pairs on either layout. ESPRIT inside the blocks needs no offset and resolves 0.97 to 0.99 on the 2 TX line. On the 3 TX layout, the offset from the antennas that two blocks share gives 0.99 to 1.00.
- **The motion phase as an offset (S13).** When two targets share a range-Doppler cell but their speeds differ by one Doppler span, each needs a different correction. Every method that applies one correction to the snapshot then resolves at most 0.06 of pairs. ESPRIT inside the blocks still resolves 0.92 (2 TX) and 0.99 (3 TX).
- **A caveat for the wrap test.** With two targets at equal speeds, the wrap hypothesis test drops to 0.685 on the 2 TX line.

<p align="center"><img src="../reports/figures/partcal_joint.png" alt="Probability of resolving two targets in one range-Doppler cell against their separation, for equal speeds and speeds one Doppler span apart, at 10 and 20 dB, for five methods on the 2 TX layout" width="760"></p>

*Two targets in one range-Doppler cell on the 2 TX layout. The radar does not know whether their speeds are equal (left) or one Doppler span apart (right), so a useful method has to work in both columns.*

- **One wrap count per target (S16).** Maximum likelihood over both angles and both wrap counts gives each target its own correction and uses all antennas. 10 deg apart at 20 dB it resolves every one of the 400 trials, on both layouts, with equal speeds and with speeds one span apart; the best method before it reached 0.985 and 0.92 on the 2 TX line. Its RMSE with speeds one span apart is 0.41 deg on the 2 TX line and 0.24 on the 3 TX layout, against 2.25 and 1.03 for ESPRIT inside the blocks.
- **Where it matters most.** With speeds one span apart and 4 deg between the targets, it resolves 0.75 of pairs at 10 dB on the 2 TX line and 0.96 on the 3 TX layout; ESPRIT inside the blocks resolves 0.33 and 0.43. With equal speeds the gain over the plain measured-Doppler correction is small: 0.88 against 0.84 at 20 dB and 6 deg on the 2 TX line. Its limits: two targets at most, their number given, equal SNR in this study, and zero elevation.

## 6.8 Recorded road scenes (RD1 to RD6, E1)

The front end turns the 22 recordings into 25,858 snapshots, one per label-matched detection: 5,542 from the tuning days (2019-04-09 and 2019-04-30) and 20,316 from the test days (2019-05-09 and 2019-05-29). Every choice and every fitted value comes from the tuning days. The test days are scored once by this code, on every third frame: 6,768 detections of nine recordings. The tenth, 2019_05_29_pcms005, gave no label-matched detection. Intervals resample whole recordings; the shares of separated pairs have Wilson intervals. Angles are compared with the dataset's labels. These cannot be treated as an independent angle reference: the checks RD2 and RD5 come out as they would if the labels carried the radar's own uncorrected angle ([01_theory.md](01_theory.md), section 1.16). The differences below are therefore not radar errors, and what version 1.0.0 concluded from RD2 and RD5 is withdrawn. No number has changed.

### What the tuning days show about the radar

<p align="center"><img src="../reports/figures/real_calibration.png" alt="Fit of the transmitter distance, transmitter block phase against speed, and fitted channel phases on the tuning days" width="860"></p>

*Left: how constant the phase between the transmitter blocks is for each assumed distance. Middle: that phase against the labelled speed, with the theoretical motion phase. Right: the fitted channel phases, free per channel and with the TX kron RX structure.*

- **Geometry (RD1).** Transmitters four half wavelengths apart fit best, with a mean resultant length of 0.83 (0.76 to 0.89) against 0.61 (0.54 to 0.68) for three and 0.61 (0.50 to 0.71) for five. This supports the 8-antenna line.
- **Motion phase (RD2).** The phase of the second block grows by 0.057 (0.039 to 0.104) rad per m/s, where theory says 0.194. The interval contains neither zero nor the theoretical value. This does not show a weak motion phase: the fit removes the labelled angle first, and with labels that carry the radar's own uncorrected angle a full motion phase would read 0.046 rad per m/s, inside the interval. Correcting the theoretical phase raises the median difference from the labels from 1.250 deg (0.99 to 2.13) to 1.586 deg (1.23 to 2.43); for the same reason that is no evidence against the correction. The frozen chain does not correct the motion phase. That choice was made against the labels and has to be made again without them.
- **Calibration chain (RD3).** The calibration chain was fixed before this run: one gain per transmitter and receiver (TX kron RX gains). Applied to the new tuning-day table, the selection rule picks the same chain, at 1.227 deg (0.89 to 2.28). It beats no calibration by 0.023 deg, just over the 0.02 deg the rule asks for, and the intervals overlap almost completely. The rule compares angles with the labels, so it cannot show whether the calibration is right.
- **Error against angle (RD4).** Within 20 deg of boresight the median signed error after calibration stays between -0.36 and 0.48 deg. Further out the estimates are pulled towards boresight: 3.6 deg at labels of -50 to -40 deg and -2.4 deg at 30 to 40 deg, from 103 and 45 detections. One angle scale does not remove this.

<p align="center"><img src="../reports/figures/real_receiver_mismatch.png" alt="Transmitter phase offset per receiver, and the phase jump between virtual antennas 4 and 5 before and after removing receiver phases or a transmitter offset" width="820"></p>

*Left: the transmitter offset seen by each receiver. Right: the phase jump between virtual antennas 4 and 5 as measured, with the receiver phases removed, and with a transmitter offset removed.*

- **Receiver mismatch (RD5).** My FMCW processing chain read a jump of about -0.67 rad between virtual antennas 4 and 5 as a transmitter offset. Both criteria fixed before the run hold, and version 1.0.0 concluded that it is mostly receiver mismatch. The four transmitter offsets, one per receiver, agree within 0.007 rad on the tuning days and 0.053 rad on the test days (limit 0.15). On the test days the jump is -0.667 (-0.732 to -0.598) rad; receiver phases fitted on the tuning days leave -0.158 (-0.220 to -0.091) rad, a transmitter offset leaves -0.564 (-0.628 to -0.495) rad. The transmitter offset itself cannot be told from zero: -0.104 (-0.215 to 0.072) rad on the tuning days, 0.003 (-0.196 to 0.237) on the test days. These numbers do not separate the two causes. With labels that carry the radar's own angle, a pure transmitter offset equal to the jump of the tuning days (-0.585 rad) would read as receiver phases 0.33 rad apart between receivers 1 and 4 (measured: 0.385, 0.319 to 0.491). Removing those from the test days would leave -0.22 rad, at the edge of the measured interval, and both criteria would hold. The cause is open, and it can be both.

### One object per detection, test days (E1)

<p align="center"><img src="../reports/figures/real_errors.png" alt="Cumulative distribution of the absolute angle error against the labels for five estimators, raw and calibrated" width="780"></p>

*Share of the 6,768 test-day detections whose angle differs from the label by less than the value on the axis.*

| Estimator | Median difference from the labels, uncalibrated (deg) | Median difference from the labels, calibrated (deg) | 90th percentile, uncalibrated | 90th percentile, calibrated |
| --- | --- | --- | --- | --- |
| Angle FFT | 2.25 (1.82 to 2.96) | 2.46 (1.76 to 3.03) | 5.42 | 5.58 |
| MUSIC | 2.34 (1.85 to 2.91) | 2.24 (1.76 to 3.04) | 5.63 | 5.36 |
| ESPRIT | 2.20 (1.81 to 2.97) | 2.35 (1.75 to 3.03) | 5.63 | 5.77 |
| IAA | 2.47 (1.98 to 3.16) | 2.31 (1.83 to 3.11) | 5.58 | 5.61 |
| SBL | 2.49 (1.87 to 3.25) | 2.45 (1.82 to 3.65) | 5.60 | 5.60 |

The ten medians differ by at most 0.29 deg, well inside the intervals and far less than their distance from the labels. This says little about accuracy: if the labels carry the radar's own uncorrected angle, they favour the uncalibrated radar. The labels' other errors and the size of the objects also enter: a radar sees the strongest reflection of a car, not the point its label marks. Cars, the largest objects, have the largest calibrated medians (2.33 to 2.80 deg, pedestrians 2.16 to 2.28, cyclists 1.89 to 1.94). These data cannot separate the causes.

### Two objects, test days (E1)

<p align="center"><img src="../reports/figures/real_two_objects.png" alt="Share of measured object pairs separated against their label separation, for five estimators, raw and calibrated" width="620"></p>

*Two measured snapshots from different frames, scaled to equal power and added, 100 pairs per separation. The two can show the same road user at different times. A pair counts as separated when both estimates lie within half the separation of their labels. That rule is lenient, see the first point below the table.*

| Share of pairs separated | 6 deg | 8 deg | 10 deg | 12 deg | 14 deg | 16 deg | 20 deg |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Angle FFT, uncalibrated (baseline) | 0.00 | 0.00 | 0.07 | 0.28 | 0.45 | 0.55 | 0.82 |
| Angle FFT, calibrated | 0.00 | 0.01 | 0.08 | 0.30 | 0.44 | 0.58 | 0.82 |
| MUSIC, calibrated | 0.09 | 0.25 | 0.38 | 0.54 | 0.69 | 0.86 | 0.97 |
| ESPRIT, calibrated | 0.14 | 0.33 | 0.49 | 0.53 | 0.78 | 0.87 | 0.98 |
| IAA, calibrated | 0.08 | 0.28 | 0.42 | 0.58 | 0.72 | 0.87 | 0.96 |
| SBL, calibrated | 0.20 | 0.35 | 0.49 | 0.62 | 0.84 | 0.91 | 0.99 |

- **What the share means.** The rule is lenient: an answer that puts its two angles a little to each side of a single peak can pass it without telling two echoes apart. The angle FFT is no guide to how often that happens: it always reports two peaks, and at these separations the second is often a sidelobe far from both targets. That level was not computed. The shares show that the high-resolution methods land near both labels more often than the angle FFT. They do not show, above all at small separations, that two echoes were told apart.
- **High-resolution methods against the baseline.** At 10 deg SBL and ESPRIT separate 0.49 (0.39 to 0.59) of pairs, the uncalibrated angle FFT 0.07 (0.03 to 0.14). The four high-resolution methods lead the angle FFT at every separation from 6 deg up. At 4 deg and below no method separates more than 0.05.
- **Calibration.** On the same pairs, calibration raises the share in 27 of the 36 cases (four high-resolution methods, nine separations) and lowers it in 6. The largest gain is 0.15, for ESPRIT at 10 deg (0.34 (0.25 to 0.44) to 0.49 (0.39 to 0.59)). The intervals overlap, so this is a tendency, not a proof.
- **Against the simulation.** At 20 dB and 10 deg the simulation gives SBL 1.00, ESPRIT 1.00 and the angle FFT 0.29 (S4), so the measured rates are about half as high or less. Part of the gap comes from the scoring: at 10 deg an estimate may be 5 deg off its label, and 12 to 15 % of single detections already miss their label by more than that after calibration (17 % for the uncalibrated angle FFT). Real objects also spread over several reflections, and adding two snapshots doubles the noise power.
- **Maximum likelihood** is not in this table. It was added after the five methods of this evaluation were fixed (S15), and scoring it now would be a second look at the test days.

<p align="center"><img src="../assets/demo.gif" alt="Nine example pairs of added measured detections, from 20 down to 2 degrees apart, with the angles three methods report" width="760"></p>

*Left: one example pair per separation, from the tuning days (RD6), with the calibrated angle FFT spectrum; an illustration, no rate is read from it. Right: the calibrated rates of the test days. "Not separated" means that an estimate lies more than half the separation from its label, even when the spectrum shows two peaks. An answer outside the plotted range is not drawn.*

## 6.9 Which method where

| Situation (simulation unless stated) | Choice | Evidence |
| --- | --- | --- |
| Two targets closer than the beamwidth, one snapshot, 10 dB or more | Maximum likelihood on a small array; ESPRIT when time matters | 6.2: on the bound at 20 dB and 6 deg (1.33 deg against ESPRIT 2.44 and SBL 2.97); 1.5 ms per call against ESPRIT's 0.11 |
| The same at 0 dB or below | SBL, with little confidence | 6.2: every method is 3 to 7 times above the bound; SBL has the lowest RMSE (7.24 deg at 0 dB) |
| Coherent targets, several snapshots | Maximum likelihood, or MUSIC or ESPRIT with forward-backward smoothing | 6.2: all three resolve 4 deg |
| Moving targets, transmitters taking turns, one target per cell | Measured Doppler with the wrap hypothesis test | 6.3: 0.27 to 0.41 deg (90th percentile) at every speed to 24 m/s on both layouts |
| Gain, phase and coupling errors, pilots available | Gain-phase plus coupling, TX kron RX, from 3 pilots | 6.5: 0.40 to 0.43 deg against 3.1 to 3.8 deg without calibration |
| Bumper with an error that changes with angle | Calibration angles 2 deg apart or closer: the full matrix with a GP residual at 2 deg, the lookup table (simpler) from 1.5 deg | 6.6: at 2 deg spacing the GP residual 0.62 and 0.27 deg against the table's 0.83 and 0.52 on the tilted bumpers; at 1.5 deg the table 0.39 and 0.091; no method below 1.6 deg at 5 deg spacing |
| Two targets in one cell, speeds unknown | Joint maximum likelihood, one wrap count per target | 6.7: 1.00 on both layouts, 10 deg apart, whatever the speeds; ESPRIT inside the blocks (0.92 and 0.99 with speeds one span apart) when the block phases are not motion phases |
| One object per detection, recorded road scenes | Open: the labels cannot rank the methods for one object | 6.8: medians of 2.20 to 2.49 deg for every method, calibrated or not |
| Two measured objects added in one cell | SBL or ESPRIT with the calibration | 6.8: both angles within half the separation in 0.49 of pairs 10 deg apart, against 0.07 for the angle FFT; the share of a rule that separates nothing is not measured yet |

## 6.10 Limits of these results

- Sections 6.1 to 6.7 are simulations. The bumper is an analytic model with an assumed tilt, curvature and array-face reflection: it shows how calibration behaves against an error that changes with angle, not what a given bumper does.
- The partly calibrated and motion-phase studies assume zero elevation.
- Each bumper calibration point is repeated over 20 noise draws of one simulated bumper: the intervals cover the noise, not differences between bumpers.
- Run times come from MATLAB Online with 8 threads and depend on the machine.
- With one snapshot, results depend on the phase difference of the echoes. The resolution and accuracy studies draw it at random in every trial; S14 holds it fixed for one separation and SNR only.
- The recordings have no survey truth, one radar board and nine scored recordings. Their labels cannot be treated as an independent angle reference (6.8), the gains are fitted to them, and the motion phase is not corrected in the recorded snapshots. Their pairs are sums of two measured snapshots from different frames, and an earlier version of this project had already scored the same test days once.
- Every method is told that a pair holds two targets, and the rule for separated pairs is lenient (6.8). The share an answer without any separation would reach was not measured.
- The Wilson intervals treat the 100 pairs of a separation as independent. The pairs reuse detections of nine recordings, so the intervals are probably too narrow.
- The matching gate uses the azimuth of the uncalibrated angle FFT (within 1.5 to 4 m of the label, by class). It cuts off large errors and may favour that baseline in the single-object comparison.
