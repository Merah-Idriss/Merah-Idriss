# Diversity-Driven RAN Pruning

**Internship supervision · Orange Research, Châtillon · CentraleSupélec, L2S**

**Planned start in February or March 2027** · 5 to 6 months · [Read the internship proposal (PDF)](docs/internship-proposal.pdf)

I’ll be the main supervisor for this internship at Orange Research. We’ll update this page progressively with model descriptions, diagrams and findings as the work advances.

## Which sites can a network retire?

A lightly loaded site can still be the only one with a good link to a group of users. Retiring it shifts their traffic to neighbouring cells. Those cells may then transmit for longer, increasing interference for everyone else. Could changing how the remaining sites operate make the closure feasible?

<p align="center"><img src="../../assets/illustrations/rendered/supervision-card.png" width="545" alt="A proposed site closure transfers an edge user to a serving site and a cooperating neighbour."></p>

We’ll start with the [existing pruning simulator](../../research/ran-pruning/). For the same traffic and candidate site layout, we’ll first evaluate service with the original radio configuration. We’ll then change how the remaining sites use their spectrum and antennas and solve for the new cell loads.

## What can the remaining sites do?

![Frequency bands distribute traffic, steering directs energy, MU-MIMO serves compatible users and cooperating transmitters reach a cell-edge user.](../../assets/illustrations/rendered/supervision.png)

| Radio technique | Question for the study |
| --- | --- |
| Multiband operation | Can a band with wider coverage reach displaced users while other bands carry more traffic? |
| Beamforming, antenna tilt and power | Can a site improve a weak link without creating excessive interference in neighbouring cells? |
| MU-MIMO | Can serving compatible users at the same time reduce the extra load at the remaining sites? |
| Multi-TRP cooperation | Can neighbouring transmission points jointly serve users whose individual links are too weak? |

We’ll integrate the [existing MU-MIMO scheduling and queueing model](../../research/mu-mimo/) and use simplified models for band assignment and cooperation. Each comparison will keep the demand and service targets fixed.

## How we’ll measure pruning depth

Let $\mathcal B$ be the original set of sites, $\mathcal A$ the retained set and $\mathbf u$ the radio configuration. A way to express the study question is

$$
\max_{\mathcal A\subseteq\mathcal B,\,\mathbf u\in\mathcal U(\mathcal A)}
\left(1-\frac{|\mathcal A|}{|\mathcal B|}\right)
$$

subject to

$$
P_{\rm cov}(\mathcal A,\mathbf u)\ge p_{\min},\qquad
Q_{\delta}(T)\ge T_{\min},\qquad
\ell_x(\mathcal A,\mathbf u)<1\quad \forall x\in\mathcal A.
$$

Here $P_{\rm cov}$ measures coverage across the network, $Q_\delta(T)$ is a lower quantile of user throughput and $\ell_x$ is the offered load at site $x$. We’ll compare the largest feasible share of retired sites with each technique alone and with the techniques combined.

## Supervision

| Role | People |
| --- | --- |
| Main supervisor | Idriss Merah · Orange Research and CentraleSupélec, L2S |
| Orange Research co-supervisors | Thierry Clessienne and Berna Sayrac |
| CentraleSupélec contacts | Michel Kieffer and Salah-Eddine Elayoubi |

[Site closure drawing](../../assets/illustrations/drawings/supervision-card.tex) · [Radio techniques in TikZ](../../assets/illustrations/drawings/supervision.tex) · [PhD research](../../research/) · [Portfolio](../../)
