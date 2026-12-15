# Thin-wire dipole | Method of moments

A reduced-kernel Pocklington-equation example using piecewise sinusoidal current coefficients. The wire is centrally excited; endpoint currents are zero. The plotted quantity is the normalized current distribution.

```matlab
cd engineering/dipole
out = dipole_mom(25,true);
```

Inspect the matrix conditioning and test mesh convergence before using the example for quantitative antenna design. This is a pedagogical implementation, not a validated full-wave solver.

## Original project presentation

[Method of Moments — November 5, 2023 (20-page PDF)](docs/method-of-moments-presentation.pdf). Includes wire-antenna modeling, basis-function choices and comparison with NEC.
