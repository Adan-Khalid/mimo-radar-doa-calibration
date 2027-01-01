# Research log

MIMO Radar DoA with Virtual Arrays and Calibration under Coupling and Bumper Effects

Literature, tools and data checked on 2026-12-07 before any code was written. Rules used: every journal or conference item was found on a page that was actually opened, and its DOI was checked in the Crossref API (`api.crossref.org/works/<DOI>`); abstracts were read on the publisher page, IEEE Xplore, OpenAlex, Semantic Scholar or arXiv. Items that could not be checked are marked. Summaries are paraphrased. Nothing below is a claim of novelty: open questions are written as candidate research questions.

## 1. Recent work closest to this repo

Recent publications on the four topics this repo touches, found through authors' publication lists where readable, Crossref author and topic queries, and arXiv listings, so they are samples. "Abstract read" means the abstract or paper was opened; "Crossref only" means only the record was checked, and nothing is said about content.

### 1.1 Partly calibrated arrays and high-resolution automotive MIMO imaging

| Item | DOI | Read |
| --- | --- | --- |
| Pesavento, Gershman, Wong, "Direction finding in partly calibrated sensor arrays composed of multiple subarrays", IEEE TSP, 2002 (RARE) | 10.1109/tsp.2002.801929 | Crossref only |
| Steffens, Pesavento, Pfetsch, "A compact formulation for the l2,1 mixed-norm minimization problem", IEEE TSP 66(6), 2018 (SPARROW) | 10.1109/tsp.2017.2788431 | abstract (arXiv 1606.07231) |
| Steffens, Pesavento, "Block- and rank-sparse recovery for direction finding in partly calibrated arrays", IEEE TSP 66(2), 2018 | 10.1109/tsp.2017.2770104 | abstract (arXiv 1702.05411) |
| Liu, Pesavento, "Blind phase-offset estimation in sparse partly calibrated arrays", IEEE SAM 2024 | 10.1109/sam60225.2024.10636507 | Crossref only |
| Liu, Deram, Ardah, Haardt, Pfetsch, Pesavento, "Gridless parameter estimation in partly calibrated rectangular arrays", ICASSP 2024 | 10.1109/icassp48485.2024.10446959 | abstract |
| Trinh-Hoang, Karam, Rachkov, Pesavento, "A sequential partial relaxation-based technique for automotive MIMO radar imaging", EUSIPCO 2023 | 10.23919/eusipco58844.2023.10289771 | full paper: measured TDM FMCW radar with 3 TX and 4 RX (12 virtual antennas), scored by the number of targets resolved |
| Schenck, Mestre, Pesavento, "Probability of resolution of MUSIC and g-MUSIC: an asymptotic approach", IEEE TSP 70, 2022 | 10.1109/tsp.2022.3178820 | Crossref only |
| Matter, Fischer, Pesavento, Pfetsch, "Ambiguities in DoA estimation with linear arrays", IEEE TSP 70, 2022 | 10.1109/tsp.2022.3200548 | Crossref only |
| Kahlert, Fei, Pesavento, Tebruegge, Gardill, "Cramer-Rao bound analysis for mixed-ADC direction of arrival estimation in two-dimensional arrays", IEEE JSTSP, 2025 | 10.1109/jstsp.2025.3609621 | abstract |
| Pesavento, Trinh-Hoang, Viberg, "Three more decades in array signal processing research", IEEE SPM, 2023 | 10.1109/msp.2023.3255558 | Crossref only |

Terms and experiments in this line of work: partly calibrated arrays, fully calibrated subarrays, phase offsets, blind phase-offset estimation, shift invariances, gridless and grid-based methods, partial relaxation, threshold region, probability of resolution, correlated sources, low sample size, ambiguities, the virtual array of TDM and CDM MIMO. Results are RMSE (with bias and spread) against separation, SNR and snapshots next to the CRB, probability of resolution, runtime, and measured automotive scenes scored by the number of targets resolved. The recent calibration papers found in this line are on ultrasonic arrays, not radar.

### 1.2 Bumper effects, MIMO radar calibration and TDM phase compensation

| Item | DOI | Read |
| --- | --- | --- |
| Lamoral Coines, Petrov, Syeda, Yarovoy, Aslan, "Electromagnetically informed DoA resolution analysis of bumper-integrated 77 GHz automotive MIMO radar", EuRAD 2026, 305-308 | 10.23919/EuRAD69232.2026.11747187 | abstract (section 3) |
| Petrov, Yarovoy, "Least squares calibration of MIMO radars with collocated arrays", EuRAD 2021 (2022) | 10.23919/eurad50154.2022.9784565 | abstract: least-squares calibration of the TX and RX arrays separately (gain-phase only, or with the full coupling matrix), on a commercial automotive radar; reported more accurate than virtual-array calibration and needing fewer observations |
| Petrov, Yarovoy, "Auto-calibration of automotive MIMO radars using simultaneous localisation and mapping", EuRAD 2021 (2022) | 10.23919/eurad50154.2022.9784485 | abstract: road signs and lights as calibration targets while driving (simulation) |
| Petrov, Yigit, Krasnov, Yarovoy, "Radar calibration by corner reflectors with mass-production errors", EuRAD 2021 (2022) | 10.23919/eurad50154.2022.9784534 | Crossref only |
| Yuan, Fioranelli, Yarovoy, "Vehicular-motion-based DOA estimation with a limited amount of snapshots for automotive MIMO radar", IEEE TAES 59(6), 2023 | 10.1109/taes.2023.3291335 | abstract: snapshots gathered from the vehicle's motion, measured data |
| Yuan, Li, Fioranelli, "Robust joint Doppler disambiguation and phase-compensated DOA estimation for FMCW-TDM MIMO radar", IEEE TRS, 2026 | 10.1109/trs.2026.3707122 | Crossref only |
| Prophet, Schmid, Lösch, "Joint angle and velocity estimation in an extended velocity unambiguity for TDM MIMO radars", EuRAD 2023 | 10.23919/eurad58043.2023.10289624 | abstract: an adapted transmit scheme and an algorithm that extend the unambiguous velocity, in simulation and measurement |
| Geng, Wang, Yang, Sun, Gini, Greco, "Joint velocity and angle estimation for single-cycle TDM MIMO automotive radar", Digital Signal Processing 153, 2024 | 10.1016/j.dsp.2024.104617 | Crossref only |
| Roldan, Lamberti, Fioranelli, Yarovoy, "Low complexity single-snapshot DoA estimation via Bayesian compressive sensing", IEEE RadarConf 2023 | 10.1109/radarconf2351548.2023.10149589 | Crossref only |
| Zhao, Aslan, Garcia-Tejero, Yarovoy, "Impact of subarray position errors in mm-wave MIMO automotive radar polarimetric phase calibration", URSI EMTS 2025 | 10.46620/ursiemts25/pxom1912 | Crossref only |
| Onat, Roldan, Fioranelli, Yarovoy, Aslan, "Dataset dependency of data-driven ML techniques in pattern prediction under mutual coupling", URSI AT-RASC 2024 | 10.46620/ursiatrasc24/jmta5770 | Crossref only |

