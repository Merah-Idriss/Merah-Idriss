# 5G Channels, Spatial Consistency and Mobility

**Idriss Merah** · Orange Innovation and Sorbonne Université · WaveWiCom master’s internship · 4 March – 30 August 2024

[MATLAB code](matlab/) · [Channel mobility](../../engineering/spatial-consistency/) · [Defense slides](docs/defense-slides.pdf) · [Poster](docs/spatial-consistency-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![A moving phone receives a direct signal and another signal reflected by the same surface at two locations.](../../assets/channel-mobility.svg)

## What changes when the receiver moves?

Two phones on the same street can receive echoes from the same building. If a simulator generates an independent channel at every position, it loses that shared geometry. I studied how this affects the channel estimates used to select transmission rank and predict user throughput.

I first generated spatially correlated channel parameters, then tracked the path lengths and arrival angles as the receiver moved. I connected this channel model to a network simulator to measure the effect on coverage and throughput.

## What the simulations showed

In the simulation shown on [slide 40 of the defense](docs/defense-slides.pdf) and the [research poster](docs/spatial-consistency-poster.pdf), including spatial consistency lowered the predicted fifth-percentile throughput by **39.6%**. The 95th percentile rose by **3.5%**. The choice of channel model mattered most for users with the lowest rates.

| User throughput | Without spatial consistency | With spatial consistency |
| --- | ---: | ---: |
| 5th percentile | 26.5 Mbit/s | 16.0 Mbit/s |
| Median | 60.45 Mbit/s | 47.2 Mbit/s |
| 75th percentile | 86.65 Mbit/s | 75.2 Mbit/s |
| 95th percentile | 142.5 Mbit/s | 147.5 Mbit/s |

These figures come from the original network study. The public MATLAB project covers the channel and mobility calculations. It uses synthetic geometry and does not include the operator’s network simulator or data.

## Explore the model

1. **[Channel mobility](../../engineering/spatial-consistency/)** follows a direct path and two reflections. Look for the instant when each Doppler shift changes sign.
2. **[Spatial consistency](matlab/spatial_correlation.m)** measures correlation as a function of distance and compares it with the exponential model.
3. **[Wideband MIMO](matlab/)** expands the channel into 12 clusters of 20 rays plus a direct component. Run a fixed-user grid, a continuous trajectory or a trajectory with periodic updates to the scatterers.

## Run the defense route

From the [MATLAB directory](matlab/), run the [25 m track study](matlab/run_track_study.m) to see how quickly the spatial pattern at the receiver changes. Each point summarises a one-metre segment, with the first segment as the reference.

~~~matlab
s = run_track_study(true);
disp([s.startM(:) s.similarity(:)])
~~~

![Simulated covariance similarity and RMS delay spread over the 25 m route at 3.5 GHz.](docs/track-study.svg)

This figure comes from the public implementation with seed 24. The [code guide](matlab/#follow-the-25-m-route-from-the-defense) explains the calculation and how it relates to the original study.

**Supervisors** · Thierry Clessienne, Orange Innovation · Julien Sarrazin, Sorbonne Université

[Research internships](../) · [Portfolio](../../)
