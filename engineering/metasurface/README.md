# Direction finding with a frequency-diverse aperture

Part of the [Institut Langevin research internship](../../internships/langevin/) · [CST field data](../../internships/langevin/data/) · [MATLAB experiments](../../internships/langevin/matlab/)

![Each separated signature produces a normalized score over the candidate angles.](../../assets/illustrations/rendered/angles.png)

A frequency-diverse aperture produces different patterns as the frequency changes. At a fixed angle the receiver sees a signature across frequency. Comparing this signature with a dictionary lets us infer the arrival direction.

~~~matlab
d = run_directions();
disp([d.truth; d.estimate])
~~~

The [example](run_directions.m) synthesizes a dictionary for a frequency-dependent aperture. It replaces the full-wave field patterns used in the original project. $K$ sources send linearly independent sequences of $N\ge K$ pilot symbols. With rows of $S$ containing the pilot sequences and columns of $A$ the corresponding complex channel responses, the observation is $Y=AS+W$.

[The receiver](match_directions.m) first solves a least-squares problem for $A$, then normalizes each fitted column separately. For a fitted response $a$ and dictionary entry $d_\theta$ the score is

$$
s(\theta)=\frac{|d_\theta^H a|}{\|d_\theta\|_2\|a\|_2}.
$$

The peak is insensitive to an unknown complex gain. The example assumes linearly independent pilots and angles on the search grid. It demonstrates the matching algorithm without using measured antenna files.

## How the synthetic aperture forms a signature

The [simulation](run_directions.m) places $M$ elements at positions $x_m$ and assigns a complex weight $w_{km}$ to each element at frequency $f_k$. For an angle from broadside,

$$
D_{k,\theta}=\sum_{m=1}^{M} w_{km}e^{j2\pi f_k x_m\sin\theta/c},
\qquad
\widehat A=YS^H(SS^H)^{-1}.
$$

The fitted matrix $\widehat A$ has one column per source. A rank-deficient pilot matrix cannot distinguish every signature. [ESPRIT](../esprit/) uses shifts between adjacent sensors at a single carrier to estimate arrival angles.

## Companion model

The [single-source model](localize.m) uses a resonant aperture. Run **localize(true)** to compare it with the multiple-source model above.

## Use the simulated fields

The [internship project](../../internships/langevin/) replaces the analytical examples above with the original complex field samples. It also examines noise and range mismatch.

[Langevin slides](../../internships/langevin/docs/langevin-slides.pdf) · [Research poster](../../internships/langevin/docs/angular-localization-poster.pdf) · [Internship report](../../internships/langevin/docs/internship-report.pdf) · [Engineering examples](../)

[TikZ source](../../assets/illustrations/drawings/angles.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
