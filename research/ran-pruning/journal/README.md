# A Cross-Layer RAN Pruning Methodology for Sustainability

**Journal extension of IEEE ICC 2026** · Working draft in preparation for submission

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

[Working draft · 12 pages](RAN-pruning-working-draft.pdf) · [MATLAB simulator](../run_ndi.m) · [Model source](../+ndi/) · [Conference paper](../docs/ICC-2026-paper.pdf) · [PhD thesis research](../../)

A station that can sleep when demand is low may still be essential during a peak. Permanent pruning removes the option of waking that site. The extension asks how much of the network must remain installed and how the remaining equipment should operate as demand changes.

![Active, sleeping and retired sites under four policies in quiet and busy intervals.](../../../assets/illustrations/rendered/policy.png)

*Each group of three symbols represents the same three site locations. The example illustrates the decisions available to each policy.*

## Which sites can wake up?

Let $I_x$ indicate an installed site and $A_{x,t}$ a site enabled in period $t$. The constraint $A_{x,t}\le I_x$ captures the difference between retirement and sleep. A sleeping site has $I_x=1$ and $A_{x,t}=0$. A retired site has $I_x=0$ throughout the study.

For each candidate active set, the [radio solver](../+ndi/solve.m) averages the sum rate of the spatial modes over fading. Here $\sigma_{u,k}$ includes large-scale gain and $p_{u,k}$ is the power on mode $k$.

$$
C_u=B\,\mathbb E\!\left[\sum_k
\log_2\!\left(1+\frac{p_{u,k}\sigma_{u,k}^2}{N+I_u(\boldsymbol\rho)}\right)\right].
$$

The [operating policy](../+ndi/operate.m) tries sleeping a lightly loaded site, reassigns its users and solves the loads again. It accepts the change only if every remaining offered load is below the wake threshold. The energy calculation counts each transition from sleep back to service.

$$
P_t=\sum_x\left[A_{x,t}P_0+\rho_{x,t}P_{\rm slope}+
(I_x-A_{x,t})P_{\rm sleep}\right],
$$

$$
E_{\rm kWh}=\frac1{1000}\sum_t
\left(\Delta t_{\rm h}P_t+N_{{\rm wake},t}E_{\rm wake,Wh}\right).
$$

The power terms are in watts. An installed but sleeping radio still draws standby power. The energy model assigns zero operating power to a retired radio.

## What changes after ICC 2026?

The [conference study](../) selects sites using a load-aware retention rule. The extension combines multi-layer MIMO processing with time-varying demand. A site’s load, isolation, local coverage and contribution to low-throughput areas inform the search. After a removal, the model reassigns demand and solves the coupled loads again.

| Policy | Installed sites | Operating decision |
| --- | --- | --- |
| Original | All | Keep all sites available |
| Pruning | Selected subset | Keep the retained sites available |
| Sleep | All | Allow low-load sites to sleep and wake |
| Sleep after pruning | Selected subset | Allow only retained sites to sleep and wake |

## Run the public simulator

Open **research/ran-pruning** in MATLAB or GNU Octave. All four policies see the same demand sequence and channel draws.

~~~matlab
test_ndi()
run_ndi()
c = ndi_config();
c.power = 'waterfill';
r = run_ndi(c);
t = r.search.peakPeriod;
disp([r.baseline.period(t).rho r.pruned.period(t).rho])
disp([sum(r.pruned.kWh) sum(r.combined.kWh)])
~~~

[Configuration](../ndi_config.m) · [Scenario generation](../+ndi/scenario.m) · [Load equilibrium](../+ndi/solve.m) · [Site selection](../+ndi/plan.m) · [Sleep and wake decisions](../+ndi/operate.m) · [Tests](../test_ndi.m)

The public simulator creates nine sites and a moving hotspot. It reports installed sites, worst-period coverage, worst-period fifth-percentile throughput and energy in kWh. Compare energy and service together. Sleep decisions can reduce power while also reducing edge throughput.

The working draft develops traffic-weighted performance and operational carbon accounting. The public example uses equal-area samples, flat Rayleigh fading and fixed rank. It measures energy and leaves carbon conversion outside the code. No operator traffic, real site coordinates or private simulation outputs are included.

[Illustrated theory chapter](../theory/radio-network-design.pdf) · [LaTeX source](../theory/radio-network-design.tex) · [Short mathematical guide](../theory.md) · [BibTeX](../../publications.bib)

[TikZ source](../../../assets/illustrations/drawings/policy.tex) · [Illustrations](../../../assets/illustrations/) · [Portfolio](../../../)
