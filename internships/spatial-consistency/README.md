# 5G Channels, Spatial Consistency and Mobility

**Idriss Merah** · Orange Innovation and Sorbonne Université · WaveWiCom master’s internship · 4 March – 30 August 2024

[MATLAB code](matlab/) · [Channel mobility](../../engineering/spatial-consistency/) · [Defense slides](docs/defense-slides.pdf) · [Poster](docs/spatial-consistency-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![A moving phone receives a direct signal and another signal reflected by the same surface at two locations.](../../assets/channel-mobility.svg)

## What changes when the receiver moves?

Two phones on the same street can receive echoes from the same building. If a simulator generates an independent channel at every position, it loses that shared geometry. I studied how this affects the channel estimates used to select transmission rank and predict user throughput.

I first generated spatially correlated channel parameters, then tracked the path lengths and arrival angles as the receiver moved. I connected this channel model to a network simulator to measure the effect on coverage and throughput.

## What the simulations showed

In the experiment reported in [Table 5.4 of the manuscript](docs/internship-report.pdf), spatial consistency reduced fifth-percentile throughput by **39.6%**. The highest-throughput users saw a small increase. The choice of channel model changed different parts of the distribution in different directions.

| User throughput | Without spatial consistency | With spatial consistency |
| --- | ---: | ---: |
| 5th percentile | 26.5 Mbit/s | 16.0 Mbit/s |
| Median | 60.45 Mbit/s | 47.2 Mbit/s |
| 95th percentile | 142.5 Mbit/s | 147.5 Mbit/s |

These figures come from the original network study. The public MATLAB project covers the channel and mobility calculations. It uses synthetic geometry and does not include the operator’s network simulator or data.

## Explore the model

1. **[Channel mobility](../../engineering/spatial-consistency/)** follows a direct path and two reflections. Look for the instant when each Doppler shift changes sign.
2. **[Spatial consistency](matlab/spatial_correlation.m)** measures correlation as a function of distance and compares it with the exponential model.
3. **[Wideband MIMO](matlab/)** expands the channel into 12 clusters of 20 rays plus a direct component. Run a fixed-user grid, a continuous trajectory or a trajectory with periodic updates to the scatterers.

**Supervisors** · Thierry Clessienne, Orange Innovation · Julien Sarrazin, Sorbonne Université

[Research internships](../) · [Portfolio](../../)
