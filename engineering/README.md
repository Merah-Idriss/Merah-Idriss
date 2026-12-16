# Engineering projects

[Portfolio](../) · [Presentations and posters](../documents/#engineering-projects) · [Research internships](../internships/) · [Validation](../checks/)

The first three studies share one wireless link. Start with a single stream, use the same waveform to estimate angles at a sensor array, then send multiple streams through a matrix channel. The other three studies examine amplifier distortion, antenna current and fading statistics.

<table>
<tr>
<td width="37%" valign="middle"><a href="wireless-chain/"><img width="100%" src="../assets/illustrations/rendered/chain-card.png" alt="A 16-QAM constellation becomes a train of shaped pulses and discrete receiver samples."></a></td>
<td width="63%" valign="middle">
<sub>Digital communications · Six MATLAB sessions</sub><br>
<a href="wireless-chain/"><strong>End-to-End Wireless Communication Chain</strong></a>
<p>How do we recover bits from noisy samples? Follow QAM mapping, pulse shaping, sampling, fading, synchronization and equalization.</p>
<a href="wireless-chain/run_sessions.m">Code</a>&nbsp;· <a href="wireless-chain/docs/wireless-chain-slides.pdf">Slides</a>&nbsp;· <a href="wireless-chain/docs/wireless-chain-poster.pdf">Poster</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="esprit/"><img width="100%" src="../assets/illustrations/rendered/esprit-card.png" alt="Three plane waves arrive at ten sensors grouped into two shifted subarrays."></a></td>
<td width="63%" valign="middle">
<sub>Array signal processing · Sorbonne Université</sub><br>
<a href="esprit/"><strong>Angle of Arrival Estimation Using ESPRIT</strong></a>
<p>Three transmitters use the wireless chain. Two overlapping subarrays recover their arrival angles from the phase shift between sensors.</p>
<a href="esprit/Generation.m">Code</a>&nbsp;· <a href="esprit/docs/esprit-presentation.pdf">Slides</a>&nbsp;· <a href="esprit/docs/esprit-poster.pdf">Poster</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="mimo-link/"><img width="100%" src="../assets/illustrations/rendered/mimo-card.png" alt="Four complex channel coefficients connect two transmit antennas to two receive antennas."></a></td>
<td width="63%" valign="middle">
<sub>Multi-antenna receivers · Sorbonne Université</sub><br>
<a href="mimo-link/"><strong>MIMO Wireless Communications Processing</strong></a>
<p>With four payload bits per slot, when should two antennas send independent streams? Compare Alamouti coding with ZF and MMSE spatial multiplexing.</p>
<a href="mimo-link/main.m">Code</a>&nbsp;· <a href="mimo-link/docs/mimo-link-slides.pdf">Slides</a>&nbsp;· <a href="mimo-link/docs/mimo-link-poster.pdf">Poster</a>&nbsp;· <a href="mimo-link/docs/mimo-report.pdf">Report</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="predistortion/"><img width="100%" src="../assets/illustrations/rendered/dpd-card.png" alt="A learned inverse drives the amplifier and receives feedback from its output."></a></td>
<td width="63%" valign="middle">
<sub>RF signal processing · Sorbonne Université</sub><br>
<a href="predistortion/"><strong>Digital Predistortion by Indirect Learning</strong></a>
<p>Fit a memory polynomial to a power amplifier and compare complex output distortion with feedback magnitude error.</p>
<a href="predistortion/run_dpd.m">Code</a>&nbsp;· <a href="predistortion/docs/DPD-presentation.pdf">Slides</a>&nbsp;· <a href="predistortion/docs/predistortion-poster.pdf">Poster</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="dipole/"><img width="100%" src="../assets/illustrations/rendered/dipole-card.png" alt="Current magnitude along a centre-fed dipole with zero current at both tips."></a></td>
<td width="63%" valign="middle">
<sub>Antennas and propagation · Sorbonne Université</sub><br>
<a href="dipole/"><strong>Thin-Wire Antennas and the Method of Moments</strong></a>
<p>How does the feed excite current along a dipole? Integrate the wire kernel, solve the impedance system and check the current at both ends.</p>
<a href="dipole/wire_current.m">Code</a>&nbsp;· <a href="dipole/docs/method-of-moments-presentation.pdf">Slides</a>&nbsp;· <a href="dipole/docs/dipole-poster.pdf">Poster</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="rician-estimation/"><img width="100%" src="../assets/illustrations/rendered/rician-card.png" alt="A coherent phasor and a scattered field add to form the received complex signal."></a></td>
<td width="63%" valign="middle">
<sub>Electromagnetic compatibility · Sorbonne Université</sub><br>
<a href="rician-estimation/"><strong>Rician K-Factor Estimation</strong></a>
<p>Estimate coherent and diffuse power in a reverberation chamber. See how finite samples bias the ratio and how frequency averaging changes its spread.</p>
<a href="rician-estimation/run_rician.m">Code</a>&nbsp;· <a href="rician-estimation/docs/rician-k-factor-presentation.pdf">Slides</a>&nbsp;· <a href="rician-estimation/docs/rician-estimation-poster.pdf">Poster</a>
</td>
</tr>
</table>

## One signal model, three receivers

With one transmitted stream and one receiver, the matched-filter output is $z_k=h a_k+w_k$. The wireless chain estimates $h$ from pilots and inverts it. ESPRIT observes a matrix $X=A(\theta)S+N$ and fits the directions in $A$. The MIMO receiver has a different goal. It estimates $H$ and recovers the transmitted vector from

$$
\mathbf y_k=H\mathbf x_k+\mathbf n_k.
$$

That distinction explains why the three projects can share the same pulse and sampling functions while answering different questions.

## Run the examples

From the repository root, `check_portfolio` runs ten portable checks with figures disabled. To inspect one example, open its project folder in MATLAB or GNU Octave and run the command below.

| Project | Entry point | Output |
| --- | --- | --- |
| [Wireless chain](wireless-chain/) | `run_sessions(true)` | Six diagnostics, from symbol errors to synchronization |
| [ESPRIT](esprit/) | `Generation` | Angle RMSE and joint success probability |
| [MIMO processing](mimo-link/) | `main` | Transmit waveforms, constellations and BER |
| [Predistortion](predistortion/) | `run_dpd('script',true)` | PA spectrum and postinverse error |
| [Dipole](dipole/) | `wire_current()` | Current distribution |
| [Rician channel](rician-estimation/) | `run_rician(true)` | Estimator bias and frequency averaging |

[Compare waveform samples across all three receivers](wireless-chain/test_extensions.m) · [Rebuild the TikZ illustrations](../assets/illustrations/)

## Additional builds and research examples

- [ESP32 mobile robot](esp32/) uses three modes for remote control, ultrasonic ranging and line following.
- [Channel mobility](spatial-consistency/) follows the direct and reflected paths in the [5G internship](../internships/spatial-consistency/).
- [Synthetic direction finding](metasurface/) illustrates the estimator used in the [Institut Langevin internship](../internships/langevin/).
- [RAN pruning](../research/ran-pruning/) and [MU-MIMO scheduling](../research/mu-mimo/) complete the portable test set.

The slides for ESPRIT, predistortion, antennas and Rician estimation are the original presentations. The wireless chain and MIMO walkthroughs and all six engineering posters document the public implementations.
