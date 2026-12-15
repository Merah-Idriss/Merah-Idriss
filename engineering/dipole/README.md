# Thin-wire dipole | Method of moments

A reduced-kernel Pocklington-equation example using piecewise sinusoidal current coefficients. The wire is centrally excited; endpoint currents are zero. The plotted quantity is the normalized current distribution.

```matlab
cd engineering/dipole
out = dipole_mom(25,true);
```

Inspect the matrix conditioning and test mesh convergence before using the example for quantitative antenna design. This is a pedagogical implementation, not a validated full-wave solver.
