# Angle of Arrival Estimation Using ESPRIT

[Code](Generation.m) · [Slides](docs/esprit-presentation.pdf) · [Poster](docs/esprit-poster.pdf)

**Idriss Merah** · Array signal processing · MATLAB

A uniform linear array of $M$ sensors receives $K<M$ independent signals. How can it estimate the directions $\theta_1,\ldots,\theta_K$ without searching an angular grid? ESPRIT compares two overlapping subarrays. Moving from one to the other shifts every sensor by the same distance $d$, which changes the phase of each plane wave predictably.

![Two shifted subarrays select overlapping rows of the signal subspace to estimate a rotation.](../../assets/illustrations/rendered/esprit.png)

[Signal model and implementation](docs/MODEL.md) · [Estimator](+esprit/estimate.m) · [Reference data](reference/performance.csv)

## From waveforms to array snapshots

Each transmitter uses the [wireless chain](../wireless-chain/) to generate $N$ symbols. With pulse $g$, $L$ samples per symbol and source index $q$,

$$
u_q[n]=\sum_{k=0}^{N-1}s_q[k]\,g[n-kL],\qquad q=1,\ldots,K.
$$

The [narrowband channel](propagation.m) applies a phase progression across the sensors. At angle $\theta$ from broadside and normalized spacing $\alpha=d/\lambda$, the [steering vector](aVec.m) has entries

$$
a_m(\theta)=e^{-j2\pi m\alpha\sin\theta},\qquad m=0,\ldots,M-1.
$$

The [frame simulation](+esprit/simulateFrame.m) adds sensor noise, then applies the matched filter and sampling rule at each sensor. Each column of $X\in\mathbb C^{M\times N}$ contains simultaneous samples from all sensors.

### What changes when the subarray shifts?

Retain the $K$ dominant eigenvectors of the sample covariance. The selectors $J_1=[I_{M-1}\;\mathbf 0]$ and $J_2=[\mathbf 0\;I_{M-1}]$ extract the first and last $M-1$ rows. The least-squares rotation is

$$
\widehat R=\frac{XX^H}{N},\qquad
U_s=[u_1,\ldots,u_K],\qquad
\widehat\Psi=(J_1U_s)^\dagger J_2U_s.
$$

In the noiseless full-rank case, shifting by one element multiplies steering column $q$ by $e^{-j2\pi\alpha\sin\theta_q}$. The signal subspace differs from the steering matrix by a change of basis, so those phase factors are the eigenvalues of $\Psi$. The [LS-ESPRIT solver](+esprit/estimate.m) converts each eigenvalue $\lambda_q$ back to an angle,

$$
\widehat\theta_q=\arcsin\!\left[
\operatorname{clip}\!\left(\frac{-\arg\lambda_q}{2\pi\alpha},-1,1\right)
\right].
$$

The [steering convention](aVec.m) determines the sign of the recovered angle. This inversion assumes an unaliased field of view. At low SNR, `info.projected` flags direction cosines outside the physical interval before clipping.

## Run the experiment

Open **engineering/esprit** in MATLAB or GNU Octave. Keep the plus signs in the package names. The project uses base MATLAB operations and includes all four waveform helpers.

~~~matlab
run_tests
Generation
~~~

[Generation.m](Generation.m) runs the configured SNR sweep. Change the angles, sensor spacing or number of trials in [the configuration](+esprit/config.m). To inspect a frame separately, use

~~~matlab
cfg = esprit.config();
model = esprit.prepare(cfg);
[X, frame] = esprit.simulateFrame(model, cfg.snrDb(1));
[anglesDeg, info] = esprit.estimate(X, model.numSources, cfg.spacingLambda);
~~~

For measured data, supply your snapshot matrix, source count and normalized spacing directly to `esprit.estimate`.

## Reading the error curves

After matching each estimate with its source, measure angular RMSE over $J$ trials and the probability that every error stays within a tolerance $\Delta$.

$$
\mathrm{RMSE}_q=\sqrt{\frac1J\sum_{j=1}^J(\widehat\theta_{q,j}-\theta_q)^2},
\qquad
P_\Delta=\Pr\!\left(\max_q|\widehat\theta_q-\theta_q|\le\Delta\right).
$$

Near endfire, $\cos\theta$ approaches zero. The same phase uncertainty therefore produces a larger angular error. The [reference curves](figures/performance.png) and [trial counts](reference/performance.csv) document the simulated configuration.

## Project guide

| Task | File |
| --- | --- |
| Change the geometry, QAM, pulse, SNR grid or trial count | [config.m](+esprit/config.m) |
| Check the setup and calculate the physical dimensions | [prepare.m](+esprit/prepare.m) |
| Generate and receive a waveform | [simulateFrame.m](+esprit/simulateFrame.m) and [waveform helpers](+esprit/+chain/) |
| Build the array response and mix sources | [aVec.m](aVec.m) and [propagation.m](propagation.m) |
| Estimate directions from sensor snapshots | [estimate.m](+esprit/estimate.m) |
| Run trials and score the estimates | [runStudy.m](+esprit/runStudy.m) |
| Display and export results | [plotResults.m](+esprit/plotResults.m) and [writeCsv.m](+esprit/writeCsv.m) |
| Run the deterministic checks | [run_tests.m](run_tests.m) |

[TikZ source](../../assets/illustrations/drawings/esprit.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
