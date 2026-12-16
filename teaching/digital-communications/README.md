# Digital communications

Teaching at CentraleSupélec: modulation, link dimensioning and waveform-level simulation.

| Material | Language |
|---|---|
| [TD1 — transmission tutorial](td1-transmission-fr.pdf) | French |
| [TD1 — transmission tutorial](td1-transmission-en.pdf) | English |
| [TD1 — illustrated notes](td1-notes-fr.pdf) | French |
| [TD2 — detailed correction](td2-equalization-fr.pdf) | French |
| [TD3 — detailed correction](td3-ofdm-fr.pdf) | French |
| [OFDM — instructor guide](ofdm-instructor-fr.pdf) | French |

![Half-symbol timing offset and RMS error across the eight possible sampling instants.](../../assets/illustrations/rendered/timing.png)

A separate runnable matched-filter example demonstrates how the sampling instant influences error-vector magnitude, even without additive noise. From MATLAB:

```matlab
cd teaching/digital-communications
out = matched_filter_lab(true);
```

The example reuses the portfolio's reconstructed MIMO-link helper functions. It is not the original classroom lab archive.

## When should the receiver sample?

After matched filtering, let $q=g*g_{\rm MF}$ be the combined impulse response centered at its peak. With $L=8$ samples per symbol and timing offset $d$ samples, the decision variable contains contributions from the neighboring symbols.

$$
z_k(d)=a_k q[d]+\sum_{\ell\ne k}a_\ell q[(k-\ell)L+d].
$$

The [experiment](matched_filter_lab.m) holds the bits and filters fixed while advancing the sampling index through one symbol. Its root mean square error-vector magnitude is

$$
\operatorname{EVM}(d)=\sqrt{\frac{\sum_k|z_k(d)-a_k|^2}{\sum_k|a_k|^2}}.
$$

The finite RRC pair gives about 0.002 EVM at the nominal instant and 0.761 at half a symbol. No noise is needed for this degradation. [The six-session chain](../../engineering/wireless-chain/) adds channel estimation and frame synchronization.

[TikZ source](../../assets/illustrations/drawings/timing.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
