# Engineering posters and walkthroughs

[Engineering projects](../../engineering/) · [All PDFs](../../documents/#engineering-projects) · [TikZ drawings](../illustrations/)

The six A2 posters pair each project’s model with numerical results. The wireless chain and MIMO walkthroughs use the same vector diagrams in a 16:9 format. The four original course presentations remain separate in the corresponding project folders.

Run the following command here with Python 3 and pdfLaTeX, including standalone, TikZ, Latin Modern and AMS math.

~~~sh
python3 build.py
~~~

[The build script](build.py) compiles the shared [illustration atlas](../illustrations/atlas.tex) and writes the PDFs to each project’s docs directory. The filenames ending in `-tour.tex` supply the walkthroughs. [print.tex](print.tex) and [walkthrough.tex](walkthrough.tex) set the page layouts.

## Sources of the reported values

| Project | Source |
| --- | --- |
| [Wireless chain](wireless-chain.tex) | [Seeded run of all six sessions](../../engineering/wireless-chain/run_sessions.m) |
| [ESPRIT](esprit.tex) | [1,000 trials at each SNR](../../engineering/esprit/reference/performance.csv) |
| [MIMO](mimo-link.tex) | [15 dB results for receivers carrying four bits per slot](../../engineering/mimo-link/reference/ber.csv) |
| [Predistortion](predistortion.tex) | [Script preset](../../engineering/predistortion/run_dpd.m) |
| [Dipole](dipole.tex) | [25 unknowns and two midpoint orders](../../engineering/dipole/wire_current.m) |
| [Rician estimation](rician-estimation.tex) | [Mean estimates and frequency averages](../../engineering/rician-estimation/run_rician.m) |

The reported values are fixed snapshots of the documented simulations. Rebuilding the PDFs typesets those values without running the experiments.
