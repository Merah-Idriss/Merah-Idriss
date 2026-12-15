# Validation record

[Project overview](../README.md) · [Model](MODEL.md)

All numerical results in this package were generated with GNU Octave 9.4.0. All 25 MATLAB files passed MISS_HIT syntax and lint checks targeting MATLAB R2021a. A native MATLAB run remains unverified. Monte Carlo draws can differ between runtimes.

## Agreement with the original Live Scripts

During reconstruction, the Session 5 MATLAB code cells were extracted into a separate test directory. For 50 QPSK symbols and 50 16-QAM symbols, the original and new mappings and demappings matched exactly. At roll-off 0.5, span 16 and two samples per slot, the largest absolute tap difference was below 2 × 10⁻¹⁶. After compensating the original receive delay, the largest difference in matched-filter outputs was below 2 × 10⁻¹⁵. This check covers the original modulation and filtering only. The new project can run independently of those Live Scripts.

## Repeatable checks

Run **run_tests** from the project root. The tests cover all Gray labels, singular pulse samples, frame boundaries, circular fading statistics, Rician K-factor, pilot orthogonality, noiseless bit recovery for every configuration, a complex two-antenna channel, and finite-noise receiver equations. Test fixtures also check rank deficiency, repeatability, a partial last batch and perfect-CSI mode.

The physical layer check uses QPSK, perfect CSI, 5 dB total slot SNR and 6,000 independent frames of 32 payload slots per case. Gaussian noise is inserted before matched filtering. For Rayleigh fading, numerical integration of the coherent QPSK formula gives an independent benchmark

$$
P_b=\frac{1}{\pi}\int_0^{\pi/2}
\left(1+\frac{\gamma}{2N_t\sin^2\theta}\right)^{-D}\,d\theta .
$$

Here $\gamma=E_s/N_0$, $D=N_tN_r$ for Alamouti, $D=1$ for SISO and $D=N_r-N_t+1$ for ZF. The AWGN reference is $\frac12\operatorname{erfc}(\sqrt{\gamma/2})$. The checks allow five estimated frame-based standard errors plus 0.0001 for finite-sample and filter effects.

| Configuration | Measured BER | Analytical BER | Frame-based standard error |
| --- | ---: | ---: | ---: |
| AWGN | 0.037719 | 0.037679 | 0.000306 |
| Rayleigh SISO | 0.108219 | 0.108664 | 0.001482 |
| Rayleigh Alamouti 2 × 1 | 0.074987 | 0.074992 | 0.001020 |
| Rayleigh Alamouti 2 × 2 | 0.018445 | 0.018048 | 0.000399 |
| Rayleigh ZF 2 × 2 | 0.170944 | 0.167766 | 0.001405 |

A separate pilot-only test checks the ideal LS channel MSE against $N_tN_0/L$. These benchmarks isolate specific parts of the receiver. The [full results](../reference/ber.csv) use pilot-based CSI and the original pulse shaping. No theoretical fit is assumed for those curves.

## Reproducing the reference sweep

~~~matlab
run_tests
cfg = mimo_config('study');
out = run_study(cfg);
write_results(out);
plot_ber(out)
~~~

The supplied sweep uses seed 2305 and batches of 100 frames. Keep the batch size fixed for replay, since changing it alters the order of the random draws. With two channels, nine SNR points and seven receivers the CSV contains 126 rows. Each point uses 4,608,000 or 9,216,000 data bits. The trace used for the scatter plot is a separate 1,000-slot example.
