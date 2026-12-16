# Split to Assist: A Cross layer model for Inter-Cell Transmission Points in Massive MIMO Networks

**IEEE ICC 2027** · Submitted · Under peer review

Idriss Merah, Michel Kieffer, Salah-Eddine Elayoubi, Berna Sayrac and Thierry Clessienne

[Preprint](docs/ICC-2027-preprint.pdf) · [Code](run_split_network.m) · [Slides](docs/ICC-2027-presentation.pdf) · [Poster](docs/ICC-2027-poster.pdf) · [All PhD research](../)

<img src="../../assets/split-to-assist.svg" width="760" alt="The base station sends 65% and the inter-cell transmission point sends 35% of one file to the same phone.">

A user near a cell boundary can receive one part of a file from its base station and the rest from a nearby inter-cell transmission/reception point (I-TRP). The phone needs both parts. Sending too much over either path can leave the other path idle while the download is still in progress.

In the scenario in Figure 4 of the [preprint](docs/ICC-2027-preprint.pdf), all three activity models favor a base-station share near **65%**. The illustration shows that operating point. The best share depends on traffic, geometry and interference.

## How the split changes the queues

For a file of size $F$, the base station receives $\beta F$ bits and the I-TRP receives $(1-\beta)F$. With both links active, the completion time is

$$
T_{\mathrm{file}}=\max\{T_{\mathrm{BS}},T_{\mathrm{I\text{-}TRP}}\}.
$$

The two queues see related arrivals. Conditioning interference on the serving transmitter being busy changes the predicted link rates. Those rates change queue lengths and activity, so the simulator solves the coupled system again for each candidate split.

## Run in MATLAB or GNU Octave

Open **research/split-to-assist** as the current folder. The first example isolates two processor-sharing queues with fixed peak rates. The second runs the network model on generated geometry.

~~~matlab
demo = split_demo(false);      % Use true to plot the two rate bounds
p = split_config();
r = run_split_network(p);
disp(r.rateNames)
lower = strcmp(r.rateNames, 'tightLower');
upper = strcmp(r.rateNames, 'tightUpper');
marginal = strcmp({r.cfg.activity}, 'marginal');
bounds = r.exactEdgeMbps(:, [find(lower), find(upper)], 1);
disp([r.beta(marginal), bounds(marginal,:)])
~~~

The three displayed columns give the base-station share and the lower and upper fifth-percentile rates in Mbit/s for the marginal-activity model. The simulator calls the base-station share `omega` internally and uses `AP` for the I-TRP. In the two-queue demo, `demo.beta` is the base-station share and `demo.fraction` is the complementary helper share.

For the preprint’s split grid, keep the same generated layout and vary only the fraction.

~~~matlab
p.omega = (0:40)/40;
sweep = run_split_network(p);
disp(sweep.density(1).bestOmegaTightLower)
test_split()
~~~

Check `converged` and `feasible` for every configuration before interpreting the rates. The small default run uses one layout, one user realization, two shadowing fields and four fast-fading draws. It is intended for inspecting the algorithm. The preprint uses larger arrays, more traffic and a substantially larger simulation budget.

## Follow one request through the simulator

| Step | Implementation |
| --- | --- |
| Place I-TRPs along shared boundaries and associate users | [Deployment](simulator/buildDeployment.m) · [Edge sampling](simulator/bsapSampleEdgeAPs.m) · [User generation](simulator/generateUEs.m) |
| Assign file fractions to each queue | [Link construction](simulator/buildLinks.m) |
| Generate spatial channels and calculate interference | [Channels](simulator/ChannelGen.m) · [Physical layer](simulator/evaluatePHY.m) |
| Reconcile service rates and transmitter activity | [Activity models](conditionalActivity.m) · [Fixed point](simulator/FixedPointIterations.m) |
| Bound file throughput and invert the mixture of CDFs | [File rates](fileRateMetrics.m) · [Sample quantiles](simulator/exactCellEdge.m) |

The [driver](run_split_network.m) creates its own temporary directory for channel samples and per-job results, then removes it when the run finishes. The public code uses half-plane clipping for the Voronoi geometry. It includes the numerical routines and component tests from the research simulator. Archived simulation outputs and figure-editing scripts are excluded.

[Simulation settings](split_config.m) · [Tests](test_split.m) · [BibTeX](../publications.bib) · [Profile](../../README.md)
