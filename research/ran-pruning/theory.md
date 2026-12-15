# Load-aware radio network planning

*An educational note — Idriss Merah's research portfolio*

This guide introduces the modeling chain behind the design-to-impact research direction. It is an independently phrased introduction, not a copy or complete derivation of the manuscript under review. No manuscript-specific experimental settings, figures or numerical conclusions are reproduced.

## 1. From physical infrastructure to service regions

Let \(\mathcal S\) denote a bounded service region and \(\Phi\) the set of sites. For a candidate installed subset \(\mathcal A\subseteq\Phi\), define the serving site at location \(y\) as the site maximizing a chosen large-scale association metric \(g_x(y)\):

$$
a(y;\mathcal A)=\arg\max_{x\in\mathcal A}g_x(y),\qquad
V_x(\mathcal A)=\{y\in\mathcal S:a(y;\mathcal A)=x\}.
$$

With identical monotone distance-only path loss, the regions reduce to clipped Voronoi cells. Shadowing or unequal powers may produce a different association. Geometry matters because removing a site does not remove its demand: remaining service regions must be recomputed.

In a stochastic-geometry interpretation, the base-station positions and the user positions can be modeled as spatial point processes. Simulation windows, guard regions and the population over which results are averaged must be defined explicitly; a conditioned site count or minimum spacing changes the point-process law.

## 2. Flow traffic rather than full-buffer traffic

Write \(\nu(y,t)\) for the intensity of new downloads (flows per second per square metre), and \(F\) for the mean requested size in bits. The offered bit demand density is \(d(y,t)=F\nu(y,t)\). For fixed association,

$$
\lambda_x(t)=\int_{V_x}\nu(y,t)\,dy.
$$

Unlike a full-buffer model, a cell can empty. The resulting activity is an output of the service model, not an externally imposed constant. This creates a feedback between radio performance and demand.

## 3. Physical-layer service

A scalar effective link example is

$$
\gamma_x(y;\boldsymbol a)=
\frac{P_xG_x(y)}
{N_0B+\sum_{z\ne x}a_zP_zG_z(y)+I_{\rm ext}(y)}.
$$

Here \(a_z\) approximates the fraction of time that an interfering transmitter is active. The expression replaces instantaneous activity with its mean; it is an approximation, particularly when interfering queues are correlated. Desired beamforming, intra-cell interference and the distribution of fading can be included in richer link models. Define \(c_x(y)=B\mathbb E[\log_2(1+\gamma_x(y))]\) in bit/s. Shannon's formula is a link abstraction, not a guarantee of application throughput.

## 4. Processor sharing and stability

Under a stationary, single-resource processor-sharing approximation with Poisson arrivals, independent file sizes and location-dependent peak rates,

$$
w_x=\int_{V_x}\frac{F\nu(y)}{c_x(y)}\,dy.
$$

The dimensionless offered work \(w_x\) must be strictly below one for the stationary queue interpretation. In this model, the time fraction busy is \(w_x\). A tagged download at position \(y\) has mean sojourn time \(F/[c_x(y)(1-w_x)]\); its ratio of mean size to mean sojourn time is

$$
R_x(y)=c_x(y)(1-w_x).
$$

This ratio is not the expectation of the instantaneous application rate. The constant-service M/G/1 processor-sharing model is a starting point; state-dependent spatial multiplexing requires an explicitly justified service-rate approximation.

## 5. Closing the interference–load loop

For a fixed topology, solve \(a_x=\min(1,w_x(\boldsymbol a))\). In numerical work a damped iteration can be written

$$
\boldsymbol a^{(k+1)}=(1-\eta)\boldsymbol a^{(k)}+
\eta\min(\mathbf 1,\boldsymbol w(\boldsymbol a^{(k)})),\quad 0<\eta\le1.
$$

The capped iteration can converge to a saturated cell. **Convergence is not a certificate of queue stability.** Retain the uncapped workload and test it separately. If a candidate is unstable, stationary throughput is not defined there; the public example records zero as an explicit outage convention.

## 6. Spatial quality of service

Coverage is a probability of meeting an SINR threshold. Its numerical value depends on how locations, fading and queue states are sampled.

$$
P_{\rm cov}(\tau)=\mathbb P(\gamma\ge\tau).
$$

A lower-tail measure is the 5th percentile of file throughput under a stated user, area or traffic weighting. For a demand-weighted CDF, for example,

$$
F_R(r)=\frac{\int_{\mathcal S}\nu(y)\mathbf1\{R_{a(y)}(y)\le r\}\,dy}
{\int_{\mathcal S}\nu(y)\,dy},\qquad
R_{.05}=\inf\{r:F_R(r)\ge .05\}.
$$

Changing the weighting changes the metric. A stable-only statistic must disclose the excluded area or demand.

## 7. Infrastructure decisions and operating policies

A planning problem can be expressed generically as

$$
\min_{\mathcal A\subseteq\Phi}|\mathcal A|
\quad\text{subject to}\quad
P_{\rm cov}\ge p_\star,\quad R_{.05}\ge r_\star,\quad w_x<1.
$$

A practical search can rank sites using workload, weak-user service or geometric redundancy, then re-evaluate every candidate in the coupled network. A retention score is a heuristic, not a proof of feasibility. Candidate comparisons should keep the offered demand fixed.

A permanently removed site cannot reactivate at a later peak. An installed sleeping site can, with its own energy, timing and service constraints. For time periods of length \(\Delta t\), an illustrative accounting is

$$
E=\sum_t\Delta t\sum_{x\in\mathcal A}P_x(t)+E_{\rm wake}N_{\rm wake}.
$$

Power multiplied by time gives energy; the units must be consistent. Operational energy and lifecycle environmental impacts are different quantities. This guide makes no claim to quantify lifecycle savings.

## 8. Reproducible workflow

1. Generate a fictional geometry and spatial demand; record the units.
2. Select a topology and recompute association.
3. Compute the link model and solve the load fixed point.
4. Reject unstable cases and evaluate both coverage and edge throughput.
5. Compare designs with a common reference demand, recording assumptions.

The small [Python demonstration](network.py) and [MATLAB load solver](solve_load.m) implement a scalar, discretized illustration of this chain, not the operator simulator or the full journal methodology.

