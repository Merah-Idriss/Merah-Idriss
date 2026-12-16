# La corde vibrante | Cours de Physique 4

![First two standing wave modes of a string with fixed endpoints.](../../assets/illustrations/rendered/string.png)

**Author:** Idriss Merah. French-language educational book for second-year CP-ST engineering preparatory students, written while studying electronics at École Nationale Polytechnique d'Alger. EasyCPST.

[Read the 39-page book (PDF)](la-corde-vibrante.pdf)

The book develops the one-dimensional wave equation, progressive and standing waves, characteristic impedance, energy and power, free and forced oscillations, reflection, transmission and impedance transformation. It provides a useful conceptual bridge from mechanical waves to transmission-line and communication-system reasoning.

## Why fixed ends select discrete frequencies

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

[TikZ source](../../assets/illustrations/drawings/string.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
