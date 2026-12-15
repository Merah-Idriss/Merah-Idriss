# Estimating the Rician K-factor

**Sorbonne Université · Electromagnetic compatibility**<br>
Original project with Serge Afouda and Yan Guo.

![Empirical CDFs for generated Rician samples](../../assets/rician.svg)

A chamber stirrer changes the diffuse component of the received field. The part that stays coherent across stirrer positions is the numerator of the K-factor. How much bias do we introduce if we estimate both powers from the same short record?

~~~matlab
r = run_rician(true);
disp([r.K(:) r.means])
~~~

For independent circular complex Gaussian samples with mean $\mu$ and diffuse power $v$, $K=|\mu|^2/v$. If $v$ is known, subtracting $1/N$ from the ratio $|\bar h|^2/v$ removes the mean-estimation bias. For the sample variance $s^2$ with denominator $N-1$, use

$$
\widehat K=\frac{N-2}{N-1}\frac{|\bar h|^2}{s^2}-\frac1N,\qquad N>2.
$$

The [estimator](k_estimators.m) keeps negative estimates in linear units. Clipping them to zero increases the mean near the Rayleigh limit. [The experiment](run_rician.m) compares both estimators with and without correction, then averages ten independent frequency estimates at a common K. Real frequency bins may be correlated.

## Companion model

Run **estimate_k(true)** for the earlier bias experiment on a logarithmic K grid. The [extended version](run_rician.m) adds a comparison of independent frequency bins.

[All projects](../README.md)

## Original project presentation

[On the K-Factor Estimation for Rician Channel Simulated in Reverberation Chamber — December 11, 2023 (28-page PDF)](docs/rician-k-factor-presentation.pdf). Original academic presentation, distinct from the simplified code example above.
