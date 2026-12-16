# Validation notes

## PhD research examples

Run these commands from the respective project folders. Each row was checked in GNU Octave 9.4.0 with generated inputs.

| Project | Checks | Scope |
| --- | --- | --- |
| [ICC 2026](../research/ran-pruning/) | `test_icc2026()` | Expected retained count, association, load limits, throughput and coverage priorities |
| [GLOBECOM 2026](../research/mu-mimo/) | `check_mu_mimo()` | Analytical fixtures, rank, queue activity, per-realization processing and the two-cell example |
| [Split to Assist](../research/split-to-assist/) | `test_split()` | Conditional activity, rate bounds, I-TRP placement, channel caching and an 18-configuration network run |
| [Journal extension](../research/ran-pruning/journal/) | `test_ndi()` | Load balance, site retention, SVD power allocation, sleep and wake transitions |

The Split to Assist driver also completed the 41-point split grid for three activity models with the small example settings. These checks cover the public examples. Full conference simulation budgets, private operator studies and native MATLAB execution remain unverified.

## Research internships

Run each command from its linked directory. All three MATLAB suites passed in GNU Octave 9.4.0. The 5G and BSS examples use synthetic inputs. The Langevin tests use the supplied simulated fields.

| Directory | Command | Numerical checks |
| --- | --- | --- |
| [5G channel model](../internships/spatial-consistency/matlab/) | `test_spatial_consistency()` | Correlation, geometry, delay spread, path power, Doppler, static users and segment boundaries |
| [Speech separation](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab) | `test_bss()` and `test_comparison()` | Audio reconstruction, whitening, source assignment, all five modes, silence and repeatability |
| [Langevin angle estimation](../internships/langevin/matlab/) | `test_localization()` | Both field exports, noise-free recovery, pilot rank, reproducibility and range offsets |

The [Python tests](../internships/langevin/python/) also checked field conversion and all nine raw RMSE values on the poster. Run `python -m unittest -v` in the Python directory. These tests use exported fields and do not require CST.

The 50 m channel track, the nine-segment version and the five-position frequency grid also ran. The [25 m route](../internships/spatial-consistency/matlab/run_track_study.m) used 600 tones per snapshot. A separate small test checks the covariance against an explicit time and frequency average. The speech tests used synthetic mixtures and included the BSS Eval wrapper and [controlled comparison](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/matlab/test_comparison.m) with nonconsecutive microphones. Live UMA-16 acquisition, native MATLAB and the original system-level and speech experiments remain unverified.

## Ten portable projects

With the repository root as the current directory in MATLAB or GNU Octave, run

~~~matlab
check_portfolio
~~~

[The runner](../check_portfolio.m) checks the NDI synthetic model, a two-cell MU-MIMO network, the six-session wireless chain, LS-ESPRIT, the MIMO link, digital predistortion, Rician K estimates, antenna currents, Doppler and direction finding. It restores the original working directory, path and random state. The integrated suite passed in GNU Octave 9.4.0, including the waveform comparison across projects. A native MATLAB run remains unverified.

The [wireless chain](../engineering/wireless-chain/test_sessions.m) checks pulse timing, analytic QPSK error probability, channel power and recovery of a delayed frame. [The integration check](../engineering/wireless-chain/test_extensions.m) compares its samples with the ESPRIT and MIMO transmitters. [The ESPRIT tests](../engineering/esprit/run_tests.m) cover array geometry, waveform propagation, noiseless angle recovery, invalid inputs, reproducibility and CSV export. Session 6 uses simulated IQ or a supplied recording. The tests do not require a radio.

## Python RAN model

The seven tests for the independent single-period model passed with the standard library. Run them from the repository root with

~~~bash
cd research/ran-pruning
python -m unittest -v test_network.py
~~~

## Additional MATLAB exercises and research drivers

The original broader test runner also calls the teaching labs, file splitting and the full MATLAB geometry checks. From the repository root, run

~~~matlab
addpath('checks')
run_portfolio
~~~

This broader runner uses MATLAB features including tables and polygons. It is separate from the portable suite. The random deployment experiments require additional MATLAB functions and have not been run as part of these checks. All network demonstrations use synthetic inputs.
