# 5G Channels, Spatial Consistency and Mobility

**Idriss Merah** · Orange Innovation and Sorbonne Université · WaveWiCom master’s internship · 4 March – 30 August 2024

[MATLAB code](matlab/) · [Channel mobility](../../engineering/spatial-consistency/) · [Defense slides](docs/defense-slides.pdf) · [Poster](docs/spatial-consistency-poster.pdf) · [Internship manuscript](docs/internship-report.pdf)

![A common reflection point changes delay along the trajectory. The receiver compares covariance over successive route segments.](../../assets/illustrations/rendered/mobility.png)

## What changes when the receiver moves?

Two phones on the same street can receive echoes from the same building. If a simulator generates an independent channel at every position, it loses that shared geometry. I studied how this affects the channel estimates used to select transmission rank and predict user throughput.

I first generated spatially correlated channel parameters, then tracked the path lengths and arrival angles as the receiver moved. I connected this channel model to a network simulator to measure the effect on coverage and throughput.

## From a shared street to a channel matrix

A nearby receiver should sample the same random field. The [field generator](matlab/+sc/field.m) draws a bank of wave vectors and phases once, then evaluates that bank at every position $\mathbf r$. For correlation distance $d_c$ it targets

$$
Z(\mathbf r)=\sqrt{\frac{2}{M}}\sum_{m=1}^M
\cos(\mathbf k_m^\top\mathbf r+\phi_m),
\qquad
\mathbb E[Z(\mathbf r)Z(\mathbf r+\Delta\mathbf r)]
=e^{-\|\Delta\mathbf r\|/d_c}.
$$

Large-scale parameters vary across the route. At the ray level, the changing length $L_p(t)$ sets both delay and Doppler. With a frequency offset $\nu$ from the carrier, the [wideband response](matlab/+sc/track.m) can be written as

$$
H(t,\nu)=\sum_p A_p(t)\,
e^{-j2\pi(f_c+\nu)L_p(t)/c},
\qquad f_{D,p}=-\frac{f_c}{c}\frac{dL_p}{dt}.
$$

The matrix $A_p$ contains the ray amplitude, initial phase, polarization and array responses. Motion already changes the carrier phase. Multiplying by another Doppler phasor would count that motion twice.

### How much does the spatial pattern change?

[run_segments.m](matlab/run_segments.m) pools snapshots and frequency bins within each segment $j$ and compares the receive covariance with a reference segment $r$.

$$
R_j=\frac{1}{N_t N_f}\sum_{t,\nu} H(t,\nu)H(t,\nu)^H,
\qquad
s_j=\frac{\operatorname{Re}\operatorname{tr}(R_r^H R_j)}
{\|R_r\|_F\|R_j\|_F}.
$$

Here $N_t$ counts time snapshots. Equal spatial patterns give $s_j=1$ even if the received powers differ. The normalization removes overall gain so the score captures the spatial structure.

## Why spatial consistency affects throughput

Nearby users can share propagation paths. Their channel directions can then be more closely aligned, changing the rank available to a scheduler. The [defense](docs/defense-slides.pdf) and [poster](docs/spatial-consistency-poster.pdf) compare the resulting throughput distributions, including the lower tail.

The public MATLAB implementation covers channel and mobility calculations on synthetic geometry. The operator’s system simulator and traffic data remain private.

## Explore the model

1. **[Channel mobility](../../engineering/spatial-consistency/)** follows direct and reflected paths. Look for the instant when each Doppler shift changes sign.
2. **[Spatial consistency](matlab/spatial_correlation.m)** measures correlation as a function of distance and compares it with the exponential model.
3. **[Wideband MIMO](matlab/)** combines a direct component with clusters of diffuse rays. Run a fixed-user grid, a continuous trajectory or a trajectory with periodic updates to the scatterers.

## Run the defense route

From the [MATLAB directory](matlab/), run the [track study](matlab/run_track_study.m). Each point compares a segment with the initial segment.

~~~matlab
s = run_track_study(true);
disp([s.startM(:) s.similarity(:)])
~~~

The [code guide](matlab/#follow-the-route-from-the-defense) explains the calculation. The [reference plot](docs/track-study.svg) shows how the covariance similarity and RMS delay spread evolve along the same route.

**Supervisors** · Thierry Clessienne, Orange Innovation · Julien Sarrazin, Sorbonne Université

[Research internships](../) · [Portfolio](../../)

[TikZ source](../../assets/illustrations/drawings/mobility.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
