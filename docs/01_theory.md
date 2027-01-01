# 1. Theory

The equations behind every block of this project, and what each one means. The design calculations (step 2) put numbers into them for the problem at hand; the block diagram (step 3) shows how they connect; the MATLAB functions (step 4) implement them one block each.

Notation: $M$ antennas, $N$ snapshots, $K$ sources. Positions are in units of half a wavelength, $d = \lambda/2$, so no wavelength appears in the array formulas. Azimuth $\theta$ is measured from broadside, positive towards $+x$; $u = \sin\theta$. $(\cdot)^H$ is the conjugate transpose, $\otimes$ the Kronecker product, $\odot$ the elementwise product.

## 1.1 From raw samples to one snapshot per object (FMCW front end)

An FMCW radar transmits chirps whose frequency rises with slope $S$. The echo of a target at range $R$ is delayed by $2R/c$, so after mixing with the transmitted chirp it becomes a tone at the beat frequency

$$f_b = \frac{2 S R}{c}.$$

**Range FFT.** An FFT over the $N_s$ complex samples of one chirp (sample rate $f_s$) puts each target in a range bin. Bin $b$ is the range $R_b = b\thinspace \dfrac{c f_s}{2 S N_s}$; the resolution is $c/(2B)$ with the sampled bandwidth $B = S N_s / f_s$, and the largest range with complex samples is $c f_s/(2S)$. A Hann window lowers the sidelobes of strong targets so weak ones next to them stay visible.

**Doppler FFT.** Over the $N_\ell$ chirp loops of one frame, a target at radial speed $v$ advances its phase by $f_D = 2 v T_\ell/\lambda$ cycles per loop, where $T_\ell$ is the loop time. An FFT over loops measures $f_D$ modulo 1, so speeds are unambiguous only within

$$|v| < v_{\max} = \frac{\lambda}{4 T_\ell}.$$

**Range-Doppler coupling.** The target's own Doppler shift adds to its beat frequency and moves it in range by $v f_c / S$; the measured range is corrected by that amount.

**Detection: CFAR on a non-coherent sum.** The power map is the sum of $|x|^2$ over all $K$ virtual channels at each range-Doppler cell. In noise, each channel's $|x|^2$ is exponential, so the sum follows a Gamma distribution with shape $K$. An ordered-statistic CFAR (OS-CFAR) compares each cell with $\alpha$ times the $k$-th smallest of the $N_t$ training cells around it (guard cells excluded). The threshold factor $\alpha$ for a design false-alarm probability $P_{fa}$ follows from the order statistic of $N_t$ uniform values, which is $\mathrm{Beta}(k, N_t - k + 1)$:

$$P_{fa}(\alpha) = \int_0^1 \mathrm{Beta}(u; k, N_t-k+1)\thinspace  Q\negthinspace \left(K, \alpha F_K^{-1}(u)\right) du,$$

with $F_K$ the Gamma($K$) distribution and $Q$ the regularised upper incomplete gamma function. OS-CFAR keeps its threshold when another target sits in the training cells, which cell averaging does not. Only cells that are the largest of their 3 x 3 neighbourhood are kept (peak grouping), so one target gives one detection.

**Point and label matching.** Each detection gets a range and speed refined by a parabola through the neighbouring cells (in dB), and an azimuth from the zero-padded angle FFT (section 1.5). A labelled object counts as detected when a point lies within a class-dependent gate around its labelled position; the point used is the strongest in the gate, among the moving points when the object itself moves radially. The 8 complex values of the virtual array at that point's range-Doppler cell are the **snapshot** of that object. Everything after the front end works on these snapshots.

## 1.2 The MIMO virtual array

A transmitter at position $p_t$ and a receiver at $p_r$ see a far target with the round-trip phase $\pi (p_t + p_r) u$. The pair acts like one antenna at the sum position $p_t + p_r$. So $N_{tx}$ transmitters and $N_{rx}$ receivers give $N_{tx} N_{rx}$ **virtual antennas**, and the virtual steering vector is