Terms: bumper-integrated radar, embedded element patterns, physical effects in direction finding, electromagnetically informed DoA, separate TX and RX calibration, auto-calibration, single-snapshot DoA, Doppler disambiguation with phase compensation for TDM MIMO, dataset dependency of learned models.

### 1.3 Imperfections in subspace and sparse-array direction finding

Items from Crossref and arXiv.

| Item | DOI | Read |
| --- | --- | --- |
| Esfandiari, Vorobyov, "Enhanced standard ESPRIT for overcoming imperfections in DOA estimation", ICASSP 2021 | 10.1109/icassp39728.2021.9413726 | bibliographic page only |
| Esfandiari, Vorobyov, "Generalized framework to subspace-based DOA estimation", IEEE TSP, 2025 | 10.1109/tsp.2025.3615414 | Crossref only |
| Xu, Vorobyov, Yang, a transmit-beamspace DDMA automotive MIMO radar paper (exact title not recorded), IEEE TVT, 2022 | 10.1109/tvt.2021.3132886 | abstract (simulation) |
| Rajamaki, Koivunen, "Co-array MUSIC under angle-independent nonidealities", Asilomar 2020 | 10.1109/ieeeconf51394.2020.9443519 | Crossref only |
| Lindvall, Heino, Rajamaki, Valkama, Koivunen, "DoA estimation with sparse arrays: effects of antenna element patterns and nonidealities", IEEE RadarConf 2025 | 10.1109/radarconf2559087.2025.11205089 | abstract (arXiv 2511.23028): EM-simulated element patterns with coupling fed into MUSIC; angular RMSE against SNR and field of view |
| Belloni, Richter, Koivunen, manifold separation, IEEE TSP 2007 | 10.1109/TSP.2007.896115 | section 2.4 (K10) |

Terms: imperfections, angle-independent nonidealities, element patterns, manifold separation, field of view, subspace methods, sparse arrays. No 2020-2026 Crossref title with "calibration" was found for these authors.

### 1.4 Mutual coupling and transmit and receive gain-phase errors in MIMO radar

| Item | DOI | Read |
| --- | --- | --- |
| Aubry, De Maio, Lan, Rosamilia, "Adaptive radar detection and bearing estimation in the presence of unknown mutual coupling", IEEE TSP 71, 2023 | 10.1109/tsp.2023.3259551 | abstract (arXiv 2212.04261): symmetric Toeplitz coupling model, joint detection and bearing estimation |
| Lan, Rosamilia, Aubry, De Maio, Liao, "Adaptive target detection and DOA estimation with uniform rectangular arrays in the presence of unknown mutual coupling", IEEE TRS, 2023 | 10.1109/trs.2023.3289991 | Crossref only |
| Fang, Zhu, Gao, Lan, Zeng, Liu, "Direction-of-arrival estimation of coherent signals for uniform linear antenna arrays with mutual coupling in unknown nonuniform noise", IEEE TVT, 2022 | 10.1109/tvt.2021.3132673 | Crossref only |
| Lan, Rosamilia, Aubry, De Maio, Liao, "Single-snapshot angle and incremental range estimation for FDA-MIMO radar", IEEE TAES, 2021 | 10.1109/taes.2021.3083591 | Crossref only |
| Li, Jin, Zheng, Liao, Lv, "Transmit and receive array gain-phase error estimation in bistatic MIMO radar", IEEE AWPL, 2015 | 10.1109/lawp.2014.2354334 | record on the first author's publication page |

Terms: unknown mutual coupling, symmetric Toeplitz coupling, coherent signals, nonuniform noise, single snapshot, FDA-MIMO, transmit and receive gain-phase errors. None of the items seen is on automotive radar.

### 1.5 What this means for the experiments

- Report RMSE next to the CRB, **probability of resolution** (not only RMSE), runtime, and on measured data the number of objects resolved.
- Treat the MIMO virtual array as what it is: each transmitter's block is a calibrated subarray with an unknown phase offset (hardware, and the TDM motion phase). This is the partly calibrated array setting (1.1), and it connects to the separate TX and RX gain-phase models (1.2, 1.4).
- Model the bumper as a physical effect inside high-resolution direction finding, and calibrate it (Lamoral Coines et al. 2026 stop at the beamformer and resolution).
- Model coupling as symmetric Toeplitz on the physical arrays (Aubry et al. 2023; Sellone and Serra 2007), and ask how much a learned correction adds beyond it, against the amount of calibration data (dataset dependency: Onat et al. 2024).

## 2. Methods: references checked

### 2.1 Estimators

