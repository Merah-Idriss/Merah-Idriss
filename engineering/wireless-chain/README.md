# End-to-End Wireless Communication Chain

**Idriss Merah · Sorbonne Université · WaveWiCom**

[Six MATLAB sessions](run_sessions.m) · [Waveform functions](+radio/) · [Presentation](docs/wireless-chain-slides.pdf) · [Poster](docs/wireless-chain-poster.pdf) · [Tests](test_sessions.m)

A receiver gets a stream of complex samples. Which samples belong to the frame, where should it take one decision per symbol, and how can it tell a phase rotation from a different QAM point? These six sessions build the receiver one operation at a time.

![From bits and QAM to pulse shaping, a noisy fading channel, synchronization, matched filtering and payload decisions.](../../assets/illustrations/rendered/chain.png)

Read the top row from left to right and the bottom row back to the bit comparator. The model uses complex baseband signals. A shared carrier reference removes the need to sample an RF oscillation. The final session estimates the unknown frame offset.

## Run the six sessions

From `engineering/wireless-chain` in MATLAB or GNU Octave, run

~~~matlab
r = run_sessions(true);          % One diagnostic plot per session
disp([r.link.mse; r.link.meanBer])
disp(r.capture.offsetSamples)
test_sessions()
test_extensions()               % Requires the neighboring ESPRIT and MIMO folders
~~~

Set the first argument to `false` for a headless run. The driver seeds and restores the random stream. Each session can also run independently.

| Session | MATLAB entry point | What to check |
| --- | --- | --- |
| 1 · Symbol space | [session1_symbols](session1_symbols.m) | Compare the supported QAM constellations on the same symbol SNR axis. |
| 2 · Pulse shaping | [session2_pulses](session2_pulses.m) | Compare the RC and RRC pulses, then inspect the residual intersymbol interference. |
| 3 · Waveform | [session3_waveform](session3_waveform.m) | Locate the first decision in the full matched-filter output. |
| 4 · Channel | [session4_fading](session4_fading.m) | Compare Rayleigh and Rician envelopes at equal average power. |
| 5 · Equalization | [session5_equalization](session5_equalization.m) | Recover a complex gain from the pilot sequence and measure the payload BER. |
| 6 · SDR capture | [session6_synchronization](session6_synchronization.m) | Find a complete frame in a longer recording and decode it. |

## 1. From bits to constellation points

The [mapper](+radio/mapping_QAM.m) assigns a block of $b=\log_2 M$ bits to a symbol $a\in\mathcal A$ in a Gray-labelled constellation of size $M$. For equiprobable words the mean symbol energy is

$$
E_s=\frac{1}{M}\sum_{a\in\mathcal A}|a|^2.
$$

In complex Gaussian noise with $\gamma_s=E_s/N_0$, the observation and nearest-neighbour decision are

$$
y=a+\sqrt{E_s/\gamma_s}\,w,\quad w\sim\mathcal{CN}(0,1),\qquad
\widehat a=\arg\min_{c\in\mathcal A}|y-c|^2.
$$

The [slicer](+radio/symbol_estimation_QAM.m) makes this decision. The [demapper](+radio/demapping_QAM.m) converts the chosen point back to its bit label.

## 2–3. What determines the sampling instant?

Let $T$ be the symbol period, $L$ the samples per symbol and $F_s=L/T$. A raised-cosine pulse with roll-off $\alpha$ has the shape below, where $\operatorname{sinc}(x)=\sin(\pi x)/(\pi x)$.

$$
p_{\rm RC}(t)=\operatorname{sinc}(t/T)
\frac{\cos(\pi\alpha t/T)}{1-(2\alpha t/T)^2}.
$$

The [filter designer](+radio/raised_cosine.m) evaluates the removable singularities analytically. Splitting the raised-cosine spectrum between the two ends gives a root-raised-cosine (RRC) transmit pulse $g$ of unit energy and the matched filter $g^*[-n]$. The [transmitter](+radio/convolution_TX.m) inserts $L-1$ zeros between symbols and retains both pulse tails.

$$
x[n]=\sum_k a_k\,g[n-kL],\qquad r[n]=h\,x[n]+w[n].
$$

