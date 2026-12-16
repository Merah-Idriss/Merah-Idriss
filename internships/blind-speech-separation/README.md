# Blind Speech Separation (BSS)

**Idriss Merah and Ahmed-Zakaria Ghecham** · École Nationale Polytechnique, Algiers · Engineering degree project defended on 26 June 2023

[MATLAB code](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab) · [Defense slides](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-degree-defense.pdf) · [Poster](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-poster.pdf) · [Engineering manuscript](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-dissertation.pdf) · [Paper preprint](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-preprint.pdf)

![Seven microphones, one at the centre and six around it, feed a whitening stage and an online NG-IVA filter with three estimated sources.](../../assets/speech-separation.svg)

## Can seven microphones help separate three voices?

A microphone records several voices together with their echoes. The mix is slightly different at every sensor. We used those differences to recover the individual voices without knowing the room’s acoustic response in advance.

Our adaptive whitening stage tracks how the microphone signals vary together. At each frequency it reduces seven recordings to three components. Online independent vector analysis (IVA) then uses information across frequencies to keep each speaker’s contributions together.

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