| Ref | Item | DOI | What it does / does not test |
| --- | --- | --- | --- |
| M1 | Schmidt, "Multiple emitter location and signal parameter estimation", IEEE TAP 34(3), 276-280, 1986 (MUSIC) | 10.1109/TAP.1986.1143830 | MUSIC for arbitrary arrays with a known response; asymptotic guarantees; no coherent sources, no single snapshot, no array errors |
| M2 | Roy, Kailath, "ESPRIT-estimation of signal parameters via rotational invariance techniques", IEEE TASSP 37(7), 984-995, 1989 | 10.1109/29.32276 | total least squares ESPRIT from two shifted identical subarrays; no gain or phase mismatch between the subarrays |
| M3 | Yardibi, Li, Stoica, Xue, Baggeroer, "Source localization and sensing: a nonparametric iterative adaptive approach based on weighted least squares", IEEE TAES 46(1), 425-443, 2010 (IAA) | 10.1109/TAES.2010.5417172 | hyperparameter-free; works with one snapshot and coherent sources; simulation only, no array errors, no CRB comparison |
| M4 | Roberts, Stoica, Li, Yardibi, Sadjadi, "Iterative adaptive approaches to MIMO radar imaging", IEEE JSTSP 4(1), 5-20, 2010 | 10.1109/JSTSP.2009.2038964 | IAA for colocated MIMO radar; numerical only; no TDM motion phase or calibration errors |
| M5 | Malioutov, Cetin, Willsky, "A sparse signal reconstruction perspective for source localization with sensor arrays", IEEE TSP 53(8), 3010-3022, 2005 (l1-SVD) | 10.1109/TSP.2005.850882 | grid sparsity solved by second-order cone programming, regularisation choice, variance against the CRB; simulation, no array errors |
| M6 | Wipf, Rao, "Sparse Bayesian learning for basis selection", IEEE TSP 52(8), 2153-2164, 2004 | 10.1109/TSP.2004.831016 | SBL properties (global minimum at the sparsest solution); not a DoA paper |
| M7 | Wipf, Rao, "An empirical Bayesian strategy for solving the simultaneous sparse approximation problem", IEEE TSP 55(7), 3704-3716, 2007 (M-SBL) | 10.1109/TSP.2007.894265 | many snapshots with a shared support; source localisation named as an application |
| M8 | Gerstoft, Mecklenbrauker, Xenaki, Nannuru, "Multisnapshot sparse Bayesian learning for DOA", IEEE SPL 23(10), 1469-1473, 2016 | 10.1109/LSP.2016.2598550 | SBL for DoA with the noise variance learned; compared with LASSO, beamforming and MUSIC; no array errors or measured data in the abstract |
| M9 | Zai Yang, Lihua Xie, Cishen Zhang, "Off-grid direction of arrival estimation using sparse Bayesian inference", IEEE TSP 61(1), 38-43, 2013 | 10.1109/TSP.2012.2222378 | first-order off-grid model; one or many snapshots; simulation only |
| M10 | Tropp, Gilbert, "Signal recovery from random measurements via orthogonal matching pursuit", IEEE TIT 53(12), 4655-4666, 2007 | 10.1109/TIT.2007.909108 | OMP guarantees for random matrices, which do not carry over to the highly correlated steering-vector grids of a small array (our reading) |
| M11 | Fortunati, Grasso, Gini, Greco, LePage, "Single-snapshot DOA estimation by using compressed sensing", EURASIP JASP 2014, art. 120 | 10.1186/1687-6180-2014-120 | single snapshot: LASSO, smoothed l0, SPICE, IAA against the Fourier beamformer; real sonar data; no MUSIC or ESPRIT |
| M12 | Liao, Fannjiang, "MUSIC for single-snapshot spectral estimation: stability and super-resolution", ACHA 40(1), 33-67, 2016 | 10.1016/j.acha.2014.12.003 | single-snapshot MUSIC on a Hankel (smoothed) matrix: exact recovery without noise and stability with noise |
| M13 | Kahlert, Xu, Fei, Gardill, Sun, "High-resolution DOA estimation using single-snapshot MUSIC for automotive radar with mixed-ADC allocations", IEEE SAM 2024 | 10.1109/SAM60225.2024.10636418 | single-snapshot MUSIC on an automotive line array, RMSE against the CRB; simulation only, no ESPRIT, IAA or sparse comparison |
| M14 | Heidenreich, Zoubir, "Computationally simple DOA estimation of two resolved targets with a single snapshot", ICASSP 2012 | 10.1109/ICASSP.2012.6288437 | single snapshot, two targets more than a beamwidth apart; reduces the beamformer's leakage bias; simulation |
| M15 | Heidenreich, Zoubir, "Fast maximum likelihood DOA estimation in the two-target case with applications to automotive radar", Signal Processing 93(12), 3400-3409, 2013 | 10.1016/j.sigpro.2013.03.009 | DOI and metadata checked; abstract could not be read |
| M16 | Ziskind, Wax, "Maximum likelihood localization of multiple sources by alternating projection", IEEE TASSP 36(10), 1553-1560, 1988 | 10.1109/29.7543 | Crossref record checked, paper not read; the function that `mimo.doa.ml` maximises over pairs |

### 2.2 Bounds and resolution

| Ref | Item | DOI | Use here |
| --- | --- | --- | --- |
| B1 | Stoica, Nehorai, "MUSIC, maximum likelihood, and Cramer-Rao bound", IEEE TASSP 37(5), 720-741, 1989 | 10.1109/29.17564 | deterministic (conditional) CRB; the bound for one snapshot |
| B2 | Stoica, Nehorai, "Performance study of conditional and unconditional direction-of-arrival estimation", IEEE TASSP 38(10), 1783-1795, 1990 | 10.1109/29.60109 | the unconditional (stochastic) CRB and how the two models relate |
| B3 | Stoica, Larsson, Gershman, "The stochastic CRB for array processing: a textbook derivation", IEEE SPL 8(5), 148-150, 2001 | 10.1109/97.917699 | derivation used for the many-snapshot bound |
| B4 | Yau, Bresler, "A compact Cramer-Rao bound expression for parametric estimation of superimposed signals", IEEE TSP 40(5), 1226-1230, 1992 | 10.1109/78.134484 | compact deterministic CRB for several sources |
| B5 | Rife, Boorstyn, "Single tone parameter estimation from discrete-time observations", IEEE TIT 20(5), 591-598, 1974 | 10.1109/TIT.1974.1055282 | closed form for one source on a line array (angle plays the role of frequency): the unit test of the bound code |
| B6 | Smith, "Statistical resolution limits and the complexified Cramer-Rao bound", IEEE TSP 53(5), 1597-1609, 2005 | 10.1109/TSP.2005.845426 | resolution limit from the CRB on the separation; scales as SNR to the minus 1/4 |
| B7 | Zhi Liu, Nehorai, "Statistical angular resolution limit for point sources", IEEE TSP 55(11), 5521-5527, 2007 | 10.1109/TSP.2007.898789 | resolution limit from a detection test; proportional to the square root of the CRB on the separation |

Note: the stochastic CRB assumes random Gaussian sources and is the wrong bound for a single snapshot; the deterministic bound treats amplitudes as unknown constants and can be evaluated at one snapshot (confirmed against the equations of B1 and B4 in `src/+mimo/+bounds/`; the B5 closed form is a unit test).

### 2.3 Coherent sources

| Ref | Item | DOI | Use here |
| --- | --- | --- | --- |
| C1 | Shan, Wax, Kailath, "On spatial smoothing for direction-of-arrival estimation of coherent signals", IEEE TASSP 33(4), 806-811, 1985 | 10.1109/TASSP.1985.1164649 | forward spatial smoothing |
| C2 | Pillai, Kwon, "Forward/backward spatial smoothing techniques for coherent signal identification", IEEE TASSP 37(1), 8-15, 1989 | 10.1109/29.17496 | forward-backward smoothing: K coherent sources with at most 3K/2 sensors |

### 2.4 Array imperfections and calibration

