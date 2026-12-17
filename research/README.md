# PhD thesis research

[Profile](../README.md) · [Documents](../documents/) · [BibTeX](publications.bib) · [ORCID](https://orcid.org/0009-0009-4468-1497) · [All HAL publications](https://hal.science/search/index?q=idriss+merah)

**Idriss Merah** · Orange Innovation and L2S, CentraleSupélec, Université Paris-Saclay

How much radio infrastructure does a network need to keep downloads fast as traffic changes? I study three decisions at different scales. An operator can remove a site, schedule users together on one array, or split a download between two transmitters. In each case, the decision changes how long transmitters stay busy and how much interference other users see.

## The common calculation

For a single-stream link, a convenient starting point is an activity-weighted interference model. If $\Theta_j$ is the probability that transmitter $j$ is busy and $C_u$ is the rate available to user $u$, then

$$
C_u=B\,\mathbb E\!\left[\log_2\!\left(1+\frac{S_u}{N+\sum_j\Theta_j I_{ju}}\right)\right].
$$

Service rates determine how quickly transfers leave the queues. The resulting busy probabilities enter the next interference calculation. The three projects change different terms in this loop. Pruning changes the serving regions, grouping changes the number of simultaneous streams, and file splitting changes which queues receive work together.

## Conference papers

### [RAN pruning for sustainability](ran-pruning/)

**IEEE ICC 2026 · Glasgow** · Published

*Towards Network Design-to-Impact: RAN Pruning for Sustainability*

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

<a href="ran-pruning/"><img src="../assets/illustrations/rendered/ran-card.png" width="560" alt="Users reconnect to neighbouring base stations after a site closes."></a>

For a candidate site set $\mathcal A$, the simulator reassigns users and recomputes load. The search minimizes the number of retained sites subject to coverage and lower-tail throughput requirements.

[Author manuscript](ran-pruning/docs/ICC-2026-paper.pdf) · [HAL](https://hal.science/hal-05646634v1) · [Code](ran-pruning/run_icc2026.m) · [Slides](ran-pruning/docs/ICC-2026-presentation.pdf) · [Poster](ran-pruning/docs/ICC-2026-poster.pdf) · [Publisher DOI](https://doi.org/10.1109/ICC59461.2026.11587681) · [DBLP](https://dblp.org/rec/conf/icc/MerahKECS26)

### [MU-MIMO scheduling and energy efficiency](mu-mimo/)

**IEEE GLOBECOM 2026 · Macao** · Accepted manuscript

*A Unified PHY–MAC Queuing Theoretical Framework for MU-MIMO Optimization*

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

<a href="mu-mimo/"><img src="../assets/illustrations/rendered/mu-card.png" width="560" alt="The scheduler serves a compatible subset of the active transfers."></a>

For $n$ active transfers and $M$ antennas, the scheduler selects a compatible group of size $i$. The grouping threshold $\varepsilon$ changes stream rates and the time each cell stays busy.

[Paper](mu-mimo/docs/GLOBECOM-2026-paper.pdf) · [HAL](https://hal.science/hal-05911868v1) · [Code](mu-mimo/run_grouping.m) · [Slides](mu-mimo/docs/GLOBECOM-2026.pdf) · [Poster](mu-mimo/docs/GLOBECOM-2026-poster.pdf) · [L2S announcement](https://l2s.centralesupelec.fr/sustainable-6g-research-chair/)

### [Split to Assist](split-to-assist/)

**IEEE ICC 2027** · Submitted · Under peer review

*Split to Assist: A Cross layer model for Inter-Cell Transmission Points in Massive MIMO Networks*

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Berna Sayrac and Thierry Clessienne

<a href="split-to-assist/"><img src="../assets/illustrations/rendered/split-card.png" width="560" alt="The serving base station and the assisting point send complementary fractions of a file."></a>

The base station receives $\beta F$ bits and the assisting point receives $(1-\beta)F$. The slower branch sets the completion time. The optimal share depends on traffic, propagation and interference.

[Preprint](split-to-assist/docs/ICC-2027-preprint.pdf) · [HAL](https://hal.science/hal-05911906v1) · [Code](split-to-assist/run_split_network.m) · [Slides](split-to-assist/docs/ICC-2027-presentation.pdf) · [Poster](split-to-assist/docs/ICC-2027-poster.pdf)

## Journal extension

### [A Cross-Layer RAN Pruning Methodology for Sustainability](ran-pruning/journal/)

**Working draft** · In preparation for journal submission

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

<a href="ran-pruning/journal/"><img src="../assets/illustrations/rendered/policy-card.png" width="560" alt="Site availability under the original deployment, pruning, sleep and sleep after pruning."></a>

A site that can sleep overnight may still be needed at peak demand. The extension tracks traffic across time and evaluates coverage, throughput, energy and operational carbon. The public simulator compares four deployment and sleep policies on generated demand.

[Working draft](ran-pruning/journal/RAN-pruning-working-draft.pdf) · [Simulator](ran-pruning/run_ndi.m) · [Model source](ran-pruning/+ndi/) · [Illustrated chapter](ran-pruning/theory/radio-network-design.pdf)

## Related internship supervision

[**Diversity-Driven RAN Pruning**](../supervision/diversity-driven-ran-pruning/) · Orange Research · Planned start in February or March 2027. The internship will integrate the MU-MIMO model into the pruning framework and study how the remaining sites can maintain service.

## Running and citing the work

Start with the instructions on each project page. Run one project at a time to keep similarly named MATLAB functions separate. [Validation notes](../checks/) describe the checks on the public code. The manuscripts report the study results. The public drivers use generated networks and smaller simulation budgets.

[BibTeX records](publications.bib) cover the four wireless communications manuscripts and the [blind speech separation preprint](https://hal.science/hal-05911921v1) from my engineering degree project.
