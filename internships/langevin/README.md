# Angular Localization with a Metamaterial Antenna

**Idriss Merah** · Institut Langevin and Sorbonne Université · Research internship · 2023–2024

[MATLAB code](matlab/) · [Python code](python/) · [Field data](data/) · [Internship slides](docs/langevin-slides.pdf) · [Research poster](docs/angular-localization-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![A resonator array produces a frequency signature for each candidate angle. The strongest normalized match gives the estimate.](../../assets/illustrations/rendered/langevin.png)

## How can a single port reveal an arrival angle?

An antenna array can estimate direction by comparing signals at several ports. I studied a compact antenna with **coupled resonators and a single port**. Its radiation pattern changes with frequency. A source arriving from a particular direction therefore leaves a characteristic pattern of amplitudes and phases across the band.

I built a dictionary from the simulated electric field. For a fixed azimuth $\phi$, the column for polar angle $\theta\in\mathcal G$ contains a complex response at each of $N_f$ frequencies. The receiver finds the column that best matches the observation.

## How a frequency sweep encodes direction

The antenna has one output port. Across frequency, its responses form a vector. At fixed azimuth $\phi$, the default [field projection](matlab/+doa/dictionary.m) uses the Cartesian $y$ component of the spherical field and the propagation phase for range $r$.

$$
e_y(f,\theta)=\sin\phi\cos\theta\,E_\theta(f,\theta)+\cos\phi\,E_\phi(f,\theta),
$$

$$
d_\theta(f)=e_y(f,\theta)e^{-j2\pi fr/c},
\qquad \widetilde{\mathbf d}_\theta=
\mathbf d_\theta/\|\mathbf d_\theta\|_2.
$$

An unknown complex gain can rotate or scale the entire vector. Eliminating it from the least-squares fit leaves a normalized correlation search,

$$
\widehat\theta=\underset{\theta\in\mathcal G}{\arg\max}\,
\frac{|\mathbf d_\theta^H\mathbf y|}{\|\mathbf d_\theta\|_2\|\mathbf y\|_2}.
$$

For $K$ simultaneous sources, [the receiver](matlab/+doa/match.m) first separates their signatures. Let $S\in\mathbb C^{K\times N}$ contain the known pilots, with one sequence per row. Given $N\ge K$ and full row rank, the least-squares fit is

$$
Y=AS+W,\qquad \widehat A=YS^H(SS^H)^{-1}.
$$

Each column of $\widehat A$ gets its own angle search. Identical pilot sequences make the corresponding sources indistinguishable in this model.

## What the experiments show

A constant unknown complex gain disappears in the normalized score. A range error $\Delta r$ changes the phase by $-2\pi f\Delta r/c$, so its effect varies across the sweep and can shift the strongest match. The [MATLAB sweeps](matlab/) vary range and noise separately.

The candidate grid limits which directions the estimator can return. Its spacing alone cannot establish the antenna’s angular resolution. The [original plots](docs/angle-estimation.svg) and [poster calculation](python/poster_results.py) document the reference experiment.

## Run the experiments

In the [MATLAB directory](matlab/), run

~~~matlab
cfg = localization_config();
r = run_localization(cfg, false);
disp([cfg.multipleDeg; r.multipleDeg])
s = run_sweeps(cfg, false);
disp([s.snrGridDb; s.snrRmseDeg])
test_localization()
~~~

The supplied [complex field cuts](data/) let you run the examples without installing CST. The [Python importer](python/prepare_fields.py) reads new exports. The [analytical examples](../../engineering/metasurface/) illustrate the same estimator using generated patterns.

**Supervisors** · Julien de Rosny and Abdelwaheb Ourir, Institut Langevin

[Research internships](../) · [Portfolio](../../)

[TikZ source](../../assets/illustrations/drawings/langevin.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
