# Angular Localization with a Metamaterial Antenna

**Idriss Merah** · Institut Langevin and Sorbonne Université · Research internship · 2023–2024

[MATLAB code](matlab/) · [Python code](python/) · [Field data](data/) · [Research poster](docs/angular-localization-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![The resonator array supplies a dictionary. The simulated score peaks at 50 degrees.](../../assets/illustrations/rendered/langevin.png)

## How can a single port reveal an arrival angle?

An antenna array can estimate direction by comparing signals at several ports. I studied a compact antenna with **16 coupled resonators and a single port**. Its radiation pattern changes with frequency. A source arriving from a particular direction therefore leaves a characteristic pattern of amplitudes and phases across the band.

I built a dictionary of these patterns from the simulated electric field. With azimuth fixed at 30°, each of the 37 candidate polar angles has a complex signature sampled at 220 frequencies. The receiver finds the signature that best matches the observation.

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

For three simultaneous sources, [the receiver](matlab/+doa/match.m) first fits $Y=AS+N$ using the known three-row pilot matrix $S$. With independent rows, $\widehat A=YS^H(SS^H)^{-1}$. Each fitted column then gets its own angle search. A range error introduces a phase slope across frequency, which a single complex gain cannot absorb.

## What the experiments show

![A 50° source gives the strongest match at 50°. For a separate 60° source the raw angular RMSE at 0 dB is 7.14°.](docs/angle-estimation.svg)

- **One source.** The poster’s 5 dB example peaks at **50°**, the simulated direction. The receiver knows the range of 20 km.
- **Noise sensitivity.** For a 60° source at 1 km, the root mean square error at 0 dB is **7.14°** over 1,000 trials. The moving mean across the five SNR settings from −10 to 10 dB is **11.89°**.
- **Three sources.** In Figure 11 of the [report](docs/internship-report.pdf), the estimated directions are **10°, 20° and 30°**. Independent pilot sequences let the receiver fit the three signatures separately. Identical sequences would leave only their sum.

The 5° spacing is the search grid. These simulations do not establish a hardware resolution limit. The [poster calculation](python/poster_results.py) recomputes the values behind both plots above. The [MATLAB experiments](matlab/) use independent noise draws and also test errors in the assumed range.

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