$$\mathbf a_v(\theta) = \mathbf a_{tx}(\theta) \otimes \mathbf a_{rx}(\theta), \qquad [\mathbf a(\theta)]_m = e^{\thinspace j\pi (x_m \sin\theta \cos\phi + z_m \sin\phi)},$$

ordered transmitter-major: virtual antenna $k = t N_{rx} + r$. With elevation $\phi = 0$ only the horizontal positions $x_m$ matter.

- **Recordings (2 TX x 4 RX):** transmitters at 0 and 4, receivers at 0, 1, 2, 3. The sums fill 0 to 7: one filled line of 8 antennas.
- **Radar board (3 TX x 4 RX):** transmitters at (0, 0), (2, 1), (4, 0). The outer two fill the line 0 to 7; the middle one, raised half a wavelength, adds four antennas at $x = 2..5$ one row up, whose phase against the line carries $\pi \sin\phi$.

The angular resolution of a line of $M$ half-wavelength-spaced antennas is about its beamwidth, $\Delta u \approx 2/M$ from the peak to the first null, or $0.886 \cdot 2/M$ at half power. For $M = 8$ at broadside the null-to-null half width is $\arcsin(2/8) \approx 14.5°$. Spacing of half a wavelength keeps every direction in $[-90°, 90°]$ free of grating lobes.

## 1.3 The motion phase of time-division MIMO

In TDM the transmitters fire one after another, $T_c$ apart, within each loop $T_\ell = N_{tx} T_c$. A target moving at radial speed $v$ moves $v\thinspace t\thinspace T_c$ before transmitter $t$ fires, which adds

$$\Delta\varphi_t = \frac{4\pi v\thinspace  t\thinspace  T_c}{\lambda} = 2\pi f_D \frac{t}{N_{tx}}$$

to the whole block of virtual antennas of transmitter $t$. The correction multiplies block $t$ by $e^{-j 2\pi f_D t / N_{tx}}$ with the measured $f_D$. If the true Doppler is $f_D + m$ ($m$ wraps), a factor $e^{j 2\pi m t/N_{tx}}$ is left over: a step of $\pi$ on the second block for two transmitters with odd $m$, steps of $2\pi/3$ for three. A step across the array looks like a phase slope to the angle FFT, so the beam moves or splits. A hypothesis test tries $f_D + m$ for $m = 0..N_{tx}-1$ and keeps the one with the highest beam peak. This is a known approach, not a new one: the dataset authors' own processing code applies a two-hypothesis compensation for its two transmitters, and Bechter, Roos and Waldschmidt (2017) treat the motion phase of TDM MIMO and its removal ([RESEARCH_LOG.md](RESEARCH_LOG.md), sections 2.5 and 6).

The test applies one correction to the whole snapshot, so it suits one target, or several with the same wrap count. Two targets in one cell can share the measured Doppler and still differ in $m$; then no single correction is right for both. Section 1.17 estimates the angle and the wrap count of each target together.

## 1.4 Signal model and the Cramer-Rao bound

$$\mathbf X = \mathbf A(\boldsymbol\theta)\mathbf S + \mathbf W,$$

with $\mathbf A$ the $M \times K$ steering matrix, $\mathbf S$ the source waveforms and $\mathbf W$ white circular complex Gaussian noise of unit power. SNR is per antenna and per snapshot. No unbiased estimator can have a smaller variance than the Cramer-Rao bound (CRB):

