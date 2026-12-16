# Estimating arrival angles from simulated fields

[Project](../) · [Input data](../data/) · [Report](../docs/internship-report.pdf) · [Poster calculations](../python/)

## A first run

Start in this folder with MATLAB or GNU Octave. The examples load the bundled files relative to the code, restore the caller’s random state and need no communications toolbox.

~~~matlab
cfg = localization_config();
out = run_localization(cfg, false);
disp([cfg.singleDeg out.singleDeg])
disp([cfg.multipleDeg; out.multipleDeg])
test_localization()
~~~

Use `true` for plots. Set `cfg.snrDb = Inf` for exact on-grid recovery in the absence of noise. To try the other field export, start with `cfg = localization_config('cst');`. The two exports have different frequency grids and field values.

## Form a signature

![A single-port aperture gives one column of field samples for each candidate angle.](../../../assets/illustrations/rendered/langevin.png)

The [dictionary](+doa/dictionary.m) projects the simulated spherical components onto the selected Cartesian axis. For the default $y$ component, the signature at polar angle $\theta$ and known azimuth $\phi$ is proportional to

$$
d_f(\theta) = \left[\cos\theta\sin\phi \, F_\theta(f) + \cos\phi \, F_\phi(f)\right] e^{-j2\pi f R/c}.
$$

The [matching step](+doa/match.m) compares unit-norm vectors. The unknown complex gain cancels when taking the magnitude of the inner product. An incorrect range introduces a phase error that changes across frequencies and can shift the peak.

## Separate several pilot sequences

With $L$ sources and $N$ known pilot symbols, the observation is $X=AS+W$. Each row of $S$ belongs to one source. The receiver needs $N\geq L$ and independent rows. It solves the least-squares problem using MATLAB right division, normalises each column of the fitted $A$ separately, then computes $|d_\theta^{\mathrm H}a_\ell|$ for each unit-norm pair.

The [driver](run_localization.m) uses the report’s 20 km and 5 dB setting and the original script’s 25 pilot symbols. It adds noise after mixing the sources, as in the report. To use the multi-source script’s 1 km and 10 dB settings, set `cfg.rangeM = 1000;` and `cfg.snrDb = 10;`.

For a full-row-rank pilot matrix, the normal equations give the fitted signatures and the following maximum-correlation estimates,

$$
\widehat A=XS^H(SS^H)^{-1},
\qquad \widehat\theta_\ell=\arg\max_\theta
\frac{|d_\theta^H\widehat a_\ell|}
{\|d_\theta\|_2\|\widehat a_\ell\|_2}.
$$

## Explore uncertainty

~~~matlab
cfg = localization_config();
s = run_sweeps(cfg, false);
disp([s.snrGridDb(:) s.snrRmseDeg(:) s.snrMovingMeanDeg(:)])
disp([s.rangeErrorM(:) s.rangeRmseDeg(:)])
~~~

[The sweeps](run_sweeps.m) use 1,000 draws for each of nine SNRs at 1 km and eleven range offsets around 20 km. The actual range is the assumed range plus the offset in metres. The [noise model](+doa/observe.m) scales independent circular Gaussian noise by the signal power at each frequency, matching the original per-frequency calibration. RMSE is the square root of the mean squared angular error, in degrees.

In GNU Octave 9.4.0, seed 2024 gave a single-source estimate of 45° for the 50° input and estimates of 10°, 20° and 30° for the pilot example. The poster uses NumPy’s random generator, which gives a different noise sequence even with the same seed. Use [the Python calculation](../python/poster_results.py) to match the poster exactly.

## Original scripts

| Internship file | Current entry point |
| --- | --- |
| `correlation.m` | [Single-source scan](run_localization.m) and [normalised matching](+doa/match.m) |
| `multiple_sources.m` | [Pilot generation](run_localization.m) and [least-squares separation](+doa/match.m) |
| `montecarlo_SNR.m` | [SNR sweep and moving mean](run_sweeps.m) |
| `Montecarlo_distance.m` | [Range mismatch sweep](run_sweeps.m) |
| `acquistion.py` | [CST and MAT importer](../python/prepare_fields.py) |

The [checks](test_localization.m) exercise both inputs, scaling by a complex gain, non-real pilots, angle-grid validation, rank-deficient pilots and repeatability.
