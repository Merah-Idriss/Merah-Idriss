# Rician K-factor estimation

Study finite-sample bias when estimating coherent-to-diffuse power from complex Gaussian observations. Compare known-diffuse-variance and corrected unknown-variance estimates.

```matlab
cd engineering/rician-estimation
out = estimate_k(true);
```

The estimator may be negative at low K before imposing physical nonnegativity; clipping changes the bias. All data are synthetic. This small estimation example does not reproduce an original electromagnetic compatibility campaign or its experimental results.

## Original project presentation

[On the K-Factor Estimation for Rician Channel Simulated in Reverberation Chamber — December 11, 2023 (28-page PDF)](docs/rician-k-factor-presentation.pdf). Original academic presentation, distinct from the simplified code example above.