- **Deterministic bound** (waveforms unknown but fixed; the right bound for one snapshot):
$$\mathrm{CRB}_{det} = \frac{\sigma^2}{2N}\left[\mathrm{Re}\left\lbrace (\mathbf D^H \mathbf P_A^\perp \mathbf D) \odot \hat{\mathbf P}^T\right\rbrace \right]^{-1},$$
with $\mathbf D$ the derivatives of the steering vectors with respect to $\theta$, $\mathbf P_A^\perp$ the projector onto the complement of the columns of $\mathbf A$, and $\hat{\mathbf P} = \mathbf S \mathbf S^H / N$.
- **Stochastic bound** (Gaussian waveforms; the right bound for many snapshots):
$$\mathrm{CRB}_{sto} = \frac{\sigma^2}{2N}\left[\mathrm{Re}\left\lbrace (\mathbf D^H \mathbf P_A^\perp \mathbf D) \odot (\mathbf P \mathbf A^H \mathbf R^{-1} \mathbf A \mathbf P)^T\right\rbrace \right]^{-1}.$$
- **One source on a line**, in closed form (in $\mathrm{rad}^2$):
$$\mathrm{CRB} = \frac{6}{N\thinspace \mathrm{SNR}\thinspace \pi^2 \cos^2\theta\thinspace  M (M^2-1)}.$$
It shows the three levers: SNR and snapshots reduce the variance linearly, the aperture with the third power of $M$.
- **Unknown phase offsets between transmitter blocks** (section 1.11) add parameters to the Fisher information matrix; the angle bound is the angle block of its inverse. For one source each offset absorbs the phase of its block, and the variance grows by
$$\frac{\sum_i (x_i - \bar x)^2}{\sum_b \sum_{i \in b} (x_i - \bar x_b)^2},$$
which is $42/10 = 4.2$ on the 2 x 4 line (2.05 times the standard deviation).

Below a threshold SNR, outliers (a sidelobe or noise peak picked instead of the source) dominate and every estimator leaves the bound: the **threshold effect**.

## 1.5 The baseline: Bartlett beamformer and the angle FFT

$$P_B(\theta) = \frac{\mathbf a^H(\theta)\thinspace  \mathbf R\thinspace  \mathbf a(\theta)}{\Vert \mathbf a(\theta)\Vert ^4}, \qquad \mathbf R = \frac{1}{N}\mathbf X \mathbf X^H.$$

On a half-wavelength line, $\mathbf a^H \mathbf x$ is the DFT of the antenna values at frequency $u/2$, so the zero-padded FFT across antennas gives the same spectrum on a grid in $u$. It cannot separate two sources closer than about one beamwidth, whatever the SNR, and its first sidelobe is 13 dB down. The peak is refined between grid points by a bounded one-dimensional search on the spectrum. The division by $\Vert \mathbf a\Vert ^4$ matters once a calibrated manifold with angle-dependent gain is used (section 1.10).

## 1.6 MUSIC with forward-backward spatial smoothing

Split the $M$-element line into $M - L + 1$ overlapping subarrays of length $L$, average their covariances, and add the backward version $\mathbf J \mathbf R^* \mathbf J$ ($\mathbf J$ the exchange matrix). The smoothed covariance can have rank up to $2(M-L+1)$, which restores the rank lost with coherent sources or a single snapshot. Its eigenvectors split into a signal subspace ($K$ largest eigenvalues) and a noise subspace $\mathbf E_n$. MUSIC peaks where the steering vector is orthogonal to the noise subspace:

$$P_{MU}(\theta) = \frac{1}{\Vert \mathbf E_n^H \mathbf a_L(\theta)\Vert ^2}.$$

The subarray length trades aperture (large $L$) against rank and averaging (small $L$); it needs $L \gt K$ and $2(M-L+1) \ge K$.

## 1.7 ESPRIT

Within a subarray, the first $L-1$ and the last $L-1$ antennas see each source with the same steering vector up to the factor $e^{j\pi u}$ (shift invariance). With $\mathbf E_s$ the signal subspace of the smoothed covariance, $\mathbf J_1 \mathbf E_s \boldsymbol\Psi = \mathbf J_2 \mathbf E_s$. The eigenvalues of $\boldsymbol\Psi$ are $e^{j\pi u_k}$, so

$$\theta_k = \arcsin\negthinspace \left(\frac{\angle \lambda_k}{\pi}\right).$$

$\boldsymbol\Psi$ is solved by total least squares, because both sides are estimated from noisy data. ESPRIT needs no grid and no search.

