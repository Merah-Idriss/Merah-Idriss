# Field conversion and poster calculations

[Internship](../) · [Poster](../docs/angular-localization-poster.pdf) · [Field conventions](../data/) · [MATLAB experiments](../matlab/)

## Reproduce the poster

Use Python 3.10 or later in this directory. The supplied arrays contain all the inputs for the calculation.

~~~bash
python -m pip install -r requirements.txt
python poster_results.py
python -m unittest -v
~~~

[The calculation](poster_results.py) reproduces the single-source example and noise sweep with NumPy seed 2024. The single-source draw comes first. The same generator then produces 1,000 noise realisations at each SNR in increasing order. The peak is 50°, and the raw angular RMSE at 0 dB is 7.1362°. The moving average is 11.8910°.

[The tests](test_fields.py) check all nine RMSE values, the two bundled grids, a small complex-field round trip and rejection of truncated or inconsistent input.

## Convert another field export

[The converter](prepare_fields.py) keeps both spherical components and selects azimuths without rounding. For the original internship inputs, use the commands below with your own paths. The outputs must be new files.

~~~bash
python prepare_fields.py Efield.ffs selected-cst.mat --phi 30 210
python prepare_fields.py Efield.mat selected-matlab.mat --phi 30 210 --band-ghz 4 6
~~~

CST 3.0 text files supply their own frequencies and angle coordinates. The converter reads one frequency block at a time and checks that every coordinate grid matches the first. For the original axis-free MAT format, specify the band explicitly. The converter expects the 73 × 37 angular grid used in the internship.

To use another cut in MATLAB, set `cfg.file` to the new MAT path and `cfg.azimuthDeg` to one of the exported azimuths.
