# Blind Speech Separation (BSS)

**Idriss Merah and Ahmed-Zakaria Ghecham** · École Nationale Polytechnique, Algiers · Engineering degree project defended on 26 June 2023

## Defense slides and listening test

[![For sound in the slides, open the downloaded PDF in Adobe Acrobat Reader on your computer and select a waveform on page 26.](docs/reader.svg)](https://raw.githubusercontent.com/Merah-Idriss/Merah-Idriss/main/internships/blind-speech-separation/docs/engineering-degree-defense.pdf)

**[Download the audio PDF](https://raw.githubusercontent.com/Merah-Idriss/Merah-Idriss/main/internships/blind-speech-separation/docs/engineering-degree-defense.pdf)** · [Preview on GitHub](docs/engineering-degree-defense.pdf)

If your PDF viewer does not play audio, use the browser player below.

[![Open the audio player to compare the recording with the separated voices of Thiziri and Idriss.](docs/listen.svg)](https://merah-idriss.github.io/Merah-Idriss/#work-bss)

**[Open the synchronized player](https://merah-idriss.github.io/Merah-Idriss/#work-bss)** · [Mixture](https://merah-idriss.github.io/Merah-Idriss/audio/mixture.mp3) · [Thiziri](https://merah-idriss.github.io/Merah-Idriss/audio/thiziri.mp3) · [Idriss](https://merah-idriss.github.io/Merah-Idriss/audio/idriss.mp3)

Start with the mixture and listen for a moment when the speakers overlap. Switch tracks at the same instant. Listen for the other voice leaking through, especially during pauses. The separated tracks are estimates from the classroom recording.

[Preprint (PDF)](docs/adaptive-whitening-preprint.pdf) · [HAL record](https://hal.science/hal-05911921v1)

## How the separation works

![Microphone channels pass through a time-frequency transform, adaptive whitening and independent vector analysis.](../../assets/illustrations/rendered/bss.png)

Each microphone records the voices and their echoes in a slightly different mixture. With $M$ microphones and $K\le M$ sources, adaptive whitening reduces the observation to a $K$-dimensional signal subspace. Online independent vector analysis (IVA) then uses the dependence between frequency bins of the same speaker to keep that speaker’s contributions together.

At frequency $f$ and frame $t$, each microphone hears a different mixture of the same sources. Write $\mathbf x_{ft}=A_f\mathbf s_{ft}+\mathbf n_{ft}$ with $A_f\in\mathbb C^{M\times K}$. After subtracting a running mean, the online algorithm updates the covariance of the centered vector $\widetilde{\mathbf x}$,

$$
R_{ft}=\alpha R_{f,t-1}+(1-\alpha)\widetilde{\mathbf x}_{ft}\widetilde{\mathbf x}_{ft}^{H}.
$$

Keep the $K$ dominant eigenvectors in $U_K$ and their positive eigenvalues in $\Lambda_K$. A unitary matrix $V$ aligns the basis with the preceding frame. Away from the numerical eigenvalue floor,

$$
Q_{ft}=V^H\Lambda_K^{-1/2}U_K^H,\qquad
Q_{ft} R_{ft} Q_{ft}^H=I_K,\qquad
\mathbf y_{ft}=W_{ft}Q_{ft}\widetilde{\mathbf x}_{ft}.
$$

The demixer $W_{ft}\in\mathbb C^{K\times K}$ acts on the whitened components. To keep the same speaker together across frequencies, IVA groups the output bins in a shared norm. Define

$$
r_{it}=\sqrt{\epsilon+\sum_f |y_{ift}|^2},\qquad
g_{ift}=y_{ift}/r_{it},\qquad
D_{ft}=\mathbf g_{ft}\mathbf y_{ft}^H.
$$

Before step limiting and row normalization, the natural-gradient update is

$$
\Delta W_{ft}=\eta_{ft}\,[\operatorname{diag}(\operatorname{diag}D_{ft})-D_{ft}]\,W_{ft}.
$$

The diagonal cancels, leaving the cross-component terms. The final projection expresses each separated signal at the chosen reference microphone.

## From the microphone array to the preprint

The [defense](docs/engineering-degree-defense.pdf) describes the UMA-16 v2 setup and the MATLAB implementation. In the [preprint](docs/adaptive-whitening-preprint.pdf), we compare conventional natural-gradient IVA with adaptive whitening on simulated reverberant mixtures. The simulation provides reference sources, so we can measure how much interference remains in each estimate.

At a fixed microphone count, comparing the two processing chains isolates the effect of whitening. Changing the number of sensors also changes the spatial information available to the estimator. Those effects should be distinguished when interpreting the reported signal-to-interference ratios.

**Supervisors** · Prof. Adel Belouchrani and Dr. Soufiane Tebache, LDCCP

[Research internships](../) · [Portfolio](../../)

[TikZ source](../../assets/illustrations/drawings/bss.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
