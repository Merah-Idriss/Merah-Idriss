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

[Reference waveforms and convergence](figures/script.png) · [Preset definitions](dpd_case.m)

## Which error does the receiver measure?

The script and presentation use different tone frequencies, sampling rates and update counts. The `script` and `slides` presets retain these settings. Interpret their errors using the signal being compared.

- **PA output** compares the transmitted complex samples $y$ with the unit-gain target $u$. It retains gain and phase errors. Use `result.outputNMSE.Z` for this quantity.
- **Feedback** runs the fitted polynomial once more on $y$, matches the RMS level of the result to that of $u$, then compares magnitudes. Use `result.feedbackNMSE.Mag` for the historical result. RMS matching cancels the positive peak scaling used in the original script.

Both metrics include the initial samples affected by zero padding. For the complex comparison the error is

$$
10\log_{10}\!\left(\frac{\sum_n |y[n]-u[n]|^2}{\sum_n |u[n]|^2}\right).
$$

For the magnitude comparison, replace $y$ by the magnitude of the RMS-matched feedback signal and $u$ by $|u|$.

## How the training loop works

![The postinverse estimates the PA drive from its output, and the training loop copies the fitted coefficients back to the predistorter.](../../assets/illustrations/rendered/dpd.png)

Write the PA response as $y[n]=\sum_{k\in\mathcal K} a_k x[n]^k$, where $\mathcal K$ contains the active polynomial orders. For a predistorter of order $P$ and memory depth $D$, the basis has $PD$ columns.

$$
\Phi_{k,\ell}(z)[n] = z[n-\ell]\,|z[n-\ell]|^{k-1},
\qquad k=1,\ldots,P,\quad \ell=0,\ldots,D-1.
$$

Initially the first coefficient is one and all remaining coefficients are zero. At each update the model generates the PA drive $x=\Phi(u)c$, measures $y=\mathrm{PA}(x)$ and learns a postinverse that maps $y$ back to $x$.

$$
\hat c = \arg\min_b \left(\|\Phi(y)b-x\|_2^2 + \lambda\|b\|_2^2\right),
\qquad c \gets (1-\eta)c+\eta\hat c .
$$

The penalty $\lambda\ge0$ controls regularization and $0<\eta\le1$ controls how quickly the fit replaces the previous coefficients. The fitted model can be reused with a new input vector and a new PA coefficient vector. Each PA coefficient multiplies the corresponding positive power of its input.

```matlab
[u, a, initial] = dpd_case('script');
[model, history] = ILA(u, a, initial);

drive = predistort(u, model);
output = pa(drive, a);
```

The first entry of `history.outputNMSEdB` is the error before training. Each subsequent entry follows one coefficient update. Calling `[model, history] = ILA()` runs the default case.

### Why the inverse is fitted to the drive

The feedback branch observes the PA output $y$ and knows the drive $x$ that produced it. It can therefore learn an inverse using pairs $(y,x)$. The upper branch then applies that fit to the next input. The implementation uses unit feedback gain.

For $B=\Phi(y)$ and $\lambda>0$, [LSE.m](LSE.m) solves an augmented system,

$$
\widehat c=\underset{b}{\arg\min}\,
\left\|\begin{bmatrix}B\\ \sqrt{\lambda}I\end{bmatrix}b-
\begin{bmatrix}x\\0\end{bmatrix}\right\|_2^2.
$$

The extra rows penalize large coefficients when multiple columns explain the same tone. A useful diagnostic is the error for a pure phase rotation $y=e^{j\varphi}u$. Its magnitude error vanishes, but its relative complex squared error is $4\sin^2(\varphi/2)$. This is why the two NMSE measures can differ so much.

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
