# How traffic changes MU-MIMO scheduling

![Three files in progress and two users sharing one resource block](../../assets/queues.svg)

[IEEE GLOBECOM 2026 slides](docs/GLOBECOM-2026.pdf) · [Model entry point](run_grouping.m) · [Analytical checks](tests/test_metrics.m)

A base station has three transfers in progress. Two users have nearly orthogonal channels and can share a resource block. If one finishes, the next pair might be harder to separate. A model that fixes the number of simultaneous beams misses that change.

## Change the grouping threshold

From **research/mu-mimo**, run the following in MATLAB or GNU Octave.

~~~matlab
check_mu_mimo();
strict = run_grouping(0);
relaxed = run_grouping(.6);
disp([strict.activity relaxed.activity])
disp(relaxed.rankPMF(:,2,1))
~~~

Rows of **activity** correspond to base stations. Each column represents one user layout. **rankPMF(i,n,b)** is the probability of scheduling $i$ streams when cell $b$ has $n$ active transfers. The user positions and array parameters are in [two_cells.m](two_cells.m).

## Follow one transfer

A new candidate $j$ is compatible with a scheduled user $k$ when the normalized channel overlap satisfies

$$
\frac{|\mathbf h_j^H\mathbf h_k|}{\|\mathbf h_j\|_2\,\|\mathbf h_k\|_2}\leq\varepsilon .
$$

- [Grouping](restored/rank/BuildRankPMF.m) estimates the chance of admitting another user after each successful admission. Multiplying these conditional probabilities gives the chance of reaching each group size.
- [PHY](restored/phy/ComputeStateRatesPerReal.m) caches separate channel and group information for each realization. The rate calculation accounts for intra-cell leakage and interference from neighbouring cells.
- [Queues](src/queue/SolveActivityFixedPointPerReal.m) translate state-dependent rates into a stationary empty probability $\pi_0$. The corresponding activity $\Theta=1-\pi_0$ changes the interference seen by the next iteration.
- [Throughput](restored/metrics/PostProcessThroughputPerReal.m) and [power](src/power/ComputePowerConsumptionMRT.m) are evaluated after convergence. A randomly selected active user sees busier queue states more often than an observer sampling nonempty time slots.

The two-cell example uses a small Monte Carlo budget to keep the feedback loop easy to inspect. Several support routines were reconstructed around the original per-realization solver. The example is independent of the larger conference experiments.

## Checks worth reading

The [integration test](tests/test_unpooled.m) compares a constant-rate queue with its geometric solution, checks scheduling limits, exercises distinct and empty layouts, and tests which cells contribute to each performance metric. A separate [analytic example](tests/test_metrics.m) distinguishes observation at a busy instant from observation by a typical active user.


## Architecture

```mermaid
flowchart TD
 A[Spatial network and channel samples] --> B[Rank PMF]
 A --> C[Per-realization cached link powers]
 B --> D[State-dependent service rates]
 C --> D
 D --> E[Queue occupancy and activity]
 E --> D
 E --> F[Throughput and coverage]
 F --> G[Power and energy-efficiency indicators]
```

- `src/`: channel model, bounded Voronoi geometry, per-realization physical layer, queue iteration, power model.
- `restored/`: reconstructed or compatibility functions, including rank calibration, metrics and plotting.
- `experiments/`: orthogonality, traffic and antenna-configuration sweeps.
- `tests/`: small numerical fixtures.
- `figures/`: plotting utilities.

## Full network experiments in MATLAB

Use a recent MATLAB release; the network generation uses Statistics and Machine Learning Toolbox (`poissrnd`) and `polyshape`. Parallel Computing Toolbox is optional for the drivers.

```matlab
cd research/mu-mimo
setup_project
check_project
```

The longer scripts in `experiments/` run research sweeps. They write new locally generated files to `results/`. Begin with small Monte Carlo counts and inspect stability and convergence independently.

## Technical notes

The abstraction conditions scheduled rank on queue occupancy and uses state-dependent aggregate service rates in a birth–death-style approximation. A geometric tail is used past the finite queue-state head. Activity is solved separately per user realization. Coverage and rate summaries are then aggregated rather than pooling all geometries before solving.

**Provenance and limitations:** this is a curated, partly reconstructed MATLAB version, not a certified byte-identical copy of the conference code. The geometry generator samples planar Poisson user counts and then marks each position with a height; its site placement uses a spacing constraint rather than an unrestricted PPP. Compatibility names for alternative rank PMFs can alias the same reconstructed PMF. Some reporting scripts retain historical scaling conventions; these should not be confused with physical throughput or energy-efficiency gains. The interference closure and channel calibration are approximations; the smaller numerical checks do not establish reproduction of the full conference study. No archived simulation results are distributed.


[Back to the profile](../../README.md)
