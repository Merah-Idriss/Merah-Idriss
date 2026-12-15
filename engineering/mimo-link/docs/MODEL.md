# From the Sorbonne labs to MIMO

[Project overview](../README.md) · [Checks](VALIDATION.md)

## What was recovered and what was rebuilt

The source archive was **Digital Comm end to end communication chain project.zip**. Session 5 contained the newest combined signal-space chain. Its seven Live Script helpers became plain MATLAB functions in [the chain package](../+chain). The MIMO encoder, pilot design, estimators, receivers and experiments are new reconstructions. The results are new simulations.

| Source | Adaptation |
| --- | --- |
| Session 1, mapping_QAM and demapping_QAM | Original raw amplitudes and Gray labels, vectorized over frames. In 16-QAM the first Q bit equals zero for positive Q. |
| Session 1, symbol_estimation_QAM | Completed the empty QPSK branch and replaced the 16-point search with equivalent nearest-level thresholds. |
| Session 2, raised_cosine | Preserved the RC/RRC expressions with analytical limits, unit energy and a local normalized sinc. |
| Session 3, convolution_TX and convolution_RX | Retained the full transmit pulse tails. Matched filtering uses valid convolution and compensates both delays inside the receiver. |
| Session 4, generate_channel | Corrected the shared in-phase and quadrature draw. Added independent matrix entries and a rank-one specular component. |
| Session 5, main signal-space simulation | Preserved the pilot-first frame, flat block fading, waveform noise, matched filter and BER loop. Replaced scalar division with MIMO least squares and spatial detection. |


## Frame and energy conventions

A frame is processed independently with its two pulse tails. Time runs along rows of waveforms, followed by antennas and frames. Channels have dimensions $N_r\times N_t\times F$. Information bits and estimated symbol streams use one column per frame. The receiver preserves the original serial bit order.

The raw QPSK and 16-QAM constellations have average energy 2 and 10. The transmitter divides by the square root of that energy, then shares unit energy between the active antennas. For time on rows the two encoders are

$$
X_{\mathrm{STBC}}=\frac1{\sqrt2}\begin{bmatrix}s_1&s_2\\-s_2^*&s_1^*\end{bmatrix},
\qquad
X_{\mathrm{SM}}=\frac1{\sqrt2}\begin{bmatrix}q_1&q_2\\q_3&q_4\end{bmatrix}.
$$

The orthogonal pilot matrix satisfies $P^H P=(L/N_t)I$. For two transmit antennas the second sequence alternates in sign relative to the first, so $L$ must be even. Across the two antennas, each pilot slot also has energy one. Payload length must be even for Alamouti pairs.

The pulse has roll-off 0.5, span 16 and two samples per slot. The original 100 MHz symbol rate sets the time axis. Each 33-tap RRC filter has 16 samples of delay. Their cascade places the first decision at MATLAB index 33. A finite span leaves small residual intersymbol interference. The sweep counts data bits alone. Reported net rates include pilots but exclude filter tails, synchronization, coding and retransmissions.

## Channel and receiver

For one complex baseband sample the received vector is $y=Hx+n$. The model assumes perfect timing, no carrier offset and a constant channel throughout the frame. The SNR is total transmitted slot energy divided by noise variance per receive branch. With $E_s=1$, the complex noise variance is $N_0=10^{-\mathrm{SNR}_{\rm dB}/10}$. Each real component has variance $N_0/2$. Unit-energy matched filtering preserves the noise variance. Noise power is independent of the realized fade. A payload-only conversion to bit energy subtracts $10\log_{10}(R)$ dB from the slot SNR for $R$ bits per slot.

Rayleigh fading has independent proper complex Gaussian entries with mean power one. The Rician case uses

$$
H=\sqrt{\frac{K}{K+1}} e^{j\pi}a_r a_t^H + \sqrt{\frac{1}{K+1}}G,
\qquad [a(\theta)]_m=e^{j\pi m\sin\theta},\quad m=0,\ldots,N-1.
$$

Here $K=10^{K_{\mathrm{dB}}/10}$ and $G$ is Rayleigh. Half-wavelength arrays use illustrative arrival and departure angles of −25° and 20°. The phase at the first port follows the lab. Each entry has unit mean power. A single plane wave yields a rank-one deterministic term. This is one geometry, not a universal model of line-of-sight MIMO.

For pilot observations with time on rows, $Y_p=PH^T+N_p$. The receiver solves for the transpose with MATLAB left division. The optional perfect-CSI mode retains the same pilot overhead. With estimated channel entries $h_{ri}$, the Alamouti combiner uses

$$
\hat s_1=\frac{\sqrt2}{\|H\|_F^2}\sum_r(h_{r1}^*y_{r,1}+h_{r2}y_{r,2}^*),
\quad
\hat s_2=\frac{\sqrt2}{\|H\|_F^2}\sum_r(h_{r2}^*y_{r,1}-h_{r1}y_{r,2}^*).
$$

For spatial multiplexing, let $A=\widehat{H}/\sqrt2$. ZF uses the pseudoinverse. In rank-deficient cases it yields a minimum-norm solution and cannot recover two arbitrary streams. The linear MMSE receiver uses $W=(A^H A + N_0 I)^{-1}A^H$ and divides each output by its diagonal response in $WA$ before slicing. It treats the estimated channel as known and uses the thermal noise variance. It does not explicitly model estimation error.

## Interpreting the Monte Carlo arrays

The axes of **out.ber**, **out.bitErrors**, **out.fer**, **out.berSE** and **out.channelMSE** are SNR, receiver and channel. Use **out.labels** for the order. The suffix 4 or 8 denotes the combined bits per payload slot. Within each channel, configurations share the relevant bit prefix, channel submatrix and standard noise. SNR points share the same draws. Different frames are independent.

Each BER is total bit errors divided by payload bits. FER counts frames with one or more wrong bits. The standard error uses the sample standard deviation of per-frame bit error fractions divided by the square root of the number of frames. This preserves within-frame error correlation. Zero observed errors give zero empirical standard error and do not establish zero underlying BER. Channel MSE averages squared error per complex coefficient.

## Rebuilding the illustrations

From **figures/** compile **cover.tex** and **ber_comparison.tex** with pdfLaTeX, TikZ and PGFPlots. Run **inspect_frame(true)** in the project folder for a constellation plot.

The BER curves read the archived data under **reference/**. To try a new dataset without overwriting the reference, use **write_results(out)** and run **addpath('figures')** followed by **export_constellations()** from the project root. Redirect the data paths in a copy of the figure sources to **results/local/**. The README tables describe the supplied reference run.
