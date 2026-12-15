# Unified PHY–MAC modeling for MU-MIMO

![MU-MIMO concept](../../media/mimo.png)

**Related work:** *A Unified PHY–MAC Queuing Theoretical Framework for MU-MIMO Optimization* — IEEE GLOBECOM 2026.

The project studies how the scheduling orthogonality threshold, antenna array and offered traffic interact with flow-level performance. Increasing simultaneous transmission rank can increase aggregate service but also changes intra-cell interference and power.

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

## Try it in MATLAB

Use a recent MATLAB release; the network generation uses Statistics and Machine Learning Toolbox (`poissrnd`) and `polyshape`. Parallel Computing Toolbox is optional for the drivers.

```matlab
cd research/mu-mimo
setup_project
check_project
```

The longer scripts in `experiments/` are working research drivers, not lightweight smoke tests. They write new locally generated files to `results/`. Begin with small Monte Carlo counts and inspect stability and convergence independently.

## Technical notes

The abstraction conditions scheduled rank on queue occupancy and uses state-dependent aggregate service rates in a birth–death-style approximation. A geometric tail is used past the finite queue-state head. Activity is solved separately per user realization. Coverage and rate summaries are then aggregated rather than pooling all geometries before solving.

**Provenance and limitations:** this is a curated, partly reconstructed MATLAB version, not a certified byte-identical copy of the conference code. The geometry generator samples planar Poisson user counts and then marks each position with a height; its site placement uses a spacing constraint rather than an unrestricted PPP. Compatibility names for alternative rank PMFs can alias the same reconstructed PMF. Some reporting scripts retain historical scaling conventions; these should not be confused with physical throughput or energy-efficiency gains. The interference closure and channel calibration are approximations; the code has not been fully validated against the original paper or on MATLAB in this session. No archived simulation results are distributed.

