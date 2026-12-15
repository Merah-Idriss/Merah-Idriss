# Network Design to Impact

![The middle cell disappears and its users associate with the remaining sites](../../assets/ran.png)

[Theory chapter](theory/radio-network-design.pdf) · [LaTeX source](theory/radio-network-design.tex) · [IEEE ICC 2026 slides](docs/ICC-2026-presentation.pdf) · [Poster](docs/ICC-2026-poster.pdf)

A lightly used base station can still be important. A user who moves to the next cell may require much more airtime for the same file. That extra activity increases interference elsewhere. This MATLAB simulator follows the effect of a site decision through the whole network.

[Published ICC paper](https://doi.org/10.1109/ICC59461.2026.11587681) · [Short mathematical guide](theory.md)

## Try it

Run from **research/ran-pruning** in MATLAB or GNU Octave. The example creates a grid, nine sites with randomized offsets and a moving traffic hotspot. It has no file inputs.

~~~matlab
test_ndi();
run_ndi();                     % Compare the four policies
c = ndi_config();
c.power = 'waterfill';         % Allocate power across singular modes
r = run_ndi(c);
t = r.search.peakPeriod;
disp([r.baseline.period(t).rho r.pruned.period(t).rho])
~~~

The baseline keeps all sites available. **Sleep** temporarily deactivates some sites. **Pruning** permanently decommissions sites. **Combined** allows the remaining sites to sleep. The output shows installed site count, worst-period coverage, worst-period fifth-percentile throughput and energy across the time horizon.

## How to read the model

1. [Generate the scenario](+ndi/scenario.m). Each grid point keeps its own demand when service boundaries change. The same small-scale fading draws are reused to compare policies. Channel power is normalized in expectation.
2. [Solve the coupled loads](+ndi/solve.m). Each terminal selects its nearest available site. The desired signal uses SVD beamforming. Interference uses an isotropic mean weighted by neighbouring activity.
3. [Search for a deployment](+ndi/plan.m). Score sites by load, local outage, edge-service deficit and isolation. Explore single removals and random masks. Test the peak interval first, then verify every period. Prefer fewer installed sites and use the minimum service margin to break ties.
4. [Operate the deployment](+ndi/operate.m). Try sleeping lightly loaded sites in turn. Recompute the equilibrium before accepting each move. Record wake-up energy only on actual transitions. Check service after the sleep decision.

At point $i$, demand $d_i$ and peak rate $C_i$ are both in bit/s. If $a(i)$ is the serving site, required service time per second and the actual activity fraction are

$$
u_x=\sum_{i:a(i)=x}\frac{d_i}{C_i(\boldsymbol{\rho})},
\qquad \rho_x=\min(1,u_x).
$$

A converged solution can still be overloaded. Inspect **offered** for the uncapped values. The reported coverage averages the event that at least one layer meets the SINR threshold. The throughput distribution uses equal-area samples.

## Scope of the public edition

This compact adaptation of the NDI simulator retains the offered-load, SVD power and nearest-neighbour calculations. The scenario generator, sequential solver and policy loop are written for a reproducible teaching example. It uses flat Rayleigh fading, fixed rank and a finite observation region. The water-filling option considers thermal noise when allocating power. It does not optimize inter-cell interference jointly.

The [chapter](theory/radio-network-design.pdf) develops the model behind the journal work currently under review. Its diagrams are conceptual. The example uses independent illustrative settings and cannot reproduce the operator study. The conference slides and poster cover the earlier ICC paper.

## Other examples

For a compact [Python model](network.py) with a single traffic field, run the following in this folder with Python 3.10 or later.

~~~bash
python network.py
python -m unittest -v test_network.py
~~~

For a single-site-removal comparison in MATLAB, run **ran_demo(false)** and **test_load()**. [solve_load.m](solve_load.m) computes demand-weighted edge rates in that example. The main simulator above uses area weighting.

[Back to the profile](../../README.md)
