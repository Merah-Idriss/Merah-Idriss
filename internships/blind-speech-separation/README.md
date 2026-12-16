# Blind Speech Separation (BSS)

**Idriss Merah and Ahmed-Zakaria Ghecham** · École Nationale Polytechnique, Algiers · Engineering degree project defended on 26 June 2023

[MATLAB code](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab) · [Defense slides](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-degree-defense.pdf) · [Poster](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-poster.pdf) · [Engineering manuscript](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-dissertation.pdf) · [Paper preprint](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-preprint.pdf)

![Seven microphone channels pass through a time-frequency transform, adaptive whitening and IVA.](../../assets/illustrations/rendered/bss.png)

## Can seven microphones help separate three voices?

A microphone records several voices together with their echoes. The mix is slightly different at every sensor. We used those differences to recover the individual voices without knowing the room’s acoustic response in advance.

Our adaptive whitening stage tracks how the microphone signals vary together. At each frequency it reduces seven recordings to three components. Online independent vector analysis (IVA) then uses information across frequencies to keep each speaker’s contributions together.

## How adaptive whitening separates the voices

At frequency $f$ and frame $t$, each microphone hears a different mixture of the same sources. Write $\mathbf x_{ft}=A_f\mathbf s_{ft}+\mathbf n_{ft}$. After subtracting a running mean, the online algorithm updates the covariance of the centered vector $\widetilde{\mathbf x}$,

$$
R_{ft}=\alpha R_{f,t-1}+(1-\alpha)\widetilde{\mathbf x}_{ft}\widetilde{\mathbf x}_{ft}^{H}.
$$

Keep the three strongest eigenvectors $U_3$ and their eigenvalues $\Lambda_3$. A unitary matrix $V$ aligns the basis with the preceding frame. Away from the numerical eigenvalue floor,

$$
Q_{ft}=V^H\Lambda_3^{-1/2}U_3^H,\qquad
Q_{ft} R_{ft} Q_{ft}^H=I_3,\qquad
\mathbf y_{ft}=W_{ft}Q_{ft}\widetilde{\mathbf x}_{ft}.
$$

Seven microphone channels now give three whitened components. To keep the same speaker together across frequencies, IVA groups the output bins in a shared norm. Define

$$
r_{it}=\sqrt{\epsilon+\sum_f |y_{ift}|^2},\qquad
g_{ift}=y_{ift}/r_{it},\qquad
D_{ft}=\mathbf g_{ft}\mathbf y_{ft}^H.
$$

Before step limiting and row normalization, the natural-gradient update is

$$
\Delta W_{ft}=\eta_{ft}\,[\operatorname{diag}(\operatorname{diag}D_{ft})-D_{ft}]\,W_{ft}.
$$

The diagonal cancels, leaving the cross-component terms. The final projection expresses each separated signal at the chosen reference microphone.

[Whitening transform](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/matlab/+bss/whitener.m) · [Online IVA](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/matlab/+bss/online.m)

## From the testbed to the preprint

The [engineering dissertation](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-dissertation.pdf) and [defense](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-degree-defense.pdf) cover the algorithms and our experiments with a **UMA-16 v2** array. The [preprint](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-preprint.pdf), *Adaptive Whitening for Online Independent Vector Analysis in Blind Speech Separation Scenarios*, evaluates simulated reverberant mixtures with **seven microphones**.

| Mean signal-to-interference ratio after convergence | Conventional NG-IVA | Adaptive whitening and NG-IVA |
| --- | ---: | ---: |
| Two speakers | 10.83 dB | 12.06 dB |
| Three speakers | 5.62 dB | 11.75 dB |

The baseline used one microphone per speaker. Adaptive whitening used all seven. The largest gain came in the three-speaker case, at the cost of an eigendecomposition for each frequency bin and frame.

## Compare whitening and array size

The [joint repository](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2) includes online NG-IVA, AuxIVA, offline IVA and ILRMA. The [one-second example](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/matlab/run_bss.m) creates synthetic sources in memory and needs no recording equipment.

From the [MATLAB directory](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab), run the [controlled comparison](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/matlab/compare_whitening.m). It first holds the two microphones fixed and switches on whitening. It then uses all four microphones on the same synthetic signals.

~~~matlab
r = compare_whitening();
disp([r.siSdrDb r.meanDb])
~~~

![Mean SI-SDR for three synthetic runs and the envelopes of source one and its estimate.](https://raw.githubusercontent.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/main/docs/whitening-comparison.svg)

This example uses scale-invariant signal-to-distortion ratio (SI-SDR) and one second of synthetic signals. The [experiment guide](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab#what-does-each-microphone-contribute) explains how to run it with your own aligned recordings.

**Supervisors** · Prof. Adel Belouchrani and Dr. Soufiane Tebache, LDCCP

[Research internships](../) · [Portfolio](../../)

[TikZ source](../../assets/illustrations/drawings/bss.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