## 1.8 IAA (iterative adaptive approach)

IAA models the covariance as $\mathbf R = \mathbf A_g \mathrm{diag}(\mathbf p) \mathbf A_g^H$ over a grid of angles. Starting from the Bartlett powers, it repeats

$$s_k = \frac{\mathbf a_k^H \mathbf R^{-1} \mathbf x}{\mathbf a_k^H \mathbf R^{-1} \mathbf a_k}, \qquad p_k = \frac{1}{N}\sum |s_k|^2,$$

and rebuilds $\mathbf R$ from the new powers. Each step is a Capon-like filter whose covariance comes from the model, not from the samples, so it is full rank even for one snapshot. Cost per iteration: $O(G M^2 + M^3)$ for $G$ grid points.

## 1.9 Sparse Bayesian learning (SBL)

Each grid angle carries a source with prior $\mathcal{CN}(0, \gamma_k)$, so the data covariance is $\boldsymbol\Sigma = \mathbf A_g \boldsymbol\Gamma \mathbf A_g^H + \sigma^2 \mathbf I$. Maximising the evidence drives most $\gamma_k$ to zero (the log-determinant term penalises explaining the data with many columns). The fixed-point update is

$$\gamma_k \leftarrow \gamma_k \frac{\mathbf a_k^H \boldsymbol\Sigma^{-1}\mathbf R \boldsymbol\Sigma^{-1}\mathbf a_k}{\mathbf a_k^H \boldsymbol\Sigma^{-1}\mathbf a_k}.$$

The noise power is learned from the part of the data outside the $K$ largest peaks, so SBL needs no information the other methods lack. A source between grid points spreads over its neighbours; each peak is refined by removing its own contribution from $\boldsymbol\Sigma$ (the others stay in) and maximising $|\mathbf a^H \boldsymbol\Sigma_{-i}^{-1}\mathbf x|^2 / (\mathbf a^H \boldsymbol\Sigma_{-i}^{-1}\mathbf a)$ over a continuous angle.

## 1.10 Resolution and intervals

Two sources are **resolved** when a method returns two angles and each lies within half the separation of its source. This criterion applies to every method alike, with or without a spectrum. It is common and lenient: an answer that puts its two angles a little to each side of a single peak can pass it without telling two echoes apart. The RMS error against the bound is the stricter test. A probability estimated as $k/n$ gets a **Wilson score interval**:

$$\frac{\hat p + \frac{z^2}{2n} \pm z\sqrt{\frac{\hat p(1-\hat p)}{n} + \frac{z^2}{4n^2}}}{1 + \frac{z^2}{n}}, \qquad z = 1.96,$$

which stays inside $[0, 1]$ near 0 and 1. RMSE intervals come from bootstrap resampling of the trials. On recordings, whole recordings are resampled (cluster bootstrap), because detections within one recording share the scene, the object and the label quality.

With one snapshot, resolution depends on the phase difference of the two echoes as well as on their separation and SNR. Seen from the array centre, two echoes in phase add into one lobe between the sources; in opposite phase they cancel at the midpoint, and the beam splits into two lobes outside the true pair. The deterministic bound of section 1.4 depends on this phase too: with one snapshot $\hat{\mathbf P} = \mathbf s \mathbf s^H$, so the term that couples the two angles is $\mathrm{Re}\lbrace (\mathbf d_1^H \mathbf P_A^\perp \mathbf d_2)\thinspace  s_1^* s_2\rbrace $, which changes with the phase of $s_1^* s_2$ while the diagonal terms do not. The resolution study draws the phases at random, so it averages over this; the phase study (S14) holds the phase difference fixed.

## 1.11 Array imperfections

Errors sit on the physical antennas: a gain-phase error $\mathbf G$ (diagonal) and mutual coupling $\mathbf C$, a banded symmetric Toeplitz matrix with ones on the diagonal, because coupling depends only on the distance between antennas and fades within a few spacings. A virtual antenna is a transmit path times a receive path, so the distortion of the virtual array is a Kronecker product:

