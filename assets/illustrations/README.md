# Wireless communications in TikZ

[Portfolio](../../) · [Source drawings](drawings/) · [PNG exports](rendered/)

Each profile illustration has a compact composition for the project index. The larger figures in the project READMEs show the signal paths, estimators and calculations. The source of each image is the file with the same base name in [drawings](drawings/). The [atlas](atlas.tex) defines the common palette, antennas, sensors and diagram styles.

## Teaching illustrations

| Subject | TikZ source | What the drawing shows |
| --- | --- | --- |
| [Digital Communications](../../teaching/digital-communications/) | [Constellation and eye diagram](drawings/digital-card.tex) | QPSK clusters and the in-phase traces of all 32 five-symbol sequences with a raised-cosine pulse of roll-off 0.5. |
| [IoT networks](../../teaching/lora/) | [Industrial LoRa](drawings/iot-card.tex) | A schematic factory, five sensors and a gateway with coverage rings. |
| [Waves on a String](../../teaching/physics/) | [Third harmonic](drawings/waves-card.tex) | The four nodes of $\sin(3\pi x/L)$ at successive phases above the open book. |

## Rebuild

Install Python 3, a LaTeX distribution with pdfLaTeX, standalone, Latin Modern and TikZ, and Poppler with pdfinfo and pdftoppm. From this folder, run

~~~sh
python3 build.py
~~~

The script compiles [the page list](pages.tex) into a temporary vector PDF and exports each page at 310 dpi. Set `ATLAS_PDF` to a file path to keep the PDF. The light page background keeps fine lines visible in both GitHub themes.

## Numerical figures

The coordinate lists in the TikZ source keep the figures reproducible without a MATLAB installation. They use the following examples.

| Drawing | Input |
| --- | --- |
| Dipole | [wire_current(25,100)](../../engineering/dipole/wire_current.m), normalized current magnitude |
| Langevin | [Poster calculation](../../internships/langevin/python/poster_results.py), 5 dB angle score. The dictionary heat map is schematic. |
| Doppler | [run_mobility](../../engineering/spatial-consistency/run_mobility.m), every 80th interval |
| Three directions | [run_directions](../../engineering/metasurface/run_directions.m), 20 dB |
| Timing | [matched_filter_lab](../../teaching/digital-communications/matched_filter_lab.m), eight sampling phases |
| ALOHA | [aloha_lab](../../teaching/lora/aloha_lab.m), unconditional delivery probability |

The remaining drawings illustrate geometry or signal flow. The [engineering print materials](../print/) reuse these figures as vector artwork.
