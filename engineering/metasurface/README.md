# Direction finding with a frequency-diverse aperture

Part of the [Institut Langevin research internship](../../internships/langevin/) · [CST field data](../../internships/langevin/data/) · [MATLAB experiments](../../internships/langevin/matlab/)

![Matched frequency signatures for three on-grid emitters](../../assets/direction-finding.svg)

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

## Companion model

The [single-source model](localize.m) uses a resonant aperture. Run **localize(true)** to compare it with the three-pilot example above.

## Use the simulated fields

The [internship project](../../internships/langevin/) replaces the analytical examples above with the original complex field samples. It also examines noise and range mismatch.

[Research poster](../../internships/langevin/docs/angular-localization-poster.pdf) · [Internship report](../../internships/langevin/docs/internship-report.pdf) · [Engineering examples](../)
