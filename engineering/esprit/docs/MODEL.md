# From 16-QAM frames to arrival angles

[Project overview](../README.md) · [Reference measurements](../reference/performance.csv)

## 1. The physical experiment

A uniform linear array receives independent, narrowband plane waves from far-field sources. Angles are measured from broadside. The model assumes a calibrated array, known source count, synchronized symbols, and a channel that remains fixed during a frame.

| Parameter | Default |
| --- | ---: |
| Sensor count $M$ | 10 |
| Angles | −20°, 15°, 60° |
| Carrier frequency and wavelength | 5 GHz and 6 cm |
| Sensor spacing $d$ | 0.47 wavelengths, or 2.82 cm |
| Symbol rate and sample rate | 10 ksymbols/s and 20 ksamples/s |
| Data per source | 400 independent bits, 100 16-QAM symbols |
| Root-raised-cosine pulse | Roll-off 0.5, span 16 symbols, 2 samples per symbol |
| SNR grid | −30 to 30 dB in 5 dB steps |
| Trials and angular tolerance | 1,000 per SNR, 5° |

For sensor index $m=0,\ldots,M-1$, the steering entry is

$$
a_m(\theta)=\exp\left(-j 2\pi m\alpha\sin\theta\right),\qquad \alpha=d/\lambda.
$$

The reference sensor has unit response. [aVec](../aVec.m) returns one row per direction. [propagation](../propagation.m) transposes those rows without conjugating them to form the columns of $A$. Conjugating the array response would reverse the angle signs.

At fixed $d/\lambda$, changing the carrier updates the physical spacing and wavelength together. The simulated phase step remains unchanged.

## 2. Frame generation and noise

Each source has its own column of bits. Gray-mapped 16-QAM uses in-phase and quadrature levels of ±1 and ±3. The pulse has unit energy. Both tails are kept, so 100 symbols become $(100-1)\times2+33=231$ waveform samples per source.

The simulation uses the complex envelope. For a common carrier $c[n]$ with unit magnitude, linear propagation gives

$$
\overline{c[n]}\,A\big(c[n]s[n]\big)=A s[n].
$$

This cancellation relies on the shared carrier and memoryless array model. Frequency offsets, multipath and wideband propagation delays are outside this experiment.

The noise scaling follows the original script. With $Y=AS$, waveform length $N_w$, samples per symbol $q$, and the configured SNR $\gamma$ in dB, sensor $m$ receives independent complex Gaussian samples with variance

$$
\sigma_m^2 =
q\,10^{-\gamma/10}\frac{1}{N_w}
\sum_{n=1}^{N_w}|Y_{m,n}|^2 .
$$

The power includes all sources and both pulse tails. A finite frame can therefore give different noise variances at different sensors. This axis represents the original aggregate power convention. Comparing it to a per-source SNR or an $E_b/N_0$ curve requires a conversion.

The receive pulse is the conjugate time reversal of the transmit pulse. Each filter contributes 16 samples of group delay. Valid convolution selects the first symbol at full-convolution index 33 in MATLAB. Sampling every two samples then gives exactly 100 snapshots.

| Array | Rows × columns for one default frame |
| --- | --- |
| frame.bits | 3 × 400 |
| frame.symbols | 3 × 100 |
| frame.transmitted | 3 × 231 |
| frame.steering | 10 × 3 |
| frame.noiseless and frame.received | 10 × 231 |
| X returned by simulateFrame | 10 × 100 |

## 3. Why two subarrays recover the angles

Collect the snapshots in $X\in\mathbb C^{M\times N}$ and form $\widehat R=XX^H/N$. Keep the $L$ eigenvectors with the largest eigenvalues as columns of $E_s$.

In the noiseless, full-rank case, $E_s=AT$ for some invertible $T$. Dropping the last sensor forms $A_1$ and dropping the first forms $A_2$. Each column in $A_2$ acquires one additional phase step,

$$
A_2=A_1\Phi,\qquad
\Phi=\operatorname{diag}\left(e^{-j2\pi\alpha\sin\theta_\ell}\right)_{\ell=1}^{L}.
$$

Apply the same row selections to $E_s$. Then $E_2=E_1T^{-1}\Phi T$. Similar matrices share their eigenvalues, so the unknown basis $T$ does not change the phase steps. Under noise, [estimate](../+esprit/estimate.m) solves

$$
\widehat\Psi=\arg\min_{\Psi}\|E_2-E_1\Psi\|_F^2,\qquad
\widehat u_\ell=-\frac{\arg\lambda_\ell(\widehat\Psi)}{2\pi\alpha}.
$$

MATLAB's backslash operator solves this least-squares problem directly. The code clips the noisy sine estimate to $[-1,1]$ before applying the inverse sine in degrees. It flags excursions beyond roundoff so they can be counted separately.

The estimator requires $L<M$, at least $L$ snapshots, and enough independent modes in both the data and the first subarray. Fully coherent sources can violate this rank condition. At exactly half-wavelength spacing, the two endfire directions have the same phase. The configuration rejects that ambiguity.

## 4. How the results are scored

Each trial sorts the true and estimated angles in ascending order. This gives the minimum sum of squared angular errors for one-to-one pairing on a line. It measures accuracy by angular rank. The simulation does not track persistent transmitter identities.

For source index $\ell$ and $T$ trials, the angular RMSE is

$$
\mathrm{RMSE}_\ell =
\sqrt{\frac{1}{T}\sum_{t=1}^T
(\widehat\theta_{t,\ell}-\theta_\ell)^2}.
$$

A hit requires an absolute error at most equal to the tolerance and a root inside the visible sector. Projected estimates contribute their bounded error to RMSE and count as misses. The projection rate records their frequency. Joint success requires every source to pass in the same trial.

[runStudy](../+esprit/runStudy.m) stores summary arrays by SNR and sorted angle. Its optional second output keeps individual trials by trial, angle and SNR. The CSV repeats the joint success probability for each angle at the same SNR.

## 5. Changes from the original experiment

| Original issue | Implementation |
| --- | --- |
| Mapping and filtering used partially populated source matrices in a loop | One independent bit column per source, processed together |
| Common carrier applied and immediately removed | Equivalent complex baseband propagation |
| Delay compensation depended on the missing receiver helper | One compensation inside the matched filter |
| Covariance divided by the largest matrix dimension | Divide by the actual snapshot count |
| Explicit inverse of the normal equations | Direct least-squares solve |
| Inverse sine could produce complex angles under noise | Bound the sine estimate and report the affected trials |
| The stored root error was divided by the trial count after taking the square root | Average squared errors before taking the square root |
| A natural logarithm scaled the error plot and the probability axis carried dB units | RMSE in degrees and probability on a linear scale |
| Three fixed source counters | Derive the number of sources from the configuration |

The three original interfaces are [Generation](../Generation.m), [propagation](../propagation.m) and [aVec](../aVec.m). The four bundled helpers share the [wireless chain](../../wireless-chain/) and come from [the MIMO waveform package](../../mimo-link/+chain/) at source revision `6b4ca1edee0f1ef57a19bdccf346b85af3526c49`. They stay local so this folder is self-contained. [test_extensions.m](../../wireless-chain/test_extensions.m) checks that the current implementations still generate identical samples. The reference curves are new simulations with the corrections above.
