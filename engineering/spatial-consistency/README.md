# Spatial consistency along a terminal trajectory

Part of [5G Channels, Spatial Consistency and Mobility](../../internships/spatial-consistency/) · [Clustered MIMO simulator](../../internships/spatial-consistency/matlab/)

![Doppler shift on direct and reflected paths along the same trajectory](../../assets/spatial-consistency.svg)

When a terminal passes a base station, the direct path stops shortening and starts growing. The Doppler shift changes sign at closest approach. A reflected path can change sign at a different instant because its final segment points in another direction.

~~~matlab
p = run_mobility(true);
disp([p.midpoint(1:4) p.doppler(1:4,:)])
~~~

The [trajectory](run_mobility.m) passes a transmitter and two fixed scatterers. The [path tracker](track_paths.m) computes delay, azimuth, elevation and phase from one geometric model. For path length $L(t)$, carrier frequency $f_c$ and speed of light $c$,

$$
\tau(t)=L(t)/c,\qquad
\phi(t)=-2\pi f_c[\tau(t)-\tau(0)],\qquad
f_D(t)=-f_c\,\frac{d\tau}{dt}.
$$

Phase is relative to the first sample. Doppler is stored at interval midpoints. The example isolates one part of the spatial consistency problem I worked on during my 5G PHY internship. It uses fixed reflectors and does not implement the full 3GPP channel model.

## Companion model

The [sum-of-sinusoids example](mobile_channel.m) compares a coherent sequence of fades against independent channel redraws. Run **mobile_channel(true)** to inspect the spatial correlation.

[Research internships](../../internships/) · [Engineering examples](../README.md)
