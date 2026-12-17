# Towards Network Design-to-Impact: RAN Pruning for Sustainability

**IEEE ICC 2026 · Glasgow** · Published

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

[Author manuscript](docs/ICC-2026-paper.pdf) · [Code](run_icc2026.m) · [Slides](docs/ICC-2026-presentation.pdf) · [Poster](docs/ICC-2026-poster.pdf) · [All PhD research](../)

![After reassignment, signal power, interference and demand determine the new load equilibrium.](../../assets/illustrations/rendered/ran.png)

A lightly loaded site can still be important to users near a cell boundary. When it closes, they move to neighbouring sites. The extra traffic and longer links change interference across the network. Every proposed removal therefore requires a new load equilibrium.

[Publisher DOI](https://doi.org/10.1109/ICC59461.2026.11587681) · [BibTeX](../publications.bib) · [Journal extension](journal/)

## Why a site closure changes every rate

For a retained set $\mathcal A$, assign each demand point $u$ to the nearest retained site $x(u)$. Write $D_u$ for its traffic in bit/s and $G_{yu}$ for the large-scale gain from site $y$. For single-stream transmission, $S_u^{(m)}$ is received signal power on draw $m$. Replacing each interfering site's on/off indicator by its mean activity $\rho_y$ gives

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

The distinction between $\ell_x$ and $\rho_x$ matters. A saturated transmitter can spend at most all its time transmitting, yet demand can exceed its capacity. The feasibility test therefore checks the **uncapped** load $\ell_x<1$ before comparing coverage and a lower quantile of $T_u$.

## Which layouts meet the service targets?

Let $\mathcal B$ be the original deployment and $Q_\delta$ a lower throughput quantile. The design problem is

$$
\min_{\mathcal A\subseteq\mathcal B}|\mathcal A|
\quad\text{subject to}\quad
\max_{x\in\mathcal A}\ell_x<1,\quad
P_{\rm cov}(\mathcal A)\ge p_{\min},\quad
Q_\delta(T\mid\mathcal A)\ge T_{\min}.
$$

When feasible layouts retain the same number of sites, prioritizing coverage can select a different deployment from prioritizing edge throughput. The [paper](docs/ICC-2026-paper.pdf) compares load-aware Bernoulli thinning and greedy removal under these constraints.

## Run the comparison

Open **research/ran-pruning** in MATLAB or GNU Octave. Inspect the mask to see which sites the throughput-priority design retires.

~~~matlab
test_icc2026()
r = run_icc2026();
disp(find(~r.edgePriority.active))
~~~

The [public driver](run_icc2026.m) compares candidate layouts on a common demand grid with Rayleigh channel norms, independent shadowing and an exterior-interference integral. The paper reports the larger stochastic study with finite-ray channels.

## Related models

- [Internship supervision](../../supervision/diversity-driven-ran-pruning/) explores how radio diversity changes the set of feasible closures.
- [Journal extension and simulator](journal/) adds multi-layer MIMO, a moving demand hotspot, sleep decisions and energy accounting.
- [Illustrated chapter](theory/radio-network-design.pdf) · [LaTeX source](theory/radio-network-design.tex) · [Mathematical guide](theory.md)
- [Single-site removal](ran_demo.m) uses a compact scalar MATLAB model and demand-weighted edge rates. Run `ran_demo(false)` and `test_load()` in MATLAB.
- [Python model](network.py) uses the standard library. Run `python network.py` and `python -m unittest -v test_network.py` in this folder with Python 3.10 or later.

[PhD thesis research](../) · [Profile](../../README.md)

[TikZ source](../../assets/illustrations/drawings/ran.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
