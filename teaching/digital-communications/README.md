# Digital Communications

<p align="center"><img src="../../assets/illustrations/rendered/digital-card.png" width="520" alt="Four QPSK symbol clusters and the sampling instant in a raised-cosine eye diagram."></p>

A receiver has to decide **when to sample** and **which symbol was sent**. The eye diagram shows the sampling instant. The constellation shows the four possible QPSK decisions. These CentraleSupélec tutorials follow both decisions through a transmission chain.

## Tutorials and solutions

| Session | English | Français |
| --- | --- | --- |
| **TD1** · Digital transmission | [Tutorial](td1-transmission-en.pdf) | [Énoncé](td1-transmission-fr.pdf) · [Notes illustrées](td1-notes-fr.pdf) |
| **TD2** · Channel equalisation | — | [Corrigé détaillé](td2-equalization-fr.pdf) |
| **TD3** · OFDM reception | — | [Corrigé détaillé](td3-ofdm-fr.pdf) · [Guide enseignant](ofdm-instructor-fr.pdf) |

## Matched-filter lab

In [this MATLAB example](matched_filter_lab.m), move the sampling instant without changing the transmitted symbols or adding noise. Run these commands from the repository root.

~~~matlab
cd teaching/digital-communications
out = matched_filter_lab(true);
~~~

This standalone example uses the filter functions from the [MIMO project](../../engineering/mimo-link/). The original classroom exercises are in the PDFs above.

## When should the receiver sample?

![Half-symbol timing offset and RMS error across the eight possible sampling instants.](../../assets/illustrations/rendered/timing.png)

After matched filtering, let $q=g*g_{\rm MF}$ be the combined impulse response centered at its peak. With $L=8$ samples per symbol and timing offset $d$ samples, the decision variable contains contributions from the neighboring symbols.

$$
z_k(d)=a_k q[d]+\sum_{\ell\ne k}a_\ell q[(k-\ell)L+d].
$$

The [experiment](matched_filter_lab.m) holds the bits and filters fixed while advancing the sampling index through one symbol. Its root mean square error-vector magnitude is

$$
\operatorname{EVM}(d)=\sqrt{\frac{\sum_k|z_k(d)-a_k|^2}{\sum_k|a_k|^2}}.
$$

The finite RRC pair gives about 0.002 EVM at the nominal instant and 0.761 at half a symbol. No noise is needed for this degradation. [The six-session chain](../../engineering/wireless-chain/) adds channel estimation and frame synchronization.

[Cover illustration](../../assets/illustrations/drawings/digital-card.tex) · [Diagram source](../../assets/illustrations/drawings/timing.tex) · [All teaching materials](../) · [Portfolio](../../)