| Ref | Item | DOI | What it assumes / does not test |
| --- | --- | --- | --- |
| K1 | Paulraj, Kailath, "Direction of arrival estimation by eigenstructure methods with unknown sensor gain and phase", ICASSP 1985, vol. 10, 640-643 | 10.1109/ICASSP.1985.1168341 | gain and phase corrected from the covariance structure; simulation; no coupling |
| K2 | Weiss, Friedlander, "Eigenstructure methods for direction finding with sensor gain and phase uncertainties", CSSP 9(3), 271-300, 1990 | 10.1007/BF01201215 | joint DoA and per-sensor gain and phase, no known sources (self-calibration); no coupling |
| K3 | Friedlander, Weiss, "Direction finding in the presence of mutual coupling", IEEE TAP 39(3), 273-284, 1991 | 10.1109/8.76322 | joint DoA, gain, phase and coupling from signals of opportunity; numerical only |
| K4 | Zhongfu Ye, Chao Liu, "On the resiliency of MUSIC direction finding against antenna sensor coupling", IEEE TAP 56(2), 371-380, 2008 | 10.1109/TAP.2007.915461 | auxiliary end sensors make MUSIC nearly immune to unknown coupling on a line array; estimates coupling coefficients |
| K5 | Zhongfu Ye, Jisheng Dai, Xu Xu, Xiaopei Wu, "DOA estimation for uniform linear array with mutual coupling", IEEE TAES 45(1), 280-288, 2009 | 10.1109/TAES.2009.4805279 | coupling-robust DoA without calibration sources (GEESE-based); no gain or phase errors |
| K6 | Sellone, Serra, "A novel online mutual coupling compensation algorithm for uniform and linear arrays", IEEE TSP 55(2), 560-573, 2007 | 10.1109/TSP.2006.885732 | joint DoA and complex symmetric Toeplitz coupling by alternating minimisation, no calibration sources; line arrays only |
| K7 | Fuhrmann, "Estimation of sensor gain and phase", IEEE TSP 42(1), 77-87, 1994 | 10.1109/78.258123 | ML gain and phase with a known field covariance, with CRBs; not self-calibration |
| K8 | Boon Chong Ng, Chong Meng Samson See, "Sensor-array calibration using a maximum-likelihood approach", IEEE TAP 44(6), 827-835, 1996 | 10.1109/8.509886 | ML calibration of gain, phase, coupling and positions from sources at known angles, with CRBs: the reference for pilot calibration |
| K9 | Weiss, Friedlander, "Array shape calibration using sources in unknown locations - a maximum likelihood approach", IEEE TASSP 37(12), 1958-1966, 1989 | 10.1109/29.45542 | joint DoA and sensor positions; needs a good start |
| K10 | Belloni, Richter, Koivunen, "DoA estimation via manifold separation for arbitrary array structures", IEEE TSP 55(10), 4800-4810, 2007 | 10.1109/TSP.2007.896115 | measured array response written as a sampling matrix times a Vandermonde vector; analyses errors from noisy calibration data and truncation |
| K11 | Landmann, Del Galdo, "Efficient antenna description for MIMO channel modelling and estimation", 7th European Conference on Wireless Technology, Amsterdam, 2004, pp. 217-220 (EADF) | no Crossref DOI | interpolation of a measured antenna response in angle (Fourier description); record read on a mirror of the IEEE entry only, cite without a DOI |
| K12 | Landmann, Kaske, Thoma, "Impact of incomplete and inaccurate data models on high resolution parameter estimation in multidimensional channel sounding", IEEE TAP 60(2), 557-573, 2012 | 10.1109/TAP.2011.2173446 | how calibration errors bias high-resolution estimates; not the EADF source |
| K13 | Zhang-Meng Liu, Chenwei Zhang, Philip S. Yu, "Direction-of-arrival estimation based on deep neural networks with robustness to array imperfections", IEEE TAP 66(12), 7315-7327, 2018 | 10.1109/TAP.2018.2874430 | learned DoA robust to simulated imperfections; no measured array, no CRB in the abstract |
| K14 | Vasanelli, Roos, Durr, Schlichenmaier, Hugler, Meinecke, Steiner, Waldschmidt, "Calibration and direction-of-arrival estimation of millimeter-wave radars: a practical introduction", IEEE APM 62(6), 34-45, 2020 | 10.1109/MAP.2020.2988528 | tutorial from measured mmWave radar data to angle, including calibration |
| K15 | Heidenreich, Zoubir, Rubsamen, "Joint 2-D DOA estimation and phase calibration for uniform rectangular arrays", IEEE TSP 60(9), 4683-4693, 2012 | 10.1109/TSP.2012.2203125 | least-squares phase autocalibration with joint DoA; handles the phase-angle ambiguity |

Note on the coupling model: Sellone and Serra name a complex symmetric Toeplitz coupling matrix in their abstract; neither Ye abstract names the banded symmetric Toeplitz model explicitly. Which paper the banded model is credited to is checked in the full text before the docs cite it.

### 2.5 Automotive MIMO radar and TDM

| Ref | Item | DOI | Use here |
| --- | --- | --- | --- |
| A1 | Bechter, Roos, Waldschmidt, "Compensation of motion-induced phase errors in TDM MIMO radars", IEEE MWCL 27(12), 1164-1166, 2017 | 10.1109/LMWC.2017.2751301 | the TDM motion phase and its removal, on simulated and measured data; no estimator comparison |
| A2 | Engels, Heidenreich, Wintermantel, Stacker, Al Kadi, Zoubir, "Automotive radar signal processing: research directions and practical challenges", IEEE JSTSP 15(4), 865-878, 2021 | 10.1109/JSTSP.2021.3063666 | survey with a multi-target MIMO model and series-sensor data |
| A3 | Engels, Heidenreich, Zoubir, Jondral, Wintermantel, "Advances in automotive radar: a framework on computationally efficient high-resolution frequency estimation", IEEE SPM 34(2), 36-46, 2017 | 10.1109/MSP.2016.2637700 | high-resolution estimation in the Fourier domain on series-sensor data |
| A4 | Patole, Torlak, Wang, Ali, "Automotive radars: a review of signal processing techniques", IEEE SPM 34(2), 22-35, 2017 | 10.1109/MSP.2016.2628914 | review |
| A5 | Sun, Petropulu, Poor, "MIMO radar for advanced driver-assistance systems and autonomous driving: advantages and challenges", IEEE SPM 37(4), 98-117, 2020 | 10.1109/MSP.2020.2978507 | review of virtual arrays and angular resolution |
| A6 | Li, Stoica, "MIMO radar with colocated antennas", IEEE SPM 24(5), 106-114, 2007 | 10.1109/MSP.2007.904812 | colocated MIMO review |
| A7 | Liu, Fuchs, Horn, Gardill, "Effects of target displacement on single-snapshot DOA estimation in automotive radar", IEEE WiSNeT 2021, 59-62 | 10.1109/WiSNeT51848.2021.9414108 | two-target error grows with the range and speed offset inside one cell |

