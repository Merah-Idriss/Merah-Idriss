# A Cross-Layer RAN Pruning Methodology for Sustainability

**Journal extension of IEEE ICC 2026** · Working draft in preparation for submission

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Thierry Clessienne and Berna Sayrac

[Working draft · 12 pages](RAN-pruning-working-draft.pdf) · [MATLAB simulator](../run_ndi.m) · [Model source](../+ndi/) · [Conference paper](../docs/ICC-2026-paper.pdf) · [PhD thesis research](../../)

A station that can sleep when demand is low may still be essential during a peak. Permanent pruning removes the option of waking that site. The extension asks how much of the network must remain installed and how the remaining equipment should operate as demand changes.

<img src="../../../assets/pruning-policies.svg" width="760" alt="At quiet and busy times, removed sites stay absent while sleeping sites can wake up.">

*Each group of three symbols represents the same three site locations. The example illustrates the decisions available to each policy.*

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
