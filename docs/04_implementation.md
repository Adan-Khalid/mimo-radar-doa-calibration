# 4. Implementation

Base MATLAB only (no toolbox). The code is one package, `src/+mimo`, with one subpackage per block of the [block diagram](03_block_diagram.md), and one study per experiment in `studies/`.

## Conventions

| Item | Convention |
| --- | --- |
| Angles | radians inside the package; degrees in configs, tables and figures (column names end in `_deg`) |
| Positions | units of half a wavelength, columns `[x z]` (horizontal, vertical); a column vector means x only |
| Snapshots | `X` is antennas x snapshots, complex double |
| Indices | 1-based; virtual antenna `k = (t - 1) * nRx + r` for transmitter `t` and receiver `r` |
| Layouts | a struct from `mimo.array.load_layout` (fields `tx`, `rx`, `virtual`, `txOf`, `rxOf`, ...) |
| Manifold | a function handle `theta -> A` (antennas x numel(theta)); `mimo.array.ideal_manifold` gives the ideal one, a calibration gives a measured one |
| Estimator result | a struct with `angles` (1 x k, ascending, radians), `grid`, `spectrum` and `info` |
| Calibration result | a struct with function handles `correct` (`X -> X`) and `manifold` (`theta -> A`), and its `name` |
| Options | name-value pairs in an `arguments` block, with the defaults used by the studies |
| Randomness | every function that draws random numbers takes a `RandStream` as its first argument; studies make one stream per trial (`mrg32k3a`, fixed seed, substream = trial), so results do not depend on the order trials run in |
| Configs | JSON in `configs/`, read with `jsondecode` (`mimo.util.config`) |
| Tables | CSV written with `writetable`, one folder per study under `reports/` |
| Style | MISS_HIT (`miss_hit.cfg`): snake_case functions, camelCase variables, lines up to 100 characters |

## Base MATLAB routes for the numerical work

| Need | Route |
| --- | --- |
| bounded one-dimensional search (peak refinement) | `fminbnd` |
| nonlinear least squares (gains and coupling) | Levenberg-Marquardt written out, finite-difference Jacobian |
| Gaussian-process regression | written out with `chol` |
| windows | Hann written out, `0.5 - 0.5 cos(2 pi n / N)` (periodic) |
| OS-CFAR threshold factor | `integral`, `fzero`, `gammainc`, `gammaincinv`, Beta density from `gammaln` |
| order statistics, quantiles | `sort`; quantiles by linear interpolation between order statistics |
| bootstrap intervals | resampling with `randi` |
| run times | `tic` and `toc` around each call, after one warm-up call; median and 90th percentile over the repeats |
| animations | frames written with `imwrite` as an animated GIF |
