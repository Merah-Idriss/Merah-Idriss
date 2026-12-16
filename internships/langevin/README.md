# Angular Localization with a Metamaterial Antenna

**Idriss Merah** · Institut Langevin and Sorbonne Université · Research internship · 2023–2024

[MATLAB code](matlab/) · [Python code](python/) · [Field data](data/) · [Research poster](docs/angular-localization-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![A 4 × 4 array feeds a single receive port. The best frequency match for one simulated signal occurs at 50 degrees.](../../assets/langevin.svg)

## How can a single port reveal an arrival angle?

An antenna array can estimate direction by comparing signals at several ports. I studied a compact antenna with **16 coupled resonators and a single port**. Its radiation pattern changes with frequency. A source arriving from a particular direction therefore leaves a characteristic pattern of amplitudes and phases across the band.

I built a dictionary of these patterns from the simulated electric field. With azimuth fixed at 30°, each of the 37 candidate polar angles has a complex signature sampled at 220 frequencies. The receiver finds the signature that best matches the observation.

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