$$\tilde{\mathbf a}_v(\theta) = (\mathbf G_{tx}\mathbf C_{tx}\mathbf a_{tx}) \otimes (\mathbf G_{rx}\mathbf C_{rx}\mathbf a_{rx}) = \boldsymbol\Phi\thinspace  \mathbf a_v(\theta), \qquad \boldsymbol\Phi = (\mathbf G_{tx}\mathbf C_{tx}) \otimes (\mathbf G_{rx}\mathbf C_{rx}).$$

$2 + 4$ physical gains explain all 8 virtual gains. A gain error is the same at every angle; coupling mixes neighbours, so its effect changes with angle. **Position errors** $\delta x_m$ add a phase $\pi\thinspace \delta x_m \sin\theta$ that changes with angle, so no single matrix can remove them.

## 1.12 Calibration from pilot sources

Pilots at known angles give $\mathbf y_p = d_p \boldsymbol\Phi \mathbf a(\theta_p) + \mathbf n_p$ with unknown amplitudes $d_p$.

- **Gain-phase per virtual antenna:** the ratios $\mathbf y_p \odot \mathbf a^*(\theta_p)$ all point along the gain vector $\mathbf g$; the best rank-one fit (the largest singular vector) is the estimate.
- **Transmit and receive gains:** reshape $\mathbf g$ into an $N_{tx} \times N_{rx}$ matrix and keep its rank-one part, $\mathbf g \approx \mathbf c_{tx} \otimes \mathbf d_{rx}$.
- **Gains and coupling:** nonlinear least squares over the physical gains and the Toeplitz coefficients, with the pilot amplitudes solved in closed form inside (variable projection), by Levenberg-Marquardt.
- **Full matrix:** with $\mathbf W = \boldsymbol\Phi^{-1}$ the model is linear, $\mathbf W \mathbf y_p = d_p \mathbf a_p$, solved by least squares with a small ridge towards the gain-only solution when pilots are few.
- **Score:** $\Vert c\thinspace \hat{\boldsymbol\Phi}^{-1}\boldsymbol\Phi - \mathbf I\Vert _F / \sqrt M$ with $c = M / \mathrm{tr}(\hat{\boldsymbol\Phi}^{-1}\boldsymbol\Phi)$, which ignores the harmless common scale.

No pilot calibration removes a common complex factor (harmless) or, if the pilot angles themselves are offset, a linear phase ramp (an angle offset).

## 1.13 A bumper in front of the array

Each dielectric layer of thickness $d$ and refractive index $n$ has the characteristic matrix

$$\begin{pmatrix} \cos\delta & j\sin\delta/\eta \cr j\eta\sin\delta & \cos\delta \end{pmatrix}, \qquad \delta = k_0 n d \cos\theta_t, \quad \eta = \begin{cases} n\cos\theta_t & \text{TE} \cr n/\cos\theta_t & \text{TM}\end{cases}$$

