# Research internships

[Portfolio](../) · [PhD thesis research](../research/) · [Document library](../documents/#research-internships)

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
<td width="37%" valign="middle"><a href="blind-speech-separation/"><img width="100%" src="../assets/illustrations/rendered/bss-card.png" alt="Seven microphones feed an adaptive whitening filter and online IVA to estimate three voices."></a></td>
<td width="63%" valign="middle">
<sub>École Nationale Polytechnique · Algiers &nbsp;·&nbsp; 2023</sub><br>
<a href="blind-speech-separation/"><strong>Blind Speech Separation (BSS)</strong></a>
<p>Can seven microphones help separate three voices in a reverberant room? Joint work with Ahmed-Zakaria Ghecham.</p>
<a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab">Code</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-degree-defense.pdf">Slides</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-poster.pdf">Poster</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-dissertation.pdf">Manuscript</a>&nbsp;· <a href="../internships/blind-speech-separation/docs/adaptive-whitening-preprint.pdf">Preprint (PDF)</a>&nbsp;· <a href="https://hal.science/hal-05911921v1">HAL</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="langevin/"><img width="100%" src="../assets/illustrations/rendered/langevin-card.png" alt="A single port feeds sixteen resonators. The correlation with the simulated field peaks at 50 degrees."></a></td>
<td width="63%" valign="middle">
<sub>Institut Langevin · Sorbonne Université &nbsp;·&nbsp; 2023–2024</sub><br>
<a href="langevin/"><strong>Angular Localization with a Metamaterial Antenna</strong></a>
<p>How can a single antenna port distinguish three radio sources arriving from different angles?</p>
<a href="langevin/matlab/">MATLAB</a>&nbsp;· <a href="langevin/python/">Python</a>&nbsp;· <a href="langevin/data/">Field data</a>&nbsp;· <a href="langevin/docs/angular-localization-poster.pdf">Poster</a>&nbsp;· <a href="langevin/docs/internship-report.pdf">Manuscript</a>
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

| From this directory | MATLAB or GNU Octave | What to look for |
| --- | --- | --- |
| [5G channels](spatial-consistency/matlab/) | `r = run_spatial_consistency();` | Compare the delays and Doppler shifts of 241 paths along a moving receiver’s route. |
| [Blind speech separation](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab) | `r = run_bss('ngiva', false);` | Compare the synthetic sources with the estimated waveforms after matching their order. |
| [Institut Langevin](langevin/matlab/) | `r = run_localization();` | Compare the peaks for three pilot sequences with the simulated angles of 10°, 20° and 30°. |

For a longer experiment, [follow the 25 m route](spatial-consistency/matlab/#follow-the-25-m-route-from-the-defense) from the 5G defense or [compare the same mixture on two and four microphones](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab#what-does-each-microphone-contribute).

Each implementation includes a deterministic numerical test. See the [validation notes](../checks/#research-internships) for the scope of the checks.
