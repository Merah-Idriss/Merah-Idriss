# Angle of Arrival Estimation Using ESPRIT

[Code](Generation.m) · [Slides](docs/esprit-presentation.pdf) · [Poster](docs/esprit-poster.pdf)

**Idriss Merah** · Array signal processing · MATLAB

Three transmitters send independent 16-QAM frames from **−20°, 15° and 60°**. How accurately can a ten-element array estimate all three directions from 100 symbol snapshots?

ESPRIT uses the fact that shifting a uniform array by one sensor changes the phase of each incoming plane wave in a predictable way. Pairing sensors 1–9 with sensors 2–10 exposes those phase shifts. Their values give the arrival angles without a search over an angular grid.

![The first and last nine rows of the signal subspace provide a least-squares rotation estimate.](../../assets/illustrations/rendered/esprit.png)

[Signal model and implementation](docs/MODEL.md) · [Estimator](+esprit/estimate.m) · [Reference data](reference/performance.csv)

## From the waveform to three directions

Each transmitter uses the [end-to-end wireless chain](../wireless-chain/) through pulse shaping. The receiver applies the same matched filter and sampling rule at **each** sensor. With $L=2$ samples per symbol, the three independent 16-QAM waveforms are

$$
u_q[n]=\sum_{k=0}^{99}s_q[k]\,g[n-kL],\qquad q=1,2,3.
$$

The [narrowband channel](propagation.m) applies a phase progression across the array. For angle $\theta$ from broadside and normalized spacing $\alpha=d/\lambda=0.47$, the [steering vector](aVec.m) has entries

$$
a_m(\theta)=e^{-j2\pi m\alpha\sin\theta},\quad m=0,\ldots,9.
$$

The [frame simulation](+esprit/simulateFrame.m) adds sensor noise before matched filtering. The resulting $X\in\mathbb C^{10\times100}$ has one column per symbol instant. The receiver needs the number of sources and array geometry. It estimates the angles without their bit sequences.

### What changes when the subarray shifts?

Compute the sample covariance and retain the three eigenvectors associated with its largest eigenvalues. The matrices $J_1$ and $J_2$ select the first and last nine rows, respectively.

$$
\widehat R=\frac{XX^H}{100},\qquad
U_s=[u_1,u_2,u_3],\qquad
\widehat\Psi=(J_1U_s)^\dagger J_2U_s.
$$

In the noiseless full-rank case, shifting by one element multiplies steering column $q$ by $e^{-j2\pi\alpha\sin\theta_q}$. The signal subspace differs from the steering matrix by a change of basis, so those phase factors are the eigenvalues of $\Psi$. The [LS-ESPRIT solver](+esprit/estimate.m) converts each eigenvalue $\lambda_q$ back to an angle,

$$
\widehat\theta_q=\arcsin\!\left[
\operatorname{clip}\!\left(\frac{-\arg\lambda_q}{2\pi\alpha},-1,1\right)
\right].
$$

For example, a $15^\circ$ source gives a phase step of approximately $-0.764$ rad. Changing the sign of the [steering convention](aVec.m) would reverse the angle. At low SNR, `info.projected` flags a direction cosine outside the physical interval before clipping.

## Run the experiment

Open **engineering/esprit** in MATLAB or GNU Octave. Keep the plus signs in the package names. The project uses base MATLAB operations and includes all four waveform helpers.

~~~matlab
run_tests
Generation
~~~

[Generation.m](Generation.m) runs 1,000 trials at each of 13 SNR values, displays both curves and leaves the configuration and results in the workspace. The study restores your random state. It writes no files unless you request an export.

For a short run with access to individual estimates, use

~~~matlab
cfg = esprit.config();
cfg.numTrials = 25;
cfg.snrDb = -10:5:10;
[out, trials] = esprit.runStudy(cfg);
esprit.plotResults(out);
esprit.writeCsv(out, 'my_experiment.csv');
disp(trials.anglesDeg(1,:,1))    % First trial at the lowest SNR in this grid
~~~

## Results

In the reference run, increasing the SNR from **−10 to −5 dB** raised the fraction of frames with all three directions within 5° of their targets from **15.3% to 94.3%**.

![Success probability and angular RMSE versus SNR from 13,000 trials](figures/performance.png)

| SNR | RMSE at −20° | RMSE at 15° | RMSE at 60° | All three within 5° |
| ---: | ---: | ---: | ---: | ---: |
| −10 dB | 19.573° | 14.870° | 16.885° | 153 / 1,000 |
| −5 dB | 1.340° | 1.322° | 2.642° | 943 / 1,000 |
| 0 dB | 0.473° | 0.447° | 0.902° | 1,000 / 1,000 |
| 10 dB | 0.124° | 0.124° | 0.237° | 1,000 / 1,000 |

At 10 dB the error at 60° is nearly twice the error at 15°. The measured phase varies with the sine of the angle. As a source moves toward endfire, the same phase uncertainty produces a larger angular uncertainty.

These are simulated frequencies from 1,000 trials per SNR. Observing zero misses in a finite run still leaves uncertainty about the true miss probability. The [reference CSV](reference/performance.csv) was generated with GNU Octave 9.4.0, seed 1. MATLAB can produce different random draws.

## Use the estimator on its own

For measured data, supply a complex matrix with one row per sensor and one column per simultaneous snapshot. The source count and the spacing in wavelengths must be known. Use the same angle and phase convention as [aVec.m](aVec.m).

~~~matlab
% A noiseless example. Replace X with your own sensor snapshots.
S = eye(3);
X = propagation(S, [-20, 15, 60], 10, 0.47);
[anglesDeg, info] = esprit.estimate(X, 3, 0.47);
disp(anglesDeg)                 % -20   15   60
disp(info.projected)            % Flags for estimates outside the visible sector
~~~

To inspect bits, waveforms, sensor noise and matched-filter snapshots from a single frame, use

~~~matlab
model = esprit.prepare(esprit.config());
[X, frame] = esprit.simulateFrame(model, 0);
anglesDeg = esprit.estimate(X, model.numSources, model.cfg.spacingLambda);
~~~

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
| Run the 12 deterministic checks | [run_tests.m](run_tests.m) |

[TikZ source](../../assets/illustrations/drawings/esprit.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
