# Field conversion and poster calculations

[Internship](../) · [Poster](../docs/angular-localization-poster.pdf) · [Field conventions](../data/) · [MATLAB experiments](../matlab/)

## Reproduce the poster

Use Python 3.10 or later in this directory. The supplied arrays contain all the inputs for the calculation.

~~~bash
python -m pip install -r requirements.txt
python poster_results.py
python -m unittest -v
~~~

[The calculation](poster_results.py) draws a noisy observation, then repeats the experiment across an SNR grid. The reference seed and the order of the draws are fixed in the script.

[The tests](test_fields.py) check the raw RMSE values, the two bundled grids, a small complex-field round trip and rejection of truncated or inconsistent input.

## How to read the plotted errors

![The single-source dictionary match and SNR sweep from the reference run.](../docs/angle-estimation.svg)

At SNR $\gamma$, let $\theta_0$ denote the true polar angle and $N$ the number of independent noise realizations. The pointwise root mean square error is

$$
e(\gamma)=\sqrt{\frac{1}{N}\sum_{n=1}^{N}(\widehat\theta_n(\gamma)-\theta_0)^2}.
$$

Smoothing averages neighbouring RMSE values after the square root. Use the raw curve when reporting accuracy at a particular SNR.

## Convert another field export

[The converter](prepare_fields.py) keeps both spherical components and selects azimuths without rounding. Use the azimuth cuts and frequency limits of the field export. The output must be a new file.

~~~sh
python prepare_fields.py --help
~~~

CST 3.0 text files supply their own frequencies and angle coordinates. The converter reads one frequency block at a time and checks that every coordinate grid matches the first. For the original axis-free MAT format, specify the band explicitly. The converter expects the 73 × 37 angular grid used in the internship.

To use another cut in MATLAB, set `cfg.file` to the new MAT path and `cfg.azimuthDeg` to one of the exported azimuths.
