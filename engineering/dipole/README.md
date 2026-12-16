# Current on a centre-fed dipole

[Code](wire_current.m) · [Slides](docs/method-of-moments-presentation.pdf) · [Poster](docs/dipole-poster.pdf)

**Sorbonne Université · Antennas and propagation**

![Feed, wire basis functions and normalized current for the 25-unknown model.](../../assets/illustrations/rendered/dipole.png)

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

## How the feed excites the other segments

Approximate the axial current by $I(z)\approx\sum_{n=1}^{N} I_n f_n(z)$ on $N$ interior nodes. The two endpoints carry zero current. For wire length $\ell$ and an odd number of unknowns, $d=\ell/(N+1)$ and the feed index is $m_0=(N+1)/2$.

Let $K_d(z)$ denote the three-term combination of Green functions above. Translating one test interval relative to one source gives the interaction coefficient

$$
Z_{mn}=\frac1{4\pi}\int_{-d/2}^{d/2} K_d((m-n)d+u)\,du,
\qquad Z\mathbf I=\mathbf e_{m_0}.
$$

Every entry depends only on the separation. The kernel is even, so $Z=Z^\top$ although $Z$ is generally complex. The [midpoint solver](wire_current.m) computes just the first column and constructs the remaining diagonals.

At 25 unknowns the unit-feed residual $\|Z\mathbf I-\mathbf e_{m_0}\|_2$ is about $9.3\times10^{-15}$. Increasing the quadrature order from 100 to 200 changes the normalized current by $1.1\times10^{-6}$ in the infinity norm. The first number checks the linear solve. The second isolates integration error at a fixed mesh size.

## Companion model

Run **dipole_mom(25,true)** for the [original reduced-kernel example](dipole_mom.m) in metres. The new implementation isolates the quadrature order as a separate input.

## Original project presentation

[Method of Moments — November 5, 2023 (20-page PDF)](docs/method-of-moments-presentation.pdf). Includes wire-antenna modeling, basis-function choices and comparison with NEC.

[TikZ source](../../assets/illustrations/drawings/dipole.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
