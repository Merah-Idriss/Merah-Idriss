# Spatial consistency along a terminal trajectory

Part of [5G Channels, Spatial Consistency and Mobility](../../internships/spatial-consistency/) · [Clustered MIMO simulator](../../internships/spatial-consistency/matlab/)

![Two reflectors and one direct path have different Doppler zero crossings.](../../assets/illustrations/rendered/doppler.png)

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

## Where does the zero crossing occur?

Let $\mathbf p(t)$ be the terminal position and $\mathbf q$ the last fixed point on the path. For a reflected path, all earlier legs contribute a constant $L_0$. Differentiating $L(t)=L_0+\|\mathbf p(t)-\mathbf q\|$ gives

$$
f_D(t)=-\frac{f_c}{c}\,
\frac{(\mathbf p(t)-\mathbf q)^\top\mathbf v}{\|\mathbf p(t)-\mathbf q\|}.
$$

[run_mobility.m](run_mobility.m) sets $x(t)=12(t-4)$ metres. The radial speed vanishes when $x(t)=q_x$. The tracker therefore predicts zero crossings at **1.92 s**, **4.00 s** and **6.42 s** for reflection A, the direct path and reflection B, respectively. Their times depend on the final leg, even when the carrier and terminal speed stay fixed.

## Companion model

The [sum-of-sinusoids example](mobile_channel.m) compares a coherent sequence of fades against independent channel redraws. Run **mobile_channel(true)** to inspect the spatial correlation.

[Research internships](../../internships/) · [Engineering examples](../README.md)

[TikZ source](../../assets/illustrations/drawings/doppler.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
