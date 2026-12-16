# Waves on a String · La corde vibrante

<p align="center"><img src="../../assets/illustrations/rendered/waves-card.png" width="520" alt="An open book beneath the third standing mode of a string with four fixed nodes."></p>

**Idriss Merah** · Cours de Physique 4 · EasyCPST · 39 pages

[Read *La corde vibrante* in French (PDF)](la-corde-vibrante.pdf)

I wrote this book for second-year CP-ST preparatory students while studying electronics at École Nationale Polytechnique d’Alger. It starts with a short element of string under tension and follows the wave it carries through reflections, transmission and resonance.

The cover illustration shows the third mode. Two interior points stay still while the three sections between nodes oscillate. The same boundary conditions explain the lower modes below.

## Why fixed ends select discrete frequencies

![First two standing wave modes of a string with fixed endpoints.](../../assets/illustrations/rendered/string.png)

For small transverse displacement $y(x,t)$, constant tension $\mathcal T$ and linear mass density $\mu$, force balance on a short element gives

$$
\mu\frac{\partial^2 y}{\partial t^2}=\mathcal T\frac{\partial^2 y}{\partial x^2},
\qquad c=\sqrt{\mathcal T/\mu}.
$$

The conditions $y(0,t)=y(L,t)=0$ restrict the wavenumber to $k_n=n\pi/L$. The first two modes are shown above at opposite phases. The second has a permanent node halfway along the string.

$$
y_n(x,t)=A_n\sin(n\pi x/L)\cos(2\pi f_n t+\phi_n),
\qquad f_n=\frac{n}{2L}\sqrt{\frac{\mathcal T}{\mu}}.
$$

Doubling the length halves the pitch. Quadrupling the tension doubles it. Both conclusions follow from the same boundary-value problem.

The portfolio edition updates the author's old student-email contact in the preamble to point to GitHub. The original attribution and educational content are retained. The historical cover and dedication remain part of the work.

[Cover illustration](../../assets/illustrations/drawings/waves-card.tex) · [Diagram source](../../assets/illustrations/drawings/string.tex) · [All teaching materials](../) · [Portfolio](../../)
