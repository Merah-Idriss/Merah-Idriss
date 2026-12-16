# Research internships

[Portfolio](../) · [PhD thesis research](../research/) · [Document library](../documents/#research-internships)

Both projects ask how much information an array can recover when signals share the same space. At Orange, I studied how nearby users share propagation paths. At École Nationale Polytechnique, Ahmed-Zakaria Ghecham and I used the differences between microphone recordings to separate voices.

<table>
<tr>
<td width="37%" valign="middle"><a href="spatial-consistency/"><img width="100%" src="../assets/channel-mobility.svg" alt="The direct path and a reflection change as the receiver moves past a base station."></a></td>
<td width="63%" valign="middle">
<sub>Orange Innovation · Sorbonne Université &nbsp;·&nbsp; 2024</sub><br>
<a href="spatial-consistency/"><strong>5G Channels, Spatial Consistency and Mobility</strong></a>
<p>How do shared reflections affect the throughput of nearby users as they move?</p>
<a href="spatial-consistency/matlab/">Code</a>&nbsp;· <a href="../engineering/spatial-consistency/">Channel mobility</a>&nbsp;· <a href="spatial-consistency/docs/defense-slides.pdf">Slides</a>&nbsp;· <a href="spatial-consistency/docs/spatial-consistency-poster.pdf">Poster</a>&nbsp;· <a href="spatial-consistency/docs/internship-report.pdf">Manuscript</a>
</td>
</tr>
<tr>
<td width="37%" valign="middle"><a href="blind-speech-separation/"><img width="100%" src="../assets/speech-separation.svg" alt="Seven microphones feed an adaptive whitening filter and online IVA to estimate three voices."></a></td>
<td width="63%" valign="middle">
<sub>École Nationale Polytechnique · Algiers &nbsp;·&nbsp; 2023</sub><br>
<a href="blind-speech-separation/"><strong>Blind Speech Separation (BSS)</strong></a>
<p>Can seven microphones help separate three voices in a reverberant room? Joint work with Ahmed-Zakaria Ghecham.</p>
<a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab">Code</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-degree-defense.pdf">Slides</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-poster.pdf">Poster</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/engineering-dissertation.pdf">Manuscript</a>&nbsp;· <a href="https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/blob/main/docs/adaptive-whitening-preprint.pdf">Preprint</a>
</td>
</tr>
</table>

## Run an experiment

| From this directory | MATLAB or GNU Octave | What to look for |
| --- | --- | --- |
| [5G channels](spatial-consistency/matlab/) | `r = run_spatial_consistency();` | Compare the delays and Doppler shifts of 241 paths along a moving receiver’s route. |
| [Blind speech separation](https://github.com/Merah-Idriss/Blind-Speech-Separation-algorithmes-using-UMA-16-V2/tree/main/matlab) | `r = run_bss('ngiva', false);` | Compare the synthetic sources with the estimated waveforms after matching their order. |

Each implementation includes a deterministic numerical test. See the [validation notes](../checks/#research-internships) for the scope of the checks.
