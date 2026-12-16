# Spatially consistent 5G MIMO channels

[Internship](../) · [Manuscript](../docs/internship-report.pdf) · [Channel mobility](../../../engineering/spatial-consistency/) · [Numerical tests](test_spatial_consistency.m)

## Run a short trajectory

Open this directory in MATLAB or GNU Octave. The examples generate their own inputs, require no external data and restore the caller’s random state.

~~~matlab
cfg = spatial_config('quick');
r = run_spatial_consistency(cfg, false);
disp(size(r.H))
disp([r.midpointS(1:5).' r.dopplerHz(1,1:5).'])
test_spatial_consistency()
~~~

The two-metre run returns a **9 × 4 × 9 × 241** array. Its axes are receive antenna, transmit antenna, frequency offset and time. The receiver moves at 20 km/h. Each time step covers at most one quarter of a wavelength at 9 GHz. Pass `true` for plots of delay spread and Doppler.

## Experiments

| Entry point | What changes | Output |
| --- | --- | --- |
| [spatial_correlation](spatial_correlation.m) | Distance between samples of a random field | Measured autocorrelation and exponential target |
| [run_spatial_grid](run_spatial_grid.m) | Location of each fixed user | Channel matrix per location and similarity to the first user |
| [run_spatial_consistency](run_spatial_consistency.m) | Location of one receiver on a continuous path | Wideband MIMO response, delays, Doppler and powers |
| [run_segments](run_segments.m) | Geometry refreshed at quasi-stationary intervals | Segments with global timestamps and optional covariance statistics |
| [run_track_study](run_track_study.m) | 25 m route at 3.5 GHz from the defense | Receive covariance similarity and delay spread every metre |

~~~matlab
acf = spatial_correlation(false);
users = run_spatial_grid();
track = run_spatial_consistency(spatial_config('track'), false);
parts = run_segments();
~~~

The default grid samples five points using 600 tones spaced by 30 kHz over 18 MHz at 3 GHz. To study other locations, pass a 3 × U matrix of Cartesian coordinates in metres to `run_spatial_grid`. Each location uses the same random field realisation. Similarity is the magnitude of the normalised inner product of the two vectorised channel matrices.

The long track travels 50 m in nine seconds. The continuous version keeps the scattering geometry fixed and evaluates 6,001 receiver positions. The segmented version sets the target segment length to half the RMS correlation distance. Neighbouring segments share an endpoint and a spatial field, while the scatterers are reinitialised. Doppler is evaluated within each segment to avoid differentiating across a geometry change.

## Follow the 25 m route from the defense

[Slide 29](../docs/defense-slides.pdf) places a receiver at $(50,100)$ m moving along the positive $y$ axis at 10 km/h. The [track experiment](run_track_study.m) uses the 3.5 GHz carrier, 18 MHz bandwidth and 9 × 4 channel from the slides. It refreshes the geometry at one-metre intervals and uses 600 tones, 30 kHz apart.

~~~matlab
s = run_track_study(false);
disp([s.startM(:) s.similarity(:) 1e9*s.meanDelaySpreadS(:)])
~~~

How similar is each segment to the first one? Following equations (5.9) and (5.10) of the report, average the receive covariance over the $F$ tones and $T$ snapshots of segment $k$, then take the normalised matrix inner product.

$$
R_k = \frac{1}{FT}\sum_{f,t} H_k(f,t) H_k(f,t)^{\mathrm H},
\qquad
\rho_k = \frac{\mathrm{Re}\,\mathrm{tr}(R_1^{\mathrm H}R_k)}
{\lVert R_1\rVert_F\lVert R_k\rVert_F}.
$$

![In one simulation, the delay spread peaks in the segment starting at 17 m and covariance similarity reaches its minimum at 19 m.](../docs/track-study.svg)

The two features describe different aspects of the channel. The delay spread measures the time dispersion of the echoes. Covariance similarity measures the spatial pattern across the receive antennas. In this example their extremes occur two metres apart.

The plot shows one new realisation in GNU Octave 9.4.0 with seed 24. Random numbers can vary across environments. To keep memory use small, the driver releases each channel after computing its statistics. To inspect individual snapshots, use `[parts, s] = run_segments(spatial_config('defense'));`.

## Read the channel

![Two receiver positions share the last reflection point. Snapshots enter the receive covariance.](../../../assets/illustrations/rendered/mobility.png)

