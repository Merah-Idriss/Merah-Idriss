# Towards Network Design-to-Impact: RAN Pruning for Sustainability

**IEEE ICC 2026 · Glasgow** · Published

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

[Author manuscript](docs/ICC-2026-paper.pdf) · [Code](run_icc2026.m) · [Slides](docs/ICC-2026-presentation.pdf) · [Poster](docs/ICC-2026-poster.pdf) · [All PhD research](../)

![After reassignment, signal power, interference and demand determine the new load equilibrium.](../../assets/illustrations/rendered/ran.png)

A lightly loaded site can still be important to users near a cell boundary. When it closes, they move to neighbouring sites. The extra traffic and longer links change interference across the network. Every proposed removal therefore requires a new load equilibrium.

[Publisher DOI](https://doi.org/10.1109/ICC59461.2026.11587681) · [BibTeX](../publications.bib) · [Journal extension](journal/)

## Why a site closure changes every rate

For a retained set $\mathcal A$, assign each demand point $u$ to the nearest retained site $x(u)$. Write $D_u$ for its traffic in bit/s and $G_{yu}$ for the large-scale gain from site $y$. In the single-stream example, $S_u^{(m)}$ is received signal power on draw $m$. Replacing each interfering site's on/off indicator by its mean activity $\rho_y$ gives

$$
\gamma_u^{(m)}(\boldsymbol\rho)=
\frac{S_u^{(m)}}{N+\sum_{y\in\mathcal A\setminus\{x(u)\}}\rho_y P G_{yu}},
\qquad C_u=\frac{B}{M}\sum_{m=1}^M\log_2(1+\gamma_u^{(m)}).
$$

A point with twice the demand or half the rate needs twice as much airtime. The [load calculation](+ndi/offeredLoad.m) sums those fractions over the new service region $V_x$. The [solver](+ndi/solve.m) feeds them back into the interference calculation.

$$
\ell_x=\sum_{u\in V_x}\frac{D_u}{C_u},\qquad
\rho_x=\min(1,\ell_x),\qquad
T_u=C_u\max(0,1-\ell_{x(u)}).
$$

The distinction between $\ell_x$ and $\rho_x$ matters. A saturated transmitter can spend at most all its time transmitting, yet demand can exceed its capacity. The feasibility test therefore checks the **uncapped** load $\ell_x<1$ before comparing coverage and the fifth percentile of $T_u$.

## From 14 sites to 10

Table I in the [paper](docs/ICC-2026-paper.pdf) compares two ways to choose among the smallest feasible deployments. Giving priority to coverage protects more of the area. Giving priority to throughput improves service for the slowest users.

| Deployment in the paper | Sites | Coverage | Fifth-percentile rate |
| --- | ---: | ---: | ---: |
| Original | 14 | 86.2% | 6.90 Mbit/s |
| Bernoulli, throughput priority | 10 | 76.8% | 5.45 Mbit/s |
| Bernoulli, coverage priority | 10 | 79.4% | 5.00 Mbit/s |
| Greedy | 11 | 81.9% | 6.08 Mbit/s |

## Run the conference example

Open **research/ran-pruning** in MATLAB or GNU Octave. The first call checks the retention law and the service constraints. The second prints a comparison. The third returns the selected masks and per-user metrics.

~~~matlab
test_icc2026()
run_icc2026()
r = run_icc2026(4000, 34);
disp(find(~r.edgePriority.active))
~~~

[run_icc2026.m](run_icc2026.m) adapts Algorithm 1 to an independent, generated layout. It calibrates $p_x=\min(1,\xi\rho_x)$ so that the expected retained count equals $\lceil 0.7N\rceil$. Each distinct candidate passes through the [load solver](+ndi/solve.m). A feasible layout must remain stable and retain at least 88% of baseline coverage and 73% of baseline fifth-percentile throughput. Greedy removal re-ranks site loads after every accepted change.

The public example conditions on 14 sites in a 1.6 km square. It uses a fixed spatial grid, single-stream Rayleigh channel norms, independent shadowing and a numerical exterior-interference integral. The paper uses a larger stochastic study with a finite-ray channel. The table above reports the paper’s values. The code produces its own comparison.

## Related models

- [Journal extension and simulator](journal/) adds multi-layer MIMO, a moving demand hotspot, sleep decisions and energy accounting.
- [Illustrated chapter](theory/radio-network-design.pdf) · [LaTeX source](theory/radio-network-design.tex) · [Mathematical guide](theory.md)
- [Single-site removal](ran_demo.m) uses a compact scalar MATLAB model and demand-weighted edge rates. Run `ran_demo(false)` and `test_load()` in MATLAB.
- [Python model](network.py) uses the standard library. Run `python network.py` and `python -m unittest -v test_network.py` in this folder with Python 3.10 or later.

[PhD thesis research](../) · [Profile](../../README.md)

[TikZ source](../../assets/illustrations/drawings/ran.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
