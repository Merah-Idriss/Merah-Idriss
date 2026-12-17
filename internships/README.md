# Research internships

[Portfolio](../) · [Internship supervision](../supervision/diversity-driven-ran-pruning/) · [PhD thesis research](../research/) · [Document library](../documents/#research-internships)

At Orange, I studied how nearby users share propagation paths. At École Nationale Polytechnique, Ahmed-Zakaria Ghecham and I used differences between microphone recordings to separate voices. At Institut Langevin, I used changes in one antenna’s response across frequency to estimate where radio signals came from.

<table>
<tr>
<td width="37%" valign="middle"><a href="spatial-consistency/"><img width="100%" src="../assets/illustrations/rendered/mobility-card.png" alt="The direct path and a reflection change as the receiver moves past a base station."></a></td>
<td width="63%" valign="middle">
<sub>Orange Innovation · Sorbonne Université &nbsp;·&nbsp; 2024</sub><br>
<a href="spatial-consistency/"><strong>5G Channels, Spatial Consistency and Mobility</strong></a>
<p>How do shared reflections affect the throughput of nearby users as they move?</p>
<a href="spatial-consistency/matlab/">Code</a>&nbsp;· <a href="../engineering/spatial-consistency/">Channel mobility</a>&nbsp;· <a href="spatial-consistency/docs/defense-slides.pdf">Slides</a>&nbsp;· <a href="spatial-consistency/docs/spatial-consistency-poster.pdf">Poster</a>&nbsp;· <a href="spatial-consistency/docs/internship-report.pdf">Manuscript</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="blind-speech-separation/"><img width="100%" src="../assets/illustrations/rendered/bss-card.png" alt="Adaptive whitening and online IVA recover speaker signals from microphone mixtures."></a></td>
<td width="63%" valign="middle">
<sub>École Nationale Polytechnique · Algiers &nbsp;·&nbsp; 2023</sub><br>
<a href="blind-speech-separation/"><strong>Blind Speech Separation (BSS)</strong></a>
<p>How can a microphone array separate overlapping voices in a reverberant room? Joint work with Ahmed-Zakaria Ghecham.</p>
<a href="blind-speech-separation/docs/engineering-degree-defense.pdf">Slides with audio</a>&nbsp;· <a href="https://merah-idriss.github.io/Merah-Idriss/#work-bss"><strong>▶ Listen online</strong></a><br>
<strong>For in-slide audio, open the PDF in Adobe Acrobat Reader and go to page 26.</strong><br>
<a href="blind-speech-separation/docs/adaptive-whitening-preprint.pdf">Preprint (PDF)</a>&nbsp;· <a href="https://hal.science/hal-05911921v1">HAL</a>&nbsp;· <a href="blind-speech-separation/#how-the-separation-works">Method</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="langevin/"><img width="100%" src="../assets/illustrations/rendered/langevin-card.png" alt="The angle estimate maximizes the match between a frequency sweep and the field dictionary."></a></td>
<td width="63%" valign="middle">
<sub>Institut Langevin · Sorbonne Université &nbsp;·&nbsp; 2023–2024</sub><br>
<a href="langevin/"><strong>Angular Localization with a Metamaterial Antenna</strong></a>
<p>How can a single antenna port distinguish sources arriving from different angles?</p>
<a href="langevin/matlab/">MATLAB</a>&nbsp;· <a href="langevin/python/">Python</a>&nbsp;· <a href="langevin/data/">Field data</a>&nbsp;· <a href="langevin/docs/langevin-slides.pdf">Slides</a>&nbsp;· <a href="langevin/docs/angular-localization-poster.pdf">Poster</a>&nbsp;· <a href="langevin/docs/internship-report.pdf">Manuscript</a>
</td>
</tr>
</table>

## Three uses of a channel matrix

A linear observation model helps distinguish the three problems. For a snapshot with signal vector $\mathbf s$ and noise $\mathbf n$,

$$
\mathbf y=H\mathbf s+\mathbf n.
$$

The 5G simulator **generates** $H$ as a receiver moves. Blind speech separation **estimates the sources** from mixed microphone signals. At Institut Langevin, a known pilot sequence helps **estimate a direction** by matching the frequency response to a dictionary.

## Run an experiment

| Project | How to start | What to look for |
| --- | --- | --- |
| [5G channels](spatial-consistency/matlab/) | `r = run_spatial_consistency();` | Compare path delays and Doppler shifts as the receiver moves. |
| [Blind speech separation](blind-speech-separation/) | [Open the audio player](https://merah-idriss.github.io/Merah-Idriss/#work-bss) | Switch between the mixture and each estimated voice at the same instant. |
| [Institut Langevin](langevin/matlab/) | `r = run_localization();` | Match each pilot sequence to an arrival angle and compare with the simulated direction. |

For a longer channel experiment, [follow the route from the defense](spatial-consistency/matlab/#follow-the-route-from-the-defense).

The channel and localization packages include deterministic numerical tests. See the [validation notes](../checks/#research-internships) for the scope of the checks.
