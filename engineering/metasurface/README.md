# Direction finding with a frequency-diverse aperture

Part of the [Institut Langevin research internship](../../internships/langevin/) · [CST field data](../../internships/langevin/data/) · [MATLAB experiments](../../internships/langevin/matlab/)

![After pilot separation, three normalized correlation functions peak at minus 28, 5 and 31 degrees.](../../assets/illustrations/rendered/angles.png)

A frequency-diverse aperture produces different patterns as the frequency changes. At a fixed angle the receiver sees a signature across frequency. Comparing this signature with a dictionary lets us infer the arrival direction.

~~~matlab
d = run_directions(20,true);
disp([d.truth; d.estimate])
~~~

The [example](run_directions.m) synthesizes a dictionary for a frequency-dependent aperture. It replaces the full-wave field patterns used in the original project. Three sources send distinct pilot sequences. With rows of $S$ containing the pilot sequences and columns of $A$ the corresponding complex channel responses, the observation is $Y=AS+N$.

[The receiver](match_directions.m) first solves a least-squares problem for $A$, then normalizes each fitted column separately. For a fitted response $a$ and dictionary entry $d_\theta$ the score is

$$
s(\theta)=\frac{|d_\theta^H a|}{\|d_\theta\|_2\|a\|_2}.
$$

The peak is insensitive to an unknown complex gain. The example assumes linearly independent pilots and angles on the search grid. It demonstrates the matching algorithm without using measured antenna files.

## How the synthetic aperture forms a signature

The [simulation](run_directions.m) places 24 elements at positions $x_m$ and assigns a complex weight $w_{km}$ to each element at frequency $f_k$. For an angle from broadside,

$$
D_{k,\theta}=\sum_{m=1}^{24} w_{km}e^{j2\pi f_k x_m\sin\theta/c},
\qquad
\widehat A=YS^H(SS^H)^{-1}.
$$

The 25 known pilot symbols per source give a separate column of $\widehat A$ for each of the three sources. At 20 dB the peaks occur at $-28^\circ$, $5^\circ$ and $31^\circ$. The [Langevin study](../../internships/langevin/) replaces the random weights with simulated antenna fields. [ESPRIT](../esprit/) instead exploits the shift between adjacent sensors at a single carrier.

## Companion model

The [single-source model](localize.m) uses a resonant aperture. Run **localize(true)** to compare it with the three-pilot example above.

## Use the simulated fields

The [internship project](../../internships/langevin/) replaces the analytical examples above with the original complex field samples. It also examines noise and range mismatch.

[Research poster](../../internships/langevin/docs/angular-localization-poster.pdf) · [Internship report](../../internships/langevin/docs/internship-report.pdf) · [Engineering examples](../)

[TikZ source](../../assets/illustrations/drawings/angles.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