### 2.6 Comparisons on measured or automotive data (closest prior work for the estimator study)

| Ref | Item | DOI | Methods | Measured data | Metrics | Not reported |
| --- | --- | --- | --- | --- | --- | --- |
| P1 | Wu, Li, Hou, Lou, "A real-time super-resolution DoA estimation algorithm for automotive radar sensor", IEEE Sensors J. 24(22), 37947-37961, 2024 | 10.1109/JSEN.2024.3462350 | an OMP-aided ML method, MUSIC, ESPRIT (simulation); FFT, MUSIC (hardware) | TI AWR2243BOOST lab tests | RMSE vs SNR, time | CRB, resolution probability, IAA |
| P2 | Luo et al., "Online sparse DOA estimation based on sub-aperture recursive LASSO for TDM-MIMO radar", Remote Sensing 14(9), 2133, 2022 | 10.3390/rs14092133 | beamforming, IAA, LASSO, recursive LASSO | 77 GHz TDM-MIMO with corner reflectors | RMSE vs SNR with the CRB (simulation), runtime, error against reflectors | MUSIC, ESPRIT, resolution probability |
| P3 | Zhang et al., "An ADMM-qSPICE-based sparse DOA estimation method for MIMO radar", Remote Sensing 15(2), 446, 2023 | 10.3390/rs15020446 | beamforming, IAA, ADMM-LASSO, qSPICE | 77 GHz 12 x 16 MIMO car park | RMSE with the CRB (simulation), width, runtime | MUSIC, ESPRIT |
| P4 | Zheng, Sun, Liu, Chen, Li, "Interpretable and efficient beamforming-based deep learning for single-snapshot DOA estimation", IEEE Sensors J. 24(14), 22096-22105, 2024 | 10.1109/JSEN.2023.3338575 | Bartlett, IAA, CNN, MLP, a learned MPDR | TI cascaded radar (references from IAA on the full aperture) | RMSE, hit rate vs separation, time | MUSIC, ESPRIT, CRB |
| P5 | Fuchs, Gardill, Lubke, Dubey, Lurz, "A machine learning perspective on automotive radar direction of arrival estimation", IEEE Access 10, 6775-6797, 2022 | 10.1109/ACCESS.2022.3141587 | learned models against baselines including ML (abstract only) | data from more than 400 automotive sensors | error, resolution of close targets | not checked (full text blocked) |

In this search (Crossref, OpenAlex, Semantic Scholar, web; IEEE Xplore full text blocked) no 2019-2026 paper was found that compares MUSIC, ESPRIT, IAA and a sparse method together on measured automotive array data with intervals and next to the CRB. This is a sample, not an exhaustive search.

## 3. Bumper and radome

### 3.1 Papers on bumpers and radomes and angle estimation at 76 to 81 GHz

| Ref | Item | DOI | Read | What it models and reports |
| --- | --- | --- | --- | --- |
| RB1 | Vasanelli, Baur, Nezadal, Gulan, Steiner, Waldschmidt, "Characterization of a mm-wave automotive radar with a low-RCS MIMO antenna system", IEEE CAMA 2018 | 10.1109/CAMA.2018.8530536 | full text (author copy) | measured 3 TX x 4 RX radar behind a painted polycarbonate sample 2.89 mm thick, 10 mm away, stepped in 0.5 mm; names multiple reflections between circuit board and bumper as the cause; DoA error over plus or minus 60 degrees plotted on a plus or minus 4 degree axis, with outliers of 3.8 and -7.2 degrees named in the text; mitigation by low-RCS antennas, no calibration |
| RB2 | Vasanelli, Bogelsack, Waldschmidt, "A complex low-RCS antenna system for the placement of mm-wave automotive radars behind car bumpers", EuCAP 2018 | 10.1049/cp.2018.0552 | full text | bumper layers with relative permittivity 2 to 8; metal particles in coatings; multiple reflections |
| RB3 | Vasanelli, Bogelsack, Waldschmidt, "Reducing the radar cross section of microstrip arrays using AMC structures for the vehicle integration of automotive radars", IEEE TAP 66(3), 2018 | 10.1109/TAP.2018.2794410 | abstract | multiple reflections may cause wrong DoA |
| RB4 | Suzuki, Yamano, Miyake, Kitamura, "Bias angle error self-correction for automotive applications using phased array radars installed behind bumpers", IEEE ICMIM 2017, 155-158 | 10.1109/ICMIM.2017.7918880 | abstract | angle-dependent bias from metallic paint; self-built correction table with Gaussian-process MCMC, no known-angle targets |
| RB5 | Buitrago, Blanch, Romeu, "Automotive radar and radome calibration to improve the direction of arrival detection performance", EuCAP 2018 | 10.1049/cp.2018.0539 | abstract | calibrate radar and radome emblem together |
| RB6 | Schwarz, Linder, Riekenbrauck, Bord, Waldschmidt, "Effects of bumper integration on low-, mid-, and high-resolution imaging radars", EuCAP 2024 | 10.23919/EuCAP60739.2024.10501513 | abstract | measured; calibrated once without bumper; with a muddy bumper DoA error 0.2, 0.8 and 22 degrees for high-, mid- and low-resolution sensors; recalibration needed after a bumper change or paint job |
| RB7 | Lamoral Coines, Petrov, Syeda, Yarovoy, Aslan, EuRAD 2026 (title in section 1.2) | 10.23919/EuRAD69232.2026.11747187 | abstract | full-wave embedded element patterns of a 77 GHz 2 TX x 4 RX patch array behind a painted bumper in a virtual-array model with a conventional beamformer; larger standoff shrinks the resolvable region from about plus or minus 30 to plus or minus 20 degrees; required two-target separation shifts by up to about 1 degree; no calibration |
| RB8 | Bobaru, Nafornita, Copacean, Vesa, Skutek, "Contributions to unsupervised online misalignment detection and bumper error compensation for automotive radar", Sensors 23(15), 6785, 2023 | 10.3390/s23156785 | full text | real drive data; bumper error as an angle-dependent lookup curve learned online from stationary targets; residual mean absolute azimuth error 0.20 degrees (0.32 for the earlier method) |
| RB9 | Dash, Parikh, Modi, Mukherjee, VR, SaiDeepak, Dhoot, "Performance evaluation of automotive radar in the presence of bumper with multiple paint layers using bidirectional loss model", EuCAP 2021 | 10.23919/EuCAP51087.2021.9411167 | abstract | physical-optics model of a curved painted bumper; two-way loss 4.6 dB with one paint layer, 8.8 dB with five |
| RB10 | Modi, Kumar, Mukherjee, "Design of wideband and wide-angle matching bumper to improve automotive radar performance", IEEE Sensors Letters 8(5), 2024 | 10.1109/LSENS.2024.3392431 | abstract | matching layers: SNR gain 2.21 to 8.69 dB over 0 to 65 degrees |
| RB11 | van de Ven, Haddadi, Alayon Glazunov, "Shaped radome for wide-angle mmWave automotive RADAR", IEEE ISAP 2023 | 10.1109/ISAP57493.2023.10388563 | full text (CC BY) | the industry standard is a flat half-wave cover; it narrows the 5 dB beamwidth from 166 to 128 degrees with 4.4 dB ripple |
| RB12 | Chen, Gourova, Krasnov, Yarovoy, "The influence of the water-covered dielectric radome on 77GHz automotive radar signals", EuRAD 2017, 139-142 | 10.23919/EURAD.2017.8249166 | abstract | plane-wave layered model against a full-wave model with near field against measurement: the same "analytic, full-wave, measured" structure this repo can only partly follow |
| RB13 | Ikram, Ali, Wang, "Joint antenna-array calibration and direction of arrival estimation for automotive radars", IEEE RadarConf 2016 | 10.1109/RADAR.2016.7485216 | abstract | joint calibration and DoA without training data, 4-element radar |
| RB14 | Texas Instruments, "mmWave Radar Radome Design Guide", SWRA705, 2021 (no DOI) | none | full text | measured at 62 GHz; flat-cover path length grows with angle and raises angle error; boresight-only phase calibration shifts the error curve to zero at boresight but does not flatten it; half-wave thickness and distance rules (Eq. 3 to 5) |
| RB15 | Heuel, Koppel, Ahmed, "Evaluating 77 to 79 GHz automotive radar radome emblems", Microwave Journal, January 2018 (trade article) | none | full text | angular accuracy must be well below 1 degree at long range; factory calibration stops being valid behind another radome |

