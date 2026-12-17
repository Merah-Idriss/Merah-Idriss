# MIMO Wireless Communications Processing

[Code](main.m) · [Slides](docs/mimo-link-slides.pdf) · [Poster](docs/mimo-link-poster.pdf) · [Report](docs/mimo-report.pdf)

![Rows of the transmit block are time slots. The space-time code and spatial multiplexer share the same channel model.](../../assets/illustrations/rendered/mimo.png)

**Idriss Merah · Sorbonne Université · Digital communications**

At a fixed payload rate, should the transmitter use spatial diversity or send independent streams? This project compares **Alamouti space–time coding** and **spatial multiplexing** with the same pulse shaping, pilots and matched filters.

The MIMO layer was reconstructed from the surviving digital communications labs. The [implementation notes](docs/MODEL.md) explain which parts came from the labs, what changed and how the model was checked.

[Receiver model](docs/MODEL.md) · [Simulated error counts](reference/ber.csv) · [Validation](docs/VALIDATION.md)

## One waveform, two spatial strategies

The [wireless chain](../wireless-chain/) supplies the mapper, pulse shaping and matched filter. Let $N_t$ and $N_r$ be the numbers of transmit and receive antennas. With one time slot per row and one transmit antenna per column, a block $X\in\mathbb C^{T\times N_t}$ gives

$$
Y=XH^\top+W,\qquad H\in\mathbb C^{N_r\times N_t}.
$$

With independent unit-energy symbols in $S$, the spatial multiplexer sends $X_{\rm SM}=S/\sqrt{N_t}$ to normalize total mean slot energy. For the two transmit antennas required by the Alamouti code, the [encoder](+mimo/encode.m) sends

$$
X_{\rm A}=\frac1{\sqrt2}\begin{bmatrix}s_1&s_2\\-s_2^*&s_1^*\end{bmatrix}.
$$

The columns are orthogonal. The receiver can combine both time slots if the channel stays constant over the block.

### Channel estimation

For a pilot matrix $P\in\mathbb C^{T_p\times N_t}$ with full column rank, the [least-squares estimator](+mimo/estimate_channel.m) uses

$$
Y_p=P H^\top+N_p,\qquad
\widehat H^\top=P^\dagger Y_p.
$$

### Diversity combining versus spatial separation

For the first Alamouti symbol, the [receiver](+mimo/detect.m) combines the first observation with the conjugate of the second. Let $y_{r,t}$ be the sample at receive antenna $r$ in slot $t$.

$$
\widetilde s_1=\frac{\sqrt2}{\|\widehat H\|_F^2}
\sum_r\left(\widehat h_{r1}^*y_{r,1}+\widehat h_{r2}y_{r,2}^*\right).
$$

For independent streams, put $A=\widehat H/\sqrt{N_t}$. Zero forcing inverts the spatial mixing. MMSE adds a noise term to the Gram matrix,

$$
W_{\rm ZF}=A^\dagger,\qquad
W_{\rm MMSE}=(A^H A+N_0 I)^{-1}A^H.
$$

Before slicing, the MMSE implementation divides each output by its diagonal gain $[W_{\rm MMSE}A]_{ii}$. A weak singular mode makes ZF amplify noise by the reciprocal squared singular value. The MMSE regularizer limits that amplification. This explains why a strong shared line-of-sight component can help diversity and still hurt multiplexing.

## Run in MATLAB or GNU Octave

Open **engineering/mimo-link** as the current folder. The simulation uses base MATLAB operations and requires no Communications Toolbox. The reference run used GNU Octave 9.4.0. Keep the package folders named **+chain** and **+mimo**.

~~~matlab
run_tests
main
~~~

The quick run opens BER curves, transmit waveforms and receiver constellations. Its output goes to **results/local/**. The variable **trace** contains the bits, complex waveform samples, pilot matrix, true and estimated channels, equalized symbols and detected bits for one frame.

To rerun the full experiment without a graphics window, use

~~~matlab
cfg = mimo_config('study');
out = run_study(cfg);
write_results(out);
~~~

Use **plot_ber(out)** to display the new results. The [reference CSV](reference/ber.csv) lists errors and frame counts for each receiver.

## What changes at the same payload rate?

A space–time code with symbol rate $R_c$ and constellation size $M_c$ carries $R_c\log_2 M_c$ bits per data slot. With $N_s$ independent streams of modulation order $M_s$, spatial multiplexing carries $N_s\log_2 M_s$. To compare reliability at equal payload rate, choose compatible alphabets and keep the total transmit energy fixed.

$$
R_c\log_2 M_c=N_s\log_2 M_s,\qquad
R_{\rm net}=\frac{T_d}{T_d+T_p}\,R_c\log_2 M_c.
$$

Here $T_d$ and $T_p$ count data and pilot slots. In the [reference BER curves](figures/ber_comparison.png), the Rician channel includes a rank-one line-of-sight component. It can reduce deep fades for diversity combining while making spatial streams harder to separate.

## Follow one frame through the receiver

Use `inspect_frame(true)` to compare observations before and after equalization with the ideal constellation. The frame inspector also returns both channel matrices and the bit error rates.

~~~matlab
t = inspect_frame(false);
disp(t.H)
disp(t.Hhat)
disp(t.ber)       % ZF and MMSE, both streams combined
~~~

## Try a different experiment

~~~matlab
cfg = mimo_config('quick');
cfg.channels = {'Rician'};
withPilots = run_study(cfg);
cfg.csi = 'perfect';
knownChannel = run_study(cfg);
disp(withPilots.ber)
disp(knownChannel.ber)
~~~

Compare estimated and perfect channel knowledge with the same frames, pilots and noise. The [configuration](mimo_config.m) selects the fading law, SNR grid and pilot overhead.

| Location | Role |
| --- | --- |
| [Original chain adapted to MATLAB functions](+chain) | QAM, RC/RRC design, waveform filters, Rayleigh and Rician fading |
| [MIMO layer](+mimo) | Antenna mapping, pilots, channel mixing, LS estimation, combining and detection |
| [Study driver](run_study.m) | Paired Monte Carlo sweeps, BER, FER and estimation error |
| [Tests](tests) | Waveform, receiver and analytical checks |
| [Figures](figures) | Editable TikZ and PGFPlots sources with PNG exports |
| [Reference run](reference) | CSV and exact plotting inputs |

[TikZ source](../../assets/illustrations/drawings/mimo.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
