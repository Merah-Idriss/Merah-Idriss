# A Unified PHY–MAC Queuing Theoretical Framework for MU-MIMO Optimization

**IEEE GLOBECOM 2026 · Macao** · Accepted manuscript

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

[Paper](docs/GLOBECOM-2026-paper.pdf) · [Code](run_grouping.m) · [Slides](docs/GLOBECOM-2026.pdf) · [Poster](docs/GLOBECOM-2026-poster.pdf) · [All PhD research](../)

![File arrivals and completions connect the queue states. The rank distribution determines the service rate.](../../assets/illustrations/rendered/mu.png)

A base station with $M$ antennas has $n$ active transfers. The scheduler selects a group of compatible users for the next resource block. A departing transfer changes both the backlog and the channel directions available for grouping.

Which array size and grouping threshold maximize delivered bits per joule? The [accepted manuscript](docs/GLOBECOM-2026-paper.pdf) studies how scheduler decisions affect interference, transfer times and power consumption.

## From a random group size to a busy probability

The array can serve several users while more files wait. For backlog $n>0$, let $p_{i,n}(\varepsilon)$ denote the probability of scheduling $1\le i\le\min(n,M)$ streams at threshold $\varepsilon$ and let $\gamma_{u,i}$ denote a representative stream SINR at location $u$. The [state-rate calculation](src/phy/compute_Cn_matrix_for_cell.m) weights each possible rank by its stream count and averages over channel draws.

$$
C_{u,n}=B\sum_{i=1}^{\min(n,M)} i\,p_{i,n}(\varepsilon)\,\mathbb E[\log_2(1+\gamma_{u,i})],
\qquad
\overline C_n=\left(\frac1{|\mathcal U|}\sum_{u\in\mathcal U}\frac1{C_{u,n}}\right)^{-1}.
$$

The harmonic mean accounts for the time it takes to serve equal amounts of data at different rates. With arrivals at rate $\lambda$ and mean file size $\overline F$, the service rate in state $n$ is $\mu_n=\overline C_n/\overline F$. Local balance gives

$$
a_0=1,\quad a_n=\prod_{k=1}^n\frac{\lambda\overline F}{\overline C_k},
\qquad \pi_n=a_n\pi_0,\quad
\pi_0=\left(\sum_{n\ge0}a_n\right)^{-1}.
$$

The [queue calculation](restored/queue/queue_metrics_from_Cbar.m) holds service constant beyond the final tabulated state $N$. The remaining mass before normalization is $a_N r/(1-r)$ for $r=\lambda\overline F/\overline C_N<1$. A larger tail ratio signals instability. The [fixed point](src/queue/SolveActivityFixedPointPerReal.m) returns $\Theta=1-\pi_0$ to neighboring cells as an interference weight.

The expected number of streams is $\sum_i i\,p_{i,n}(\varepsilon)$. Only file completions decrease $n$. Users that wait for a later resource block remain in the queue.

## Change the grouping threshold

From **research/mu-mimo**, run the following in MATLAB or GNU Octave.

~~~matlab
check_mu_mimo();
r = run_grouping();
disp(r.activity)
disp(size(r.rankPMF))
~~~

Rows of **activity** correspond to base stations. Each column represents a user layout. **rankPMF(i,n,b)** stores the probability of serving $i$ streams when cell $b$ has $n$ transfers. Pass a threshold $\varepsilon\in[0,1]$ to [run_grouping](run_grouping.m) to compare schedules for the same [reference geometry](two_cells.m).

## Follow one transfer

A new candidate $j$ is compatible with a scheduled user $k$ when the normalized channel overlap satisfies

$$
\frac{|\mathbf h_j^H\mathbf h_k|}{\|\mathbf h_j\|_2\,\|\mathbf h_k\|_2}\leq\varepsilon .
$$

- [Grouping](restored/rank/BuildRankPMF.m) estimates the chance of admitting another user after each successful admission. Multiplying these conditional probabilities gives the chance of reaching each group size.
- [PHY](restored/phy/ComputeStateRatesPerReal.m) caches separate channel and group information for each realization. The rate calculation accounts for intra-cell leakage and interference from neighbouring cells.
- [Queues](src/queue/SolveActivityFixedPointPerReal.m) translate state-dependent rates into a stationary empty probability $\pi_0$. The corresponding activity $\Theta=1-\pi_0$ changes the interference seen by the next iteration.
- [Throughput](restored/metrics/PostProcessThroughputPerReal.m) and [power](src/power/ComputePowerConsumptionMRT.m) are evaluated after convergence. A randomly selected active user sees busier queue states more often than an observer sampling nonempty time slots.

The public driver uses a small Monte Carlo budget to keep the feedback loop easy to inspect. Several support routines were reconstructed around the original per-realization solver. The example is independent of the larger conference experiments.

## Checks worth reading

The [integration test](tests/test_unpooled.m) compares a constant-rate queue with its geometric solution, checks scheduling limits, exercises distinct and empty layouts, and tests which cells contribute to each performance metric. A separate [analytic example](tests/test_metrics.m) distinguishes observation at a busy instant from observation by a typical active user.


## Architecture

```mermaid
flowchart TD
    A["User locations and channels"] --> B["Scheduled group sizes"]
    A --> C["Signal and interference powers"]
    B --> D["Service rates by queue state"]
    C --> D
    D --> E["Queue occupancy and cell activity"]
    E --> D
    E --> F["Coverage and throughput"]
    F --> G["Energy efficiency"]
```

## Network experiments in MATLAB

Run the following commands with **research/mu-mimo** as the current folder.

~~~matlab
setup_project
check_project
~~~

The network generator uses `poissrnd` from Statistics and Machine Learning Toolbox and MATLAB’s `polyshape`. Parallel Computing Toolbox is optional. The [experiment scripts](experiments/) vary orthogonality, traffic and array size. They write generated outputs under `results/`.

| Directory | Contents |
| --- | --- |
| [src](src/) | Spatial channels, bounded Voronoi geometry, per-realization link powers, queues and power |
| [restored](restored/) | Reconstructed rank calibration, service rates, metrics and plotting functions |
| [tests](tests/) | Small numerical checks for the solver and reporting functions |
| [figures](figures/) | Network, cell and distribution plots |

The public code includes reconstructed routines. Site placement enforces a minimum spacing, and the rank model uses an approximate admission probability. Some historical plotting scripts apply display scaling. Use the underlying numerical metrics when comparing designs. The small checks validate special cases and the scheduling workflow. They do not establish numerical reproduction of the conference experiments.

[PhD thesis research](../) · [Profile](../../README.md)

[TikZ source](../../assets/illustrations/drawings/mu.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
