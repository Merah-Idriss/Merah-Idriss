# Teaching & educational writing

At **CentraleSupélec**, I give lectures and lead tutorials and practical labs in *Digital Communications* and *From Information Theory to IoT Networks*. Topics range from QAM and OFDM receivers to LoRa link budgets and ALOHA access.

<table>
<tr>
<td width="37%" valign="middle"><a href="digital-communications/"><img width="100%" src="../assets/illustrations/rendered/digital-card.png" alt="Four QPSK symbol clusters and the sampling instant in a raised-cosine eye diagram."></a></td>
<td width="63%" valign="middle">
<sub>Tutorials and MATLAB lab</sub><br>
<a href="digital-communications/"><strong>Digital Communications</strong></a>
<p>When should a receiver sample a waveform? Follow the signal from the matched filter to QAM decisions, channel equalisation and OFDM reception.</p>
TD1 · Transmission &nbsp;<a href="digital-communications/td1-transmission-en.pdf">EN</a> &nbsp;<a href="digital-communications/td1-transmission-fr.pdf">FR</a><br>
<a href="digital-communications/td2-equalization-fr.pdf">TD2 · Equalisation (FR)</a> &nbsp;·&nbsp; <a href="digital-communications/td3-ofdm-fr.pdf">TD3 · OFDM (FR)</a><br>
<a href="digital-communications/matched_filter_lab.m">Matched-filter lab</a> &nbsp;·&nbsp; <a href="digital-communications/">Notes and instructor guide</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="lora/"><img width="100%" src="../assets/illustrations/rendered/iot-card.png" alt="A gateway collects readings from industrial sensors at different distances."></a></td>
<td width="63%" valign="middle">
<sub>Two tutorials and a practical lab</sub><br>
<a href="lora/"><strong>From Information Theory to IoT Networks</strong></a>
<p>A sensor can be in range and still lose a packet. Use link budgets and ALOHA to find out how many sensors a gateway can serve.</p>
TD1 · LoRa &nbsp;<a href="lora/td1-lora-en.pdf">EN</a> &nbsp;<a href="lora/td1-lora-fr.pdf">FR</a><br>
TD2 · NB-IoT &nbsp;<a href="lora/td2-nbiot-en.pdf">EN</a> &nbsp;<a href="lora/td2-nbiot-fr.pdf">FR</a><br>
Lab · Industrial LoRa &nbsp;<a href="lora/tp-lora-en.pdf">EN</a> &nbsp;<a href="lora/tp-lora-fr.pdf">FR</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="physics/"><img width="100%" src="../assets/illustrations/rendered/waves-card.png" alt="An open book beneath the third standing mode of a string with four fixed nodes."></a></td>
<td width="63%" valign="middle">
<sub>Physics textbook · CP-ST · 39 pages</sub><br>
<a href="physics/"><strong>Waves on a String · <em>La corde vibrante</em></strong></a>
<p>Why does shortening a string raise its pitch? In this French textbook, I derive the wave equation and use it to explain standing waves, reflections and energy transfer.</p>
<a href="physics/la-corde-vibrante.pdf">Read the book in French (PDF)</a> &nbsp;·&nbsp; <a href="physics/">Standing waves</a>
</td>
</tr>
</table>

## Three time scales

The [sampling lab](digital-communications/) measures an offset as a fraction of a symbol, $\Delta t/T$. The [LoRa exercise](lora/) compares the packet airtime with the interval between transmissions. The [string chapter](physics/) derives the round-trip travel time $2L/c$ that sets the fundamental period. Each page links the physical quantity to an equation and an illustration.

The course materials retain their original attribution. No blanket open-source or redistribution licence applies.