($\theta_t$ the angle inside the layer, $\varepsilon = \varepsilon'(1 - j\tan\delta_\ell)$ for loss). The product over layers gives $[B, C]^T$ and then $r = (\eta_0 B - C)/(\eta_0 B + C)$, $t = 2\eta_0/(\eta_0 B + C)$. The transmission relative to free space is $t\thinspace  e^{j k_0 d \cos\theta}$. One pass through 2.92 mm of polypropylene ($\varepsilon_r = 2.47$) adds about $-k_0 d (n-1) \approx -153°$ at 76.5 GHz, a published measured case and a test of the model.

- A **flat bumper parallel** to the array gives every antenna the same transmission at a given angle: the phase differences across the array, which carry the angle, do not change. No angle error.
- The wave reflected by the bumper's inner face and the array face comes back as a second plane wave. For a bumper **tilted** by $\alpha$ it arrives from $\theta + 2\alpha$ (round trip $n$: $\theta + 2n\alpha$), with amplitude $T(\theta - \alpha)\prod_{k=1}^{n} \Gamma_{face}\thinspace  r_{in}(\theta + (2k-1)\alpha)\thinspace  e^{-j 2 k_0 D \cos(\theta + (2k-1)\alpha)}$ at distance $D$. The sum is no longer one plane wave, so the angle is biased.
- A **curved** bumper tilts differently at each antenna, so each antenna's transmission differs.
- The two-way response is the transmit one-way response Kronecker the receive one-way response.

The bounce phase $2 k_0 D\cos\theta$ changes with angle, so the error ripples with a period of about $\lambda/(2D|\sin\theta|)$ in angle (12 to 20° between 30 and 60° off boresight for $D = 11$ mm). Calibration angles must sample that ripple.

## 1.14 Calibration that varies with angle

Measured responses $\mathbf v(\theta_p)$ at $P$ calibration angles; each method gives the estimator a data correction and a manifold:

- none; gain-phase from the response at 0° only (the usual production calibration); one full matrix from all angles;
- **lookup table:** each antenna's ratio $v_m/a_m$, normalised per angle by its mean over antennas, interpolated linearly between calibration angles;
- **Fourier series:** the same ratio as $\sum_n c_n e^{j 2\pi n\theta/T}$ ($T$ twice the calibrated sector), at the highest order the angles support, $(P-1)/2$ capped, with a small ridge;
- **residual:** the full matrix first, then the ratio it leaves over by Gaussian-process regression (RBF kernel; length scale and noise chosen by the marginal likelihood on a grid).

Every calibrated manifold is scaled to $\Vert \mathbf a\Vert  = \sqrt M$, or Bartlett (which divides by $\Vert \mathbf a\Vert ^4$) would prefer angles of low modelled gain. MUSIC and ESPRIT rely on an ideal line (smoothing, shift invariance), so they can use only the data correction. Every method is scored on angles that are not calibration angles.

## 1.15 The virtual array as a partly calibrated array

$$\mathbf x = \boldsymbol\Gamma \mathbf A(\boldsymbol\theta)\mathbf s + \mathbf n, \qquad \boldsymbol\Gamma = \mathrm{diag}(e^{j\phi_{b(i)}}), \thinspace  \phi_0 = 0,$$

where $b(i)$ is the transmitter of virtual antenna $i$. Inside each block the response is known; the block offsets are not. They come from a transmitter's hardware phase (stable, removable by pilots) or from the motion phase left by a wrapped Doppler (section 1.3), which changes from detection to detection.

- **Offsets from the snapshot (one source):** with block beams $b_b(\theta) = \mathbf a_b^H(\theta)\mathbf x_b$, $|\sum_b e^{-j\phi_b} b_b(\theta)|^2 \le (\sum_b |b_b(\theta)|)^2$, with equality at $\phi_b = \angle b_b - \angle b_0$. The joint maximum is at $\theta^* = \arg\max_\theta \sum_b |b_b(\theta)|$; the error then stays on the offset-unknown bound.
- **Offsets from shared positions:** two virtual antennas of different blocks at the same horizontal position see the same steering phase, so $x_u x_v^*$ has the phase $\phi_b - \phi_c$ for any number of sources (at zero elevation).
- **RARE:** write $\mathbf a(\theta) = \mathbf T(\theta)\mathbf h$ with column $b$ of $\mathbf T$ the part of the ideal steering vector for block $b$ and $\mathbf h$ the block phases. For a true source $\mathbf E_n^H \mathbf T(\theta_k)\mathbf h_k = 0$, so $\mathbf T^H \mathbf E_n \mathbf E_n^H \mathbf T$ loses rank at every true angle, whatever $\mathbf h_k$; the spectrum is $1/\lambda_{\min}$. Smoothing that keeps the block phases takes receivers $p..p+m-1$ of every block with the same $p$.
- **ESPRIT inside blocks:** rows $0..m-2$ and $1..m-1$ of every block are shifted copies for every source, so the rotation eigenvalues are $e^{j\pi\sin\theta_k}$ whatever the block phases.

Robustness costs the aperture between the blocks, but it also covers offsets that differ between sources, such as two objects in one range-Doppler cell whose speeds differ by a whole Doppler span.

## 1.16 Calibration on recordings against labels

- **Transmitter geometry check:** for an assumed distance $s$ between transmitters, the residual block phase $\angle \sum_r x_{2,r} x_{1,r}^* e^{-j\pi s \sin\theta_{label}}$ should be constant; its mean resultant length (1 for a constant, near 0 for random phases) measures the fit. Receiver gains cancel in this sum.
- **Motion phase:** circular regression of that residual phase on the labelled radial speed, slope by grid search over the mean resultant length.
- **Channel gains:** one gain per virtual channel fitted to the labelled angles, as in section 1.12, optionally with transmit and receive structure.
- **Angle scale:** an error that grows with angle is a change of scale in $u$: $\sin\theta_{est} = s \sin\theta_{label}$. The factor $s$ is found by a grid search that minimises the median absolute error, and applied as $\theta = \arcsin(\sin\theta_{est}/s)$.
- **Choice of chain:** calibration chains are compared by leaving one tuning recording out at a time; a more complex chain must beat a simpler one by more than 0.02°. The chosen chain is frozen before this code scores the test days, which it does once.

Labels have their own errors, so the error against labels combines radar error and label error. Calibrating against labels also absorbs any fixed offset between the label frame and the radar.

**When the labels are not independent.** Suppose the labelled angle is the radar's own uncorrected angle. A phase step $\phi$ between the two transmitter blocks (a motion phase or a transmitter offset) then moves the label too. A line fitted to the phases of 8 antennas $m = 0, \dots, 7$ picks up the slope

$$\phi \thinspace \frac{\sum_{m \ge 4} (m - 3.5)}{\sum_m (m - 3.5)^2} = \frac{8}{42} \thinspace \phi = \frac{4}{21} \thinspace \phi$$

per antenna, and for small steps the peak of the angle FFT follows this line. The blocks lie four antennas apart, so removing the labelled angle removes $16/21$ of the step and the block phase keeps $5/21$ of it. For the motion phase that is $5/21 \times 0.194 = 0.046$ rad per m/s. The same tilt inside each block reads as receiver phases that differ by $12/21 \thinspace \phi$ between receivers 1 and 4, and removing those also leaves $5/21$ of the jump between virtual antennas 4 and 5, when both come from the same detections. Such a fit cannot tell a weak step from a full one, or a transmitter offset from receiver mismatch. A step measured with the angle seen inside each block needs no label.

## 1.17 Maximum likelihood for one or two sources

With unknown, deterministic waveforms in white Gaussian noise, the likelihood is largest at the angles whose steering vectors leave the smallest residual, that is, hold the most power:

$$\hat{\boldsymbol\theta} = \arg\max_{\boldsymbol\theta} \sum_n \Vert \mathbf P_A(\boldsymbol\theta)\thinspace \mathbf x_n\Vert ^2, \qquad \mathbf P_A = \mathbf A(\mathbf A^H\mathbf A)^{-1}\mathbf A^H .$$

For one source on an ideal array this is the Bartlett spectrum. For two sources the $2\times 2$ inverse has a closed form, so with $b_i = \mathbf a_i^H\mathbf x$, $g = \mathbf a_i^H\mathbf a_j$ and $n_i = \Vert \mathbf a_i\Vert ^2$ every pair of grid angles is scored at once:

$$\Vert \mathbf P_A\mathbf x\Vert ^2 = \frac{n_j|b_i|^2 + n_i|b_j|^2 - 2\thinspace \mathrm{Re}\lbrace b_i^* g\thinspace  b_j\rbrace }{n_i n_j - |g|^2}.$$

The best pair is refined off the grid by Gauss-Newton steps on the projected residual, $\boldsymbol\delta = \mathbf H^{-1}\mathbf g$ with $\mathbf g = \mathrm{Re}\thinspace \mathrm{diag}(\mathbf D^H(\mathbf X - \mathbf A\mathbf S)\mathbf S^H)$ and $\mathbf H = \mathrm{Re}\lbrace (\mathbf D^H\mathbf P_A^\perp\mathbf D)\odot(\mathbf S\mathbf S^H)^T\rbrace $, the same matrix as in the deterministic bound (section 1.4). The search needs no smoothing, so it keeps the whole aperture, works with one snapshot and with coherent sources, and does not start from a spectrum that must already show two peaks. Its price is a search over pairs, so this repository uses it for one or two sources. Below a threshold SNR the highest maximum can sit far from the truth, and the error leaves the bound. The method is classic: Ziskind and Wax (1988) maximise the same function by alternating projection, and Heidenreich and Zoubir (2013) study fast versions for two targets in automotive radar.

**With the wrap count.** After the correction with the measured Doppler, a target with $m$ wraps has the response $\mathbf a(\theta)\odot e^{j2\pi m t/N_{tx}}$ ($t$ the transmitter of each antenna). Taking $(\theta_i, m_i)$ as the unknowns of target $i$ and maximising the same power over both angles and every pair of wrap counts gives each target its own correction, on all virtual antennas. Joint estimation of velocity and angle in TDM MIMO is an active topic ([RESEARCH_LOG.md](RESEARCH_LOG.md), sections 1.2 and 2.5); no claim of a new method is made here.

## References

Estimators: R. O. Schmidt, IEEE TAP 34(3), 1986 (MUSIC); R. Roy and T. Kailath, IEEE TASSP 37(7), 1989 (ESPRIT); T. Yardibi, J. Li, P. Stoica, M. Xue, A. Baggeroer, IEEE TAES 46(1), 2010 (IAA); D. Wipf and B. Rao, IEEE TSP 52(8), 2004 and 55(7), 2007 (SBL); P. Gerstoft, C. Mecklenbrauker, A. Xenaki, S. Nannuru, IEEE SPL 23(10), 2016 (SBL for DoA); S. U. Pillai and B. H. Kwon, IEEE TASSP 37(1), 1989 (forward-backward smoothing); I. Ziskind and M. Wax, IEEE TASSP 36(10), 1988 and P. Heidenreich and A. M. Zoubir, Signal Processing 93(12), 2013 (maximum likelihood).

Bounds: P. Stoica and A. Nehorai, IEEE TASSP 37(5), 1989 and 38(10), 1990; P. Stoica, E. G. Larsson, A. B. Gershman, IEEE SPL 8(5), 2001; D. C. Rife and R. R. Boorstyn, IEEE TIT 20(5), 1974.

Imperfections and calibration: B. Friedlander and A. J. Weiss, IEEE TAP 39(3), 1991; F. Sellone and A. Serra, IEEE TSP 55(2), 2007; B. C. Ng and C. M. S. See, IEEE TAP 44(6), 1996; M. Pesavento, A. B. Gershman, K. M. Wong, IEEE TSP, 2002 (RARE, partly calibrated arrays); C. Steffens and M. Pesavento, IEEE TSP 66(2), 2018; A. Vasanelli et al., IEEE APM 62(6), 2020 (calibration of millimetre-wave radars).

Automotive TDM MIMO: J. Bechter, F. Roos, C. Waldschmidt, IEEE MWCL 27(12), 2017; F. Engels et al., IEEE JSTSP 15(4), 2021; S. Sun, A. P. Petropulu, H. V. Poor, IEEE SPM 37(4), 2020.

Bumper: S. J. Orfanidis, *Electromagnetic Waves and Antennas*, sections 5 to 8 (multilayer slabs); D. J. Kozakoff, *Analysis of Radome-Enclosed Antennas*, Artech House, 2010.

Detection: H. Rohling, "Radar CFAR thresholding in clutter and multiple target situations", IEEE TAES 19(4), 1983 (OS-CFAR).
