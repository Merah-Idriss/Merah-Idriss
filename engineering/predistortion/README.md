# Digital predistortion by indirect learning

[Code](run_dpd.m) · [Slides](docs/DPD-presentation.pdf) · [Poster](docs/predistortion-poster.pdf)

**Idriss Merah · Sorbonne Université · 2023**

This MATLAB example fits a memory polynomial to invert a nonlinear power amplifier (PA). It follows the original project code and the *Digital Predistorter* presentation dated 5 November 2023. The missing initializer and training function were reconstructed from those materials.

## Run the experiment

Open **engineering/predistortion** in MATLAB or GNU Octave and run

```matlab
main
```

The script plots the PA output, odd harmonics, learning curve and feedback error. It leaves the fitted `param`, the historical `NMSE` structure and the complete `result` in the workspace. The project uses base MATLAB operations. The numerical tests and plots were run with GNU Octave 9.4.0.

```matlab
test_dpd                         % Check the implementation without figures
r = run_dpd('script', false);    % Original script, no plots
s = run_dpd('slides', true);     % Presentation settings, with plots
```

![PA waveform, harmonics, convergence and feedback magnitude error for the original script settings](figures/script.png)

## Two sets of experimental parameters

Both cases use a 30 ms record, unit input amplitude and the PA coefficients from the surviving script. The presentation gives a different tone, sampling frequency and number of updates. Both configurations are included so the results can be checked directly.

| Preset | Tone | Sampling rate | Updates | Complex NMSE at PA output | RMS-matched feedback magnitude NMSE |
| --- | ---: | ---: | ---: | ---: | ---: |
| `script` | 10 kHz | 200 kHz | 200 | −19.0549 dB | −64.8723 dB |
| `slides` | 15 kHz | 500 kHz | 20 | −17.2263 dB | −51.7355 dB |

The **−64.87 dB** reported on slide 9 is reproduced with the script settings. The two error measures use different signals.

- **PA output** compares the transmitted complex samples $y$ with the unit-gain target $u$. It retains gain and phase errors. Use `result.outputNMSE.Z` for this quantity.
- **Feedback** runs the fitted polynomial once more on $y$, matches the RMS level of the result to that of $u$, then compares magnitudes. Use `result.feedbackNMSE.Mag` for the historical result. RMS matching cancels the positive peak scaling used in the original script.

All samples, including the first two samples with zero-padded delays, enter both metrics. For the complex comparison the error is

$$
10\log_{10}\!\left(\frac{\sum_n |y[n]-u[n]|^2}{\sum_n |u[n]|^2}\right).
$$

For the magnitude comparison, replace $y$ by the magnitude of the RMS-matched feedback signal and $u$ by $|u|$.

## How the training loop works

![The postinverse estimates the PA drive from its output, and the training loop copies the fitted coefficients back to the predistorter.](../../assets/illustrations/rendered/dpd.png)

The PA is the complex power series $y[n]=\sum_{k\in\{1,3,5,7\}} a_k x[n]^k$. The predistorter uses 21 columns, generated in order of increasing $k$ and then increasing delay $\ell$.

$$
\Phi_{k,\ell}(z)[n] = z[n-\ell]\,|z[n-\ell]|^{k-1},
\qquad k=1,\ldots,7,\quad \ell=0,1,2.
$$

Initially the first coefficient is one and all remaining coefficients are zero. At each update the model generates the PA drive $x=\Phi(u)c$, measures $y=\mathrm{PA}(x)$ and learns a postinverse that maps $y$ back to $x$.

$$
\hat c = \arg\min_b \left(\|\Phi(y)b-x\|_2^2 + 10^{-3}\|b\|_2^2\right),
\qquad c \gets 0.01c+0.99\hat c .
$$

The fitted model can be reused with a new input vector and a new PA coefficient vector. Each PA coefficient multiplies the corresponding positive power of its input.

```matlab
[u, a] = dpd_case('script');
initial = p(7, 3, 200, 0.99);
[model, history] = ILA(u, a, initial);
drive = predistort(u, model);
output = pa(drive, a);
```

The first entry of `history.outputNMSEdB` is the error before training. Each subsequent entry follows one coefficient update. Calling `[model, history] = ILA()` runs the default case.

### Why the inverse is fitted to the drive

The feedback branch observes the PA output $y$ and knows the drive $x$ that produced it. It can therefore learn an inverse using pairs $(y,x)$. The upper branch then applies that fit to the next input. The implementation uses unit feedback gain.

For $B=\Phi(y)$ and $\lambda=10^{-3}$, [LSE.m](LSE.m) solves an augmented system,

$$
\widehat c=\underset{b}{\arg\min}\,
\left\|\begin{bmatrix}B\\ \sqrt{\lambda}I\end{bmatrix}b-
\begin{bmatrix}x\\0\end{bmatrix}\right\|_2^2.
$$

The extra rows penalize large coefficients when multiple columns explain the same tone. A useful diagnostic is the error for a pure phase rotation $y=e^{j\varphi}u$. Its magnitude error vanishes, but its relative complex squared error is $4\sin^2(\varphi/2)$. This is why the two NMSE values above can differ so much.

### Scope of the result

A steady complex tone has constant magnitude, so the memory-polynomial columns of its input are proportional after the initial transient. The drive can change amplitude and phase but cannot independently synthesize every cancelling harmonic in this example. The comparison also changes the PA drive level. Assessing broadband linearization at matched output power would require a separate experiment with a modulated waveform and held-out samples.

## Reconstruction notes

- `p.m` restores the parameter names used by the surviving code and the identity initialization given on slide 6. `ILA.m` implements the loop from the original `main.m` and returns the trained model and error history.
- `learning.m` preserves the old argument order and returns the trained coefficient vector. The former implementation wrote `coeff` and tried to read `coefficient`.
- `LSE.m` solves an augmented least-squares system with the original regularization. This avoids the singular-matrix warnings produced by the explicit inverse on the single-tone experiment.
- The archived error routine credited Mazen Abi Hussein (2008). This package includes a new norm-based implementation of the same four output fields. It works without `pwrdbm` or `fixpwr`. A component with zero reference energy returns `NaN`.
- `test_dpd.m` checks the delay convention, polynomial powers, an analytic one-tap fit, gain and phase handling, and both experimental settings.

## Original project presentation

[Digital Predistorter — Sorbonne, November 5, 2023 (10-page PDF)](docs/DPD-presentation.pdf). The original slides describe the amplifier model, predistortion method and simulations.

[TikZ source](../../assets/illustrations/drawings/dpd.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
