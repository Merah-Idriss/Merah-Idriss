# Network Design-to-Impact | RAN pruning

![Concept illustration](../../media/pruning.png)

**Related conference contribution:** *Towards Network Design-to-Impact: RAN Pruning for Sustainability*, IEEE ICC 2026.

**Question.** How much infrastructure is needed to serve a given demand while maintaining acceptable coverage and file-level throughput? Permanent removal of a site changes association, interference and the traffic assigned to each remaining station. Temporary sleep changes activity without removing installed hardware.

## Model overview

```mermaid
flowchart LR
 A[Candidate topology] --> B[User association]
 B --> C[Link rates]
 C --> D[Cell offered load]
 D --> E[Activity-coupled interference]
 E --> C
 D --> F[Stability and QoS]
 F --> G[Compare network designs]
```

[Read the theoretical guide](theory.md).

## Run the public demonstration

Python 3.10+; no third-party packages or input files.

```bash
cd research/ran-pruning
python network.py
python -m unittest -v test_network.py
```

MATLAB alternative for the fixed-load, single-site-removal comparison:

```matlab
cd research/ran-pruning
report = ran_demo(false);
test_load();
```

| File | Purpose |
|---|---|
| `network.py` | Synthetic geometry, traffic-weighted load iteration, pruning candidates, sleep heuristic, illustrative power calculation |
| `solve_load.m` | MATLAB activity iteration and edge-rate calculation |
| `ran_demo.m` | One-site-removal comparison |
| `test_network.py`, `test_load.m` | Stability, conservation and small analytical cases |

The public model intentionally replaces operational inputs with a fictional normalized layout and an analytic traffic hotspot. Its link abstraction, candidate search and power values are illustrative; it does not recreate the original paper's figures or journal experiments. The sleep rule checks workload after removal; its coverage and throughput are reported separately, not guaranteed by the sleep rule.

## Conference presentation

[IEEE ICC 2026 — revised December 15, 2026, click-through PDF (87 pages including overlays)](docs/ICC-2026-presentation.pdf) · [Published paper and DOI](https://doi.org/10.1109/ICC59461.2026.11587681).

The conference slides and the educational simulator have different scopes; the simulator does not claim to reproduce the conference figures.
