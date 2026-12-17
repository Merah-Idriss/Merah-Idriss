# Wireless communications in TikZ

[Portfolio](../../) · [Source drawings](drawings/) · [PNG exports](rendered/)

Each profile illustration has a compact composition for the project index. The larger figures in the project READMEs show the signal paths, estimators and calculations. The source of each image is the file with the same base name in [drawings](drawings/). The [atlas](atlas.tex) defines the common palette, antennas, sensors and diagram styles.

## Internship supervision

[**Diversity-Driven RAN Pruning**](../../supervision/diversity-driven-ran-pruning/) · [Cell-edge drawing](drawings/supervision-card.tex) · [Radio techniques](drawings/supervision.tex)

![Multiband operation, steering, MU-MIMO scheduling and transmission point cooperation.](rendered/supervision.png)

## Teaching illustrations

| Subject | TikZ source | What the drawing shows |
| --- | --- | --- |
| [Digital Communications](../../teaching/digital-communications/) | [Constellation and eye diagram](drawings/digital-card.tex) | Constellation clusters and in-phase eye traces after raised-cosine pulse shaping. |
| [IoT networks](../../teaching/lora/) | [Industrial LoRa](drawings/iot-card.tex) | Industrial sensors and a gateway with coverage rings. |
| [Waves on a String](../../teaching/physics/) | [Third harmonic](drawings/waves-card.tex) | The four nodes of $\sin(3\pi x/L)$ at successive phases above the open book. |

## Rebuild

Install Python 3, a LaTeX distribution with pdfLaTeX, standalone, Latin Modern and TikZ, and Poppler with pdfinfo and pdftoppm. From this folder, run

~~~sh
python3 build.py
~~~

The script compiles [the page list](pages.tex) into a temporary vector PDF and exports each page at 310 dpi. Set `ATLAS_PDF` to a file path to keep the PDF. The light page background keeps fine lines visible in both GitHub themes.

## Reading the diagrams

The diagrams use the variables defined in the project notes. A drawing shows a representative arrangement of sensors, paths or transmitters. Counts, angle grids and sweep parameters belong to the experiment configuration.

| Drawing | How to interpret it |
| --- | --- |
| [File splitting](drawings/split-card.tex) | Share $\beta$ at the serving site and complementary share $1-\beta$ at the assisting point |
| [MU-MIMO](drawings/mu-card.tex) | $i$ scheduled streams from $n$ active transfers and $M$ antennas |
| [Speech separation](drawings/bss.tex) | $M$ microphone channels mapped to $K$ estimated sources |
| [ESPRIT](drawings/esprit.tex) | $M$ sensors and a $K$-dimensional signal subspace from $N$ snapshots |
| [Langevin](drawings/langevin.tex) | The best match over a field dictionary indexed by frequency and direction |
| [Timing](drawings/timing.tex) | Desired sample and intersymbol interference at offset $d$ |
| [ALOHA](drawings/aloha.tex) | Success probability for a given group load $G_s$ |

The current, angular response and Doppler curves use coordinates from [wire_current](../../engineering/dipole/wire_current.m), [the field calculation](../../internships/langevin/python/poster_results.py), [run_directions](../../engineering/metasurface/run_directions.m) and [run_mobility](../../engineering/spatial-consistency/run_mobility.m). Their axes emphasize the physical variables. The [engineering print materials](../print/) reuse these vector drawings.