Calibration approaches seen: calibrate radar and cover together (RB5, RB6); store a measured response per angle and estimate against it (K14); boresight-only channel calibration (RB14); correction tables learned from field data (RB4, RB8); joint calibration and DoA (RB13); or avoid the error in hardware (RB1 to RB3, RB10, RB11).

### 3.2 Material and geometry values at about 77 GHz

| Quantity | Value | Source |
| --- | --- | --- |
| Polypropylene-blend bumper plastic, complex permittivity 60 to 90 GHz | real part 2.23 to 3.25 (more talc, higher); loss tangent about 0.0005 to 0.011 (computed from the tables) | Emilsson, "Radar transparency and paint compatibility: a study of automobile bumper and bumper-skin complex permittivities for 77GHz microwaves", diploma work, Chalmers with Volvo Cars, 2017, Table 5 (thesis, no DOI; cite, do not redistribute) |
| Bumper plastic thickness | 3.41 to 3.58 mm (thesis samples); 2.8 and 2.89 mm (RB1, RB2) | Emilsson Table 2; RB1; RB2 |
| Polypropylene sheet check value | relative permittivity about 2.47 at 76.5 GHz, 2.92 mm sheet, transmission phase about -153 degrees against air | Rohde & Schwarz application page "Characterizing polymer material properties for automotive applications" (undated). The single-pass excess phase, 2 pi d (sqrt(eps_r) - 1) / lambda_0, gives 153.3 degrees: a unit test for the slab code |
| Clear coat | 25 to 30 um, relative permittivity about 3.5 | Emilsson Fig. 1 and Sec. 4.4.2 (citing Schnabel et al. 2012) |
| Base coat with aluminium flakes | 10 to 25 um, relative permittivity about 37 to 49, low loss | Emilsson Tables 7 and 8 |
| Base coat, solid colour | 3.22 - j0.007 (low loss) or 5.99 - j1.609 (lossy) | Emilsson Table 8 |
| Primer | 4 to 25 um; fitted values called non-physical by the author | Emilsson Table 6 |
| Sensor to bumper distance | 10 to 12 mm (RB1); rule D = n lambda_0 / 2 (RB14 Eq. 5) | RB1, RB14 |
| Half-wave thickness rule | t = n lambda_m / 2 with lambda_m = lambda_0 / sqrt(eps_r); about 1.23 mm per half wave for eps_r 2.5 at 77 GHz (computed); the matched frequency rises with incidence angle | RB14 Eq. 3 and 4; Orfanidis Sec. 5.5 and 8.3 |
| Tilt | no openly readable source with production values found | (gap: tilt is a swept parameter here, not a claimed typical value) |

No public dataset of measured 77 GHz bumper transmission amplitude and phase against angle was found.

### 3.3 Analytic methods to cite

- S. J. Orfanidis, *Electromagnetic Waves and Antennas* (2016 edition, free online; live site unavailable, read from archived copies): Sec. 5.1 to 5.5 (single and half-wave slabs), Sec. 6.1 (multilayer structures), Sec. 7.2 to 7.4 and 8.1 to 8.3 (oblique incidence, TE and TM, the transfer matrix, Eq. 8.2.8).
- D. J. Kozakoff, *Analysis of Radome-Enclosed Antennas*, 2nd ed., Artech House, 2010 (ISBN 978-1-59693-441-2): boresight error (Sec. 1.2.1), insertion loss (1.2.6), wall transmission (5.1), half-wave wall (5.3.1).
- Burks, Graf, Fahey, "A high-frequency analysis of radome-induced radar pointing error", IEEE TAP 30(5), 947-955, 1982, doi 10.1109/TAP.1982.1142914 (abstract): receive-mode rays, direct transmission plus one interior reflection, wall treated as locally flat. This is the model class used here.
- Paris, "Computer-aided radome analysis", IEEE TAP 18(1), 7-15, 1970, doi 10.1109/TAP.1970.1139614 (abstract).

## 4. Tools

### 4.1 Full-wave simulation of the bumper (considered, not used)

- Commercial method-of-moments antenna solvers mesh the dielectric volume with a dense matrix; a vendor example for an 8 x 8 array at 28 GHz needs about 49 GB. A full 8-element array behind a 3 mm slab is probably beyond this laptop; a reduced case (one or two elements) may fit.
- The dielectric models checked cap the loss tangent at 0.03, so the lossy paints above cannot be entered as measured.
- Results from such a model could not be reproduced by a visitor without the same licence.

Consequence: the bumper results come from the analytic model.

### 4.2 Checking the estimators

Every estimator is checked against closed forms and noise-free cases in `tests/`; no third-party implementation is used as a reference.

## 5. The radar board and the recordings

### 5.1 AWR1843BOOST antenna layout (for the 3 TX x 4 RX simulation)

