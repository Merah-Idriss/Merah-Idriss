![Idriss Merah • Sustainable 6G networks • PHY–MAC modeling, MU-MIMO and RAN design](assets/profile.png)

[**Research CV**](CV.md) &nbsp; · &nbsp; [LinkedIn](https://www.linkedin.com/in/idriss-merah-138284202/) &nbsp; · &nbsp; [ORCID](https://orcid.org/0009-0009-4468-1497) &nbsp; · &nbsp; [Conference talks](research/) &nbsp; · &nbsp; [Run the code](engineering/)

I’m **Idriss Merah**, a PhD candidate at **Orange Innovation** and **L2S, CentraleSupélec, Université Paris-Saclay**. I study how many radio sites and antennas a network needs to give people reliable service as traffic changes.

A question I keep coming back to is what happens to a download when the nearest base station disappears. The next site takes over the file. It may now stay busy longer, creating interference for users in another cell. I build MATLAB models that follow that chain from the radio link to the time it takes to finish a transfer.

## Research

<table>
<tr>
<td width="50%" valign="top">
<a href="research/ran-pruning/"><img src="assets/ran.png" alt="The two marked users switch to neighbouring cells after the middle site closes"></a>
<br><br>
<strong>Which sites can we decommission?</strong>
<br><sub>IEEE ICC 2026 &nbsp;·&nbsp; Glasgow</sub>
<p>Compare permanent site removal with sleep mode. Follow the same traffic through both decisions and check coverage, cell-edge throughput and energy use.</p>
<a href="research/ran-pruning/"><strong>Simulator</strong></a> · <a href="research/ran-pruning/theory/radio-network-design.pdf">Book chapter</a> · <a href="research/ran-pruning/docs/ICC-2026-presentation.pdf">Slides</a>
</td>
<td width="50%" valign="top">
<a href="research/mu-mimo/"><img src="assets/queues.svg" alt="Two of three active transfers share a radio block"></a>
<br><br>
<strong>Which users should share a beamforming array?</strong>
<br><sub>IEEE GLOBECOM 2026 &nbsp;·&nbsp; Macao</sub>
<p>Change the MU-MIMO grouping threshold. Trace its effect on spatial interference, the number of transfers in progress and the power drawn by the array.</p>
<a href="research/mu-mimo/"><strong>MATLAB model</strong></a> · <a href="research/mu-mimo/src/queue/">Queue solver</a> · <a href="research/mu-mimo/docs/GLOBECOM-2026.pdf">Slides</a>
</td>
</tr>
</table>

**[Split to Assist](research/split-to-assist/)** · If two transmission points share a file, completion depends on the slower part. This [small example](research/split-to-assist/split_demo.m) explores how to choose the split. The associated paper is under review.

[Publications and conference presentations](research/) · [Document library](documents/)

## Engineering

[![MIMO wireless communications, from pulse-shaped samples to the receiver](engineering/mimo-link/figures/cover.png)](engineering/mimo-link/)

**[MIMO wireless communications](engineering/mimo-link/)** · Two antennas can send a space–time coded symbol pair or carry independent streams. I compare Alamouti coding, ZF and MMSE at equal payload rates, with the same pilots, pulse shaping and channel estimation. [Receiver model](engineering/mimo-link/docs/MODEL.md) · [BER curves](engineering/mimo-link/figures/ber_comparison.png)

| Project | Question behind the code |
| --- | --- |
| [5G channel mobility](engineering/spatial-consistency/) | How do delays, arrival angles and Doppler evolve together as a terminal moves? |
| [Frequency-diverse direction finding](engineering/metasurface/) | Can one aperture distinguish multiple sources using their frequency signatures? |
| [Rician K-factor estimation](engineering/rician-estimation/) | How much does estimating diffuse power bias the result in a reverberation chamber? |
| [Digital predistortion](engineering/predistortion/) | What does a low magnitude error conceal about phase distortion at the amplifier output? |
| [Wire antennas](engineering/dipole/) | How does current vary along a centre-fed dipole? |
| [Blind speech separation](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2) | How can adaptive whitening help separate concurrent speakers on a microphone array? |

## Teaching & educational writing

At **CentraleSupélec**, I give lectures and lead tutorials and practical labs in *Digital Communications* and *From Information Theory to IoT Networks*. Topics range from QAM and OFDM receivers to LoRa link budgets and ALOHA access.

[Digital communications tutorials](teaching/digital-communications/) · [LoRa workbook](teaching/lora/) · [La corde vibrante, my physics book](teaching/physics/)

## Reproducibility and scope

Eight [portable examples](engineering/) use synthetic inputs. Run **check_portfolio** from the repository root to exercise them without opening figures. [Validation notes](checks/) cover the test environments and the separate MATLAB research drivers. Conference materials retain their original attribution.

[Education and experience](CV.md) &nbsp; · &nbsp; [Publications and presentations](research/) &nbsp; · &nbsp; [ESP32 robot](remote%20controlled%20robot%20using%20ESP32%20and%20Dabble)
