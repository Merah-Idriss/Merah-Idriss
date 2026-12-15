# RF digital predistortion

A memory-polynomial predistorter is fitted by indirect learning: estimate a post-inverse from the amplifier output, update the predistorter coefficients, and evaluate the actual cascaded PA output.

```matlab
cd engineering/predistortion
result = run_dpd('script',true);
test_dpd
```

The two presets preserve the script and slide configurations. `basis_function.m` constructs delayed nonlinear basis terms; `ILA.m` performs the iterative update; `LSE.m` solves a regularized augmented least-squares system. The NMSE of the actual transmitted output is distinguished from the RMS-matched feedback diagnostic. This is a reconstructed example using a synthetic memoryless complex polynomial PA and tone; it is not a hardware PA characterization or a broadband RF compliance test.

## Original project presentation

[Digital Predistorter — Sorbonne, November 5, 2023 (10-page PDF)](docs/DPD-presentation.pdf). The original slides describe the amplifier model, predistortion method and simulations.