Source: TI, "xWR1843 Evaluation Module (xWR1843BOOST) Single-Chip mmWave Sensing Solution" user's guide, SPRUIM4B, section 2.7 and Figure 10 (https://www.ti.com/lit/pdf/spruim4), read directly. Receivers RX1 to RX4 in one row half a wavelength apart (with a dummy element at each end); TX1 to TX2 one wavelength across, TX2 to TX3 one wavelength across; TX2 raised half a wavelength. In units of d = lambda/2:

| Element | Azimuth (d) | Elevation (d) |
| --- | --- | --- |
| RX1 to RX4 | 0, 1, 2, 3 | 0 |
| TX1 | 0 | 0 |
| TX2 | 2 | 1 |
| TX3 | 4 | 0 |

Virtual array (sum of positions; rule in TI app note SWRA554A, "MIMO Radar", section 3): TX1 gives azimuth 0 to 3, TX3 gives 4 to 7 (an 8-element line), TX2 gives 2 to 5 raised by d. SWRA554A Figure 6 shows the same pattern; the mmWave SDK 3.6 user guide asks for 12 complex channel corrections on xwr1843 ("4 Rx and 3 Tx"). The same guide documents a calibration procedure with a strong reflector (`measureRangeBiasAndRxChanPhase`, `compRangeBiasAndRxChanPhase`), and the SDK's angle chain applies Doppler (motion) compensation. TI's traffic-monitoring design guide TIDUD31B (section 4.4.1.1) gives the two-hypothesis correction for a wrapped speed with 2 transmitters and warns that antenna phase errors spoil it, recommending channel calibration.

### 5.2 Which transmitters the recordings use

