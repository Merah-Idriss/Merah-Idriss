# Current on a centre-fed dipole

**Sorbonne Université · Antennas and propagation**

![Current magnitude along the antenna and its centre feed](../../assets/antennas.svg)

The feed excites a current along the entire wire. The method of moments turns the integral equation into a linear system whose unknowns are the current coefficients. A uniform mesh makes the interaction between two interior elements depend only on their separation.

~~~matlab
wire_current();
coarse = wire_current(25,100);
fine = wire_current(25,200);
disp(norm(coarse.current-fine.current,Inf))
~~~

[The solver](wire_current.m) uses a thin wire of length $0.47\lambda$ and radius $0.005\lambda$. For segment spacing $d$ and wavenumber $k$, it integrates a combination of shifted Green functions over each test segment,

$$
G(z+d)+G(z-d)-2\cos(kd)G(z), \qquad
G(z)=\frac{e^{-jk\sqrt{z^2+a^2}}}{\sqrt{z^2+a^2}} .
$$

The code builds a complex symmetric Toeplitz matrix and solves for a central excitation. The plot is normalized to the feed current. This experiment evaluates the shape of the current distribution. It does not calibrate input impedance. Doubling the integration order tests quadrature accuracy at fixed mesh size.

## Companion model

Run **dipole_mom(25,true)** for the [original reduced-kernel example](dipole_mom.m) in metres. The new implementation isolates the quadrature order as a separate input.

[All projects](../README.md)

## Original project presentation

[Method of Moments — November 5, 2023 (20-page PDF)](docs/method-of-moments-presentation.pdf). Includes wire-antenna modeling, basis-function choices and comparison with NEC.
