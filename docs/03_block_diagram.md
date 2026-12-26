# 3. Block diagram

The processing chain, from the two sources of snapshots (simulation with known truth, and the recordings) to the reports. Every block is one subpackage of `src/+mimo`, so the diagram is also the map of the code.

```mermaid
flowchart LR
    subgraph SIM["Simulation, known truth"]
        S1["Scenario<br/>angles, SNR, snapshots"] --> S2["Array model<br/>+array"]
        S2 --> S3["Imperfections<br/>+impair"]
        S2 --> S4["Bumper<br/>+bumper"]
        S2 --> S5["TDM motion phase<br/>+tdm"]
        S3 --> S6["Snapshots<br/>+signal"]
        S4 --> S6
        S5 --> S6
    end
    subgraph REC["Recordings"]
        R1["Raw ADC frames<br/>and labels"] --> R2["Range and Doppler FFT,<br/>virtual cube"]
        R2 --> R3["OS-CFAR,<br/>peak grouping"]
        R3 --> R4["Points and<br/>label matching"]
        R4 --> R5["One snapshot<br/>per labelled object"]
    end
    S6 --> C1["Calibration<br/>+calib, +partcal"]
    R5 --> C2["Calibration chain<br/>fit on tuning days, frozen<br/>+real"]
    C1 --> E["Estimators<br/>+doa"]
    C2 --> E
    E --> V["Evaluation<br/>+eval, +bounds"]
    V --> P["Tables and figures<br/>+report"]
```

Blocks R1 to R4 together are the front end, `+frontend`.

## Blocks, code and theory

| Block | Package | Main functions | Theory |
| --- | --- | --- | --- |
| Array model | `mimo.array` | `load_layout`, `steering`, `steering_derivative`, `azimuth_line`, `ideal_manifold` | [1.2](01_theory.md#12-the-mimo-virtual-array) |
| Snapshots | `mimo.signal` | `source_signals`, `snapshots`, `complex_noise`, `sample_covariance` | [1.4](01_theory.md#14-signal-model-and-the-cramer-rao-bound) |
| TDM motion phase | `mimo.tdm` | `doppler_cycles`, `motion_phasor`, `correct`, `correct_with_hypotheses` | [1.3](01_theory.md#13-the-motion-phase-of-time-division-mimo) |
| Imperfections | `mimo.impair` | `random_errors`, `toeplitz_coupling`, `virtual_matrix`, `response` | [1.11](01_theory.md#111-array-imperfections) |
| Bumper | `mimo.bumper` | `slab_rt`, `insertion_transmission`, `load_bumper`, `response`, `virtual_response` | [1.13](01_theory.md#113-a-bumper-in-front-of-the-array) |
| Front end | `mimo.frontend` | `read_frame`, `read_labels`, `range_doppler`, `os_cfar_2d`, `detections_to_points`, `match_frame`, `extract_sequence` | [1.1](01_theory.md#11-from-raw-samples-to-one-snapshot-per-object-fmcw-front-end) |
| Calibration | `mimo.calib` | `gain_phase`, `gain_phase_structured`, `coupling_structured`, `global_matrix`, `fit_table`, `fit_fourier`, `fit_residual_gp` | [1.12](01_theory.md#112-calibration-from-pilot-sources), [1.14](01_theory.md#114-calibration-that-varies-with-angle) |
| Partly calibrated array | `mimo.partcal` | `offsets_from_peak`, `offsets_from_overlap`, `rare`, `esprit_in_blocks` | [1.15](01_theory.md#115-the-virtual-array-as-a-partly-calibrated-array) |
| Calibration chain on recordings | `mimo.real` | `block_phase`, `circular_line_fit`, `fit_gains`, `fit_angle_scale`, `fit_chain`, `apply_chain` | [1.16](01_theory.md#116-calibration-on-recordings-against-labels) |
| Estimators | `mimo.doa` | `bartlett`, `music`, `esprit`, `iaa`, `sbl`, `estimate`, `find_peaks` | [1.5](01_theory.md#15-the-baseline-bartlett-beamformer-and-the-angle-fft) to [1.9](01_theory.md#19-sparse-bayesian-learning-sbl) |
| Bounds | `mimo.bounds` | `crb_deterministic`, `crb_stochastic`, `crb_single_source_ula`, `crb_block_offsets` | [1.4](01_theory.md#14-signal-model-and-the-cramer-rao-bound) |
| Evaluation | `mimo.eval` | `matched_errors`, `resolved`, `rmse`, `bootstrap_rmse`, `wilson`, `cluster_bootstrap` | [1.10](01_theory.md#110-resolution-and-intervals) |
| Tables and figures | `mimo.report` | `figure_style`, `new_figure`, `save_figure`, `write_gif`, `check_outputs` | |
| Recorded moment for the README picture | `mimo.scene` | `direction_maps`, `blur_regions`, `read_scene`, `panel` | [1.1](01_theory.md#11-from-raw-samples-to-one-snapshot-per-object-fmcw-front-end), [1.9](01_theory.md#19-sparse-bayesian-learning-sbl) |

## Studies

Each study in `studies/` runs one experiment through these blocks and writes its tables to `reports/`. `run_all.m` runs them in order, skips a study whose outputs are up to date, and logs each step with its duration.

| Study | Blocks used | Output folder |
| --- | --- | --- |
| `sim_estimators` | array, signal, doa, bounds, eval | `reports/sim` |
| `sim_tdm` | array, tdm, doa, eval | `reports/tdm` |
| `sim_imperfections`, `sim_calibration` | array, impair, calib, doa, eval | `reports/sim` |
| `sim_bumper` | array, bumper, calib, doa, eval | `reports/bumper` |
| `sim_partcal` | array, partcal, tdm, doa, bounds, eval | `reports/partcal` |
| `timing` | doa | `reports/runtime` |
| `real_fetch` | (downloads the recordings) | the data folder, outside the repository |
| `real_extract` | frontend | `data/cache/frontend`, `data/export/mimo_snapshots.mat` |
| `real_calibration` (tuning days), `real_receiver_mismatch`, `real_evaluate` (test days, once; two-object cases and demo pairs) | real, calib, doa, eval | `reports/real` |
| `real_scene` (one tuning-day frame, illustration only) | frontend, real, doa, scene | `reports/real` |
| `figures` | report, scene | `reports/figures`, `assets` |