The recordings use 2 transmitters, 8 virtual antennas, azimuth only. The authors do not say which physical pair was used (dataset GitHub issue #9: the author does not remember; issue #18 open). The documented 4d spacing with no height step matches TX1 and TX3 of the board (an inference). My FMCW chain's angle checks against labels support a uniform 0 to 7d line. Checked on the tuning days by fitting both geometry hypotheses (TX1+TX3 on one line, or TX1+TX2 with the second half shifted and raised) to strong single-object detections in the real-data calibration study; the fit of each is in `reports/real/tuning_checks.json`.

### 5.3 Motion compensation in the recordings

The dataset documents say nothing about compensation; the files are described as raw ADC. The authors' own MATLAB processing (repository `mmWave-radar-signal-processing-and-microDoppler-classification`, `generate_ra_3dfft.m`, `utils/angle_estim_dets.m`, read directly) multiplies the TX2 channels by half the Doppler phase step after the Doppler FFT and also tries the sign-flipped hypothesis, following A1. So the stored data is most likely uncompensated (an inference), which makes my FMCW chain's finding (the textbook correction worsens angles against labels) a real open question for this project (section 7).

### 5.4 Labels

From the RAMP-CNN paper (abstract and summary; the full text was not read) and the authors' answers in dataset issues #11 and #12: labels come from a camera detector with monocular depth, manually corrected; no accuracy figure is given; errors likely grow with distance; no speed ground truth. Any angle error measured against these labels therefore contains the labels' own error, which cannot be separated from the radar's. On the tuning days the uncalibrated angle FFT has a median error of 1.25 deg against them (`reports/real/tuning_selection.csv`).

## 6. Similar public repositories (light survey, 12 repos)

Stars and dates from the GitHub API on 2026-12-07. "Not found" means not found in the files checked.

| Repo | Language, licence | What it implements | Tests | CRB | Measured data |
| --- | --- | --- | --- | --- | --- |
| morriswmz/doatools.py | Python, MIT | MVDR, MUSIC, root-MUSIC, ESPRIT, l1 sparse, coarray MUSIC; gain, phase, position and coupling perturbations | yes, incl. CRB tests | stochastic and deterministic | not found |
| morriswmz/doa-tools | MATLAB, MIT | MATLAB predecessor of the above | minimal | yes | not found |
| LCAV/pyroomacoustics (doa) | Python, MIT | acoustic DoA (SRP-PHAT, MUSIC, CSSM, WAVES, TOPS, FRIDA) | yes, with CI | not found | simulated rooms |
| petotamas/pyArgus | Python, GPL-3.0 | beamforming; Bartlett, Capon, MEM, MUSIC | demo scripts | not found | not found |
| zhiim/doa_py | Python, MIT | MUSIC, root-MUSIC, ESPRIT, OMP, l1-SVD, smoothed MUSIC; position and coupling errors | not found | not found | no |
| lewsilver/radar_doa | MATLAB, none | DBF, Capon, IAA, MUSIC, DML, ESPRIT, OMP, FOCUSS, ISTA | no | no | no |
| jsdaiustc/rootSBL | MATLAB, none | root sparse Bayesian learning (off-grid) | no | no | no |
| ShlezingerLab/SubspaceNet | Python, none | learned covariance for root-MUSIC and ESPRIT with coherent sources | no | not found | synthetic |
| PreSenseRadar/OpenRadar | Python, Apache-2.0 | TI raw ADC reading, CFAR, 2- and 3-TX Doppler compensation, Bartlett, Capon, MUSIC, 12-channel azimuth and elevation | minimal | not found | sample data |
| Xiangyu-Gao/mmWave-radar-signal-processing-and-microDoppler-classification | MATLAB and Python, MIT | AWR1843 2-TX chain with two-hypothesis TDM compensation, MUSIC | no | no | yes (AWR1843) |
| DingdongD/TDMA-MIMO | MATLAB, none | TDM-MIMO simulator; FFT, MUSIC, IAA, l1-SVD, ANM; Doppler compensation | no | not found | simulated |
| azinke/mmwave-calibrate | Python, MIT | coupling, phase and amplitude and frequency calibration for a TI cascade board from a corner reflector | no | no | yes |

What the strongest of them include: an installable package with one estimator interface; unit tests including tests of the bound itself; CI; deterministic and stochastic CRB; explicit gain, phase, position and coupling models; TDM compensation for 2 and 3 transmitters; reflector-style channel calibration.

Not found in this sample: calibration of gain, phase and coupling estimated on measured TDM-MIMO recordings and scored on held-out recordings; a bumper or radome model tied to DoA error; intervals on measured-data DoA errors; the CRB next to measured errors. A wider search on 2026-12-09 with generic keywords found none of these either; that is still a sample, not all public code.

## 7. Early checks (scratch code, not kept)

These were quick checks with scratch code before the repository code existed. Their outputs were not kept, so only what they showed is recorded here; every number reported elsewhere comes from the studies in `studies/`.

### 7.1 Snapshots from real detections

Two tuning-day recordings (2019_04_30_mlms000, 2019_04_09_pms1000), every sixth frame, my FMCW processing chain at commit [`c01a274`](https://github.com/Adan-Khalid/fmcw-radar-pipeline/commit/c01a274) with its final settings, 8-channel snapshot taken at each detected range-Doppler cell.

- Extraction was fast enough to process every third tuning frame and every test frame in well under an hour.
- The mean power per virtual channel showed the same receiver pattern in both transmitter halves.
- The residual phase per channel after removing the labelled angle repeated the receiver pattern in both halves, and the step between the two transmitter halves was small.
- The TX2-minus-TX1 residual phase followed the measured radial speed far less than an uncorrected motion phase would (about 0.19 rad per m/s, 4 pi v T_chirp / lambda, for a transmitter firing 60 us later).

Reading at the time (a hypothesis): the per-channel errors look like receiver gain and phase mismatch, a structure the Kronecker model captures. My FMCW chain's "-0.67 rad offset between the TX1 and TX2 halves" was measured as the phase jump between virtual antennas 4 and 5, which are receiver 4 of TX1 and receiver 1 of TX2; with the receiver phases above, most of that jump comes from the receivers rather than from TX2. That would also explain why removing it from the whole TX2 half made angles worse. A blind (label-free) check from the lag-one covariance terms was too noisy on this scene mix, so blind calibration needs a per-snapshot method rather than a covariance average.

To be tested on all tuning days by the receiver-mismatch study (`studies/real_receiver_mismatch.m`, RD5 in [EXPERIMENTS.md](EXPERIMENTS.md)), with criteria fixed before the run. Both criteria hold: on the test days, receiver phases fitted on the tuning days bring the jump from -0.67 to -0.16 rad. Note added in v1.0.1: the criteria do not separate the two causes when the labels carry the radar's own angle, so this reading is withdrawn ([DECISIONS.md](DECISIONS.md), D13).

### 7.2 Analytic bumper model

Generic placeholder material (relative permittivity 2.4, loss tangent 0.003, 3.0 and 3.2 mm thick), 8 antennas, ground-plane reflection -0.6, two round trips. A flat bumper parallel to the array gave exactly zero angle error (as the physics requires: every antenna gets the same complex factor). Tilted by 5 or 10 degrees, the bounce wave returned from a shifted angle and the angle-FFT error reached several degrees at worst over plus or minus 60 degrees. The model therefore needs tilt and curvature to say anything, and its material values must come from published measurements (section 3).

### 7.3 Single-snapshot resolution, 8 antennas

Two equal sources with random phases, one snapshot, 100 trials per point, quick implementations, at about half the Rayleigh limit (about 14 degrees for 8 antennas). At 20 dB, MUSIC with forward-backward smoothing (subarray 6) and IAA resolved most pairs and the angle FFT almost none; at 10 dB both resolved fewer than half. The quickly written SBL scored like the FFT, which pointed to its settings (noise variance, iterations), not to the method; it was tuned and tested before any comparison. Study ranges chosen from this: separations 2 to 16 degrees, SNR 0 to 30 dB.

## 8. Closest prior work and candidate research questions

Each line: the closest work found, what it does not test as far as the sources read show, and the candidate question this repo tests. The searches were samples (IEEE Xplore full text was blocked, several lab pages unreadable).

1. **Bumper error and its calibration with high-resolution methods.** Closest: Lamoral Coines et al. 2026 (RB7: full-wave bumper patterns, conventional beamformer, resolution, no calibration, abstract only); Vasanelli et al. 2018 (RB1: measured error, hardware mitigation); Schwarz et al. 2024 (RB6: measured, recalibration needed); RB14 (boresight-only calibration does not flatten the error). *Candidate question:* behind a tilted painted bumper (analytic model with published material values), how much of the angle error of each of five estimators does an angle-independent calibration remove, how much remains because the error depends on angle, and how much an angle-dependent calibration recovers on held-out angles?
2. **Calibrate the virtual array, or the transmit and receive arrays separately?** Closest: Petrov and Yarovoy 2022 (separate TX and RX least squares on a commercial radar); Li et al. 2015 (bistatic MIMO). *Candidate question:* on the public UW recordings, with labelled road users as pilots on the tuning days, does the structured TX/RX model reach the same test-day error as an unstructured 8-channel calibration, and with how many pilots?
3. **The TDM virtual array as a partly calibrated array.** Closest: Pesavento et al. 2002, Steffens and Pesavento 2018, Liu and Pesavento 2024 (partly calibrated arrays, blind phase offsets); Bechter et al. 2017 and Yuan et al. 2026 (TDM phase compensation). *Candidate question:* when each transmitter's block is a calibrated subarray with an unknown offset (hardware, or the motion phase of a wrapped speed), how do offset-robust estimators (RARE, ESPRIT with shifts inside each block) compare with calibrating the offset, as speed and SNR vary, and what does the CRB with the offset as an unknown say about the price of robustness?
4. **Resolution on a small measured array.** Closest: P1 to P5 (each covers part of the method set; none reports probability of resolution for MUSIC, ESPRIT, IAA and a sparse method together on measured data with intervals and the CRB); Schenck et al. 2022 (asymptotic probability of resolution). *Candidate question:* what is the probability of resolution of the five methods on two-object cases built from measured snapshots, before and after calibration, and how far is it from the same cases in simulation?
5. **Coupling model plus a learned residual.** Closest: Aubry et al. 2023 and Sellone and Serra 2007 (symmetric Toeplitz coupling); Suzuki et al. 2017 (Gaussian-process correction table behind a bumper); Liu et al. 2018 (DNN DoA under simulated imperfections); Onat et al. 2024 (dataset dependency). *Candidate question:* after gain-phase and Toeplitz-coupling calibration, does a small learned correction carry calibration from a few measured angles to held-out angles better than interpolation of the measured responses, and how does that depend on the number of calibration angles?
6. **The motion phase in the UW recordings (minor, a dataset check).** Closest: the dataset authors' own code applies a half-Doppler TX2 correction; my FMCW chain found that the textbook correction worsens angles against labels. *Candidate question:* fitted on the tuning days, does the residual TX2 phase follow the measured Doppler (motion phase present) or not, and is the "-0.67 rad offset" a transmitter effect or receiver mismatch (section 7.1)? *Answer so far:* these labels cannot settle either question; it needs a fit without them (D13).

The full end-to-end chain (structured calibration on measured TDM-MIMO data scored on held-out days, a bumper model with calibration, five estimators against the CRB with probability of resolution, and tests) was not found in one place in the sources and repositories sampled (sections 2.6 and 6). That is a statement about this sample only.