For a pulse of $M_g$ samples, the two filters introduce $M_g-1$ samples of total delay. With zero-based indices, the [receiver](+radio/convolution_RX.m) evaluates

$$
z_k=(r*g_{\rm MF})[M_g-1+kL]
=\sum_{m=0}^{M_g-1}r[kL+m]\,g^*[m].
$$

For a pulse spanning $S$ symbol intervals, the sampled filter length is $M_g=SL+1$. The first full-convolution decision is at MATLAB index $M_g$. Valid convolution already removes the delay. Cropping again would discard payload symbols.

## 4–5. Fading, pilots and one-tap equalization

[Session 4](+radio/generate_channel.m) draws a scalar coefficient per frame. With linear Rician factor $K$, line-of-sight phase $\phi$ and $v\sim\mathcal{CN}(0,1)$,

$$
h=\sqrt{\frac{K}{K+1}}e^{j\phi}+\frac{v}{\sqrt{K+1}},
\qquad \mathbb E|h|^2=1.
$$

Setting $K=0$ gives Rayleigh fading. The [noise reference](+radio/awgn.m) uses transmitted sample power, including the filter tails. A deep fade therefore reduces the received SNR.

The first $P$ symbols are known. The original estimator averages pilot ratios. Least squares (LS) weights the ratios by pilot energy. They agree for equal-magnitude pilots. In a nonconstant-envelope constellation, a lower-energy pilot amplifies noise more strongly when we divide by it.

$$
\widehat h_{\rm ratio}=\frac1P\sum_{k=1}^P\frac{z_k}{p_k},
\qquad
\widehat h_{\rm LS}=\frac{\sum_k p_k^* z_k}{\sum_k |p_k|^2}.
$$

For each payload symbol, [decode](+radio/decode.m) slices $z_k/\widehat h$ and counts errors only on data bits. Compare the channel estimation error and the payload BER under the same channel and noise draws.

## 6. Synchronize an IQ recording

The SDR exercise uses a full known transmit frame as a timing reference. The [correlator](+radio/syncfun.m) checks only lags where the entire reference fits. A partial repeat at the end cannot win the search.

$$
\widehat d=\underset{0\le d\le N_r-N_x}{\arg\max}
\left|\sum_{n=0}^{N_x-1}r[n+d]x^*[n]\right|.
$$

At sampling frequency $F_s$, the estimated offset in seconds is $\widehat d/F_s$. To use a recording, keep its exact transmit reference and bit labels in `p` and pass the complex samples as `iq`.

~~~matlab
decoded = session6_synchronization(iq,p);
disp([decoded.offsetSamples decoded.ber])
~~~

The lab assumes shared timing and frequency references. This offline receiver does not correct carrier-frequency drift or fractional timing. A deployed receiver would normally synchronize to a known preamble.

### Optional B210 lab configuration

[configure_b210.m](configure_b210.m) adapts the lab’s transmitter and receiver setup. It takes the device role, serial number, carrier frequency, gain and saved frame as arguments. The receiver requests two frame lengths to accommodate an unknown offset. [decode_capture.m](decode_capture.m) skips interrupted buffers and reports both estimators’ mean BER. Both helpers require MATLAB, the USRP support package, external clock and PPS references. They are separate from the offline tests. No hardware run is claimed.

## Where the chain goes next

- [Angle of arrival with ESPRIT](../esprit/) sends independent waveforms to a uniform linear array. The matched-filter outputs become the snapshots used to estimate directions.
- [MIMO Wireless Communications Processing](../mimo-link/) adds a second transmitter, matrix pilots and a choice between diversity and spatial multiplexing.

The projects keep local copies of the waveform functions so each runs on its own. [The integration check](test_extensions.m) compares transmitted samples across all three implementations and recovers the noiseless arrival angles.

The first five sessions adapt the Sorbonne Live Scripts to plain MATLAB. Session 6 adapts the B210 synchronization and capture exercise for offline use. The hardware configuration is optional. The plots and error counts come from simulation.

[Engineering projects](../) · [Portfolio](../../) · [TikZ source](../../assets/illustrations/drawings/chain.tex)