For path powers $P_p$ and delays $\tau_p$, the [spread calculation](+sc/spread.m) summarizes the width of the power delay profile. The weighted mean and RMS spread are

$$
\bar\tau=\frac{\sum_p P_p\tau_p}{\sum_p P_p},\qquad
\sigma_\tau=\sqrt{\frac{\sum_p P_p(\tau_p-\bar\tau)^2}{\sum_p P_p}}.
$$

A common propagation delay shifts the mean but leaves the spread unchanged. The [track study](run_track_study.m) averages these spreads within each segment.

The [configuration](spatial_config.m) specifies the antenna shapes, velocity, carrier, bandwidth, number of tones, random seed and correlation distances. The default transmitter has a 2 × 2 panel and the receiver a 3 × 3 panel. Each diffuse cluster contains 20 rays.

| Field | Interpretation |
| --- | --- |
| `rxM`, `timeS` | 3 × T receiver positions in metres and the time grid in seconds |
| `frequencyOffsetHz` | Baseband frequency offsets relative to the carrier |
| `delayS`, `power` | One row per path, one column per time sample. Row one is the direct path. Powers sum to one before antenna response and path loss. |
| `clusterId` | Zero for the direct path, positive cluster indices for the diffuse rays |
| `dopplerHz`, `midpointS` | Signed frequency shifts and their interval midpoints |
| `rmsDelayS`, `lossDb` | Power-weighted delay spread and path loss including shadow fading |
| `largeScale` | Shadow fading, linear Rician K-factor, delay and angular spreads |

For path length $d_p(t)$, the propagation phase at frequency offset $f$ is $-2\pi(f_c+f)d_p(t)/c$. The Doppler shift follows from $-f_c\,\Delta(d_p/c)/\Delta t$. The phase already accounts for motion, so applying an additional Doppler rotation would count it twice.

## From the internship scripts to the package

| Original scripts | Current implementation |
| --- | --- |
| `testchannel_mobility.m`, `testcanal.m` | [Moving receiver](run_spatial_consistency.m), [segments](run_segments.m) and [fixed users](run_spatial_grid.m) |
| `autocorrelation 1.m`, `TLSPgen.m` | [Correlation experiment](spatial_correlation.m), [spatial fields](+sc/field.m) and [large-scale parameters](+sc/large_scale.m) |
| `Exp.m`, `Unif.m`, `Mycluster.m` | [Gaussian probability transform, delays, angles and powers](+sc/clusters.m) |
| `compute_rms_angle.m`, `compute_rms_delay.m` | [Linear and circular spreads](+sc/spread.m) |
| `MyRays.m`, `position.m`, `drifting.m` | [Ray directions and scattering points](+sc/rays.m) and [geometry updates](+sc/track.m) |
| `URA.m`, `PolTransform.m`, `RRP.m` | [Array coordinates](+sc/array_positions.m) and [polarised element response](+sc/element_response.m) |
| `Doppler.m`, `Doppler_Los.m`, `Los_coeff_gen.m`, `NLos_coeff_gen.m`, `pathloss.m` | [Direct and diffuse channel synthesis](+sc/track.m), [Doppler](run_spatial_consistency.m) and [path loss](+sc/path_loss.m) |

## Modelling choices and limits

- The missing sum-of-sinusoids routine is implemented in [field.m](+sc/field.m). Large-scale parameter ordering, arrival spread and symmetric correlations follow the line-of-sight column of Table 3.1 in the report. The diffuse delay weighting retains the mobility script’s coefficient.
- Each diffuse ray has two fixed interaction points, so the sampled departure direction, arrival direction and initial length can hold together. Motion changes the final leg. The direct path follows the exact separation. A panel spacing of 0.4 wavelengths, a rolled receiver and polarisation mixing determine the array response.
- Path loss uses metres and converts the carrier to GHz. The single-slope expression is extrapolated near the site. Ray powers use the local K-factor. Summing the rays at each time step avoids a large antenna-by-ray-by-time workspace.
- This is a research model of an urban microcell with a direct path and diffuse multipath. It does not cover every 3GPP scenario, blockage, scheduling or network throughput. The report documents the larger system study. The [original mobility example](../../../engineering/spatial-consistency/) remains available for a direct path and two single-bounce paths.

The [tests](test_spatial_consistency.m) check correlation, repeated locations, angular wrapping, array spacing, delay spread, path loss, power conservation, Doppler bounds and direction, reproducibility and segment boundaries. The examples were run in GNU Octave 9.4.0. Native MATLAB execution remains unverified.
