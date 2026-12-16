# Estimating the Rician K-factor

[Code](run_rician.m) · [Slides](docs/rician-k-factor-presentation.pdf) · [Poster](docs/rician-estimation-poster.pdf)

**Sorbonne Université · Electromagnetic compatibility**<br>
Original project with Serge Afouda and Yan Guo.

![A chamber stirrer produces changing field samples. The receiver estimates the coherent and diffuse powers before correcting their ratio.](../../assets/illustrations/rendered/rician.png)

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

## Where the bias comes from

For one frequency, write $h_i=\mu+w_i$ with $w_i\sim\mathcal{CN}(0,v)$. The coherent part survives averaging. The diffuse part also leaves a small positive contribution in the squared magnitude of the sample mean.

$$
\bar h=\frac1N\sum_{i=1}^{N}h_i,\qquad
\mathbb E|\bar h|^2=|\mu|^2+\frac vN,\qquad
s^2=\frac{\sum_i|h_i-\bar h|^2}{N-1}.
$$

For independent complex Gaussian observations, $\bar h$ and $s^2$ are independent and $(N-1)s^2/v$ has a unit-scale gamma law with shape $N-1$. Taking a reciprocal changes the expectation. For $N>2$,

$$
\mathbb E\!\left[\frac1{s^2}\right]=\frac{N-1}{v(N-2)},\qquad
\mathbb E\!\left[\frac{|\bar h|^2}{s^2}\right]=
\frac{N-1}{N-2}\left(K+\frac1N\right).
$$

At $K=1$ and $N=30$, the uncorrected mean should be $1.0702$. The [6,000-trial experiment](run_rician.m) gives **1.0685** before correction and **0.9984** afterward. Averaging ten independent frequency estimates reduces the simulated standard deviation from **0.3291** to **0.1008**. Correlated frequencies would generally give a smaller gain.

## Companion model

Run **estimate_k(true)** for the earlier bias experiment on a logarithmic K grid. The [extended version](run_rician.m) adds a comparison of independent frequency bins.

## Original project presentation

[On the K-Factor Estimation for Rician Channel Simulated in Reverberation Chamber — December 11, 2023 (28-page PDF)](docs/rician-k-factor-presentation.pdf). Original academic presentation, distinct from the simplified code example above.

[TikZ source](../../assets/illustrations/drawings/rician.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
