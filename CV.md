# Idriss Merah

**PhD student · Radio Access R&D Engineer (PHY/MAC)** · Île-de-France, France

[**CV in English (PDF, 2 pages)**](Idriss-Merah-CV.pdf) · [**Portfolio**](https://merah-idriss.github.io/Merah-Idriss/) · [LinkedIn](https://www.linkedin.com/in/idriss-merah-138284202/) · [ORCID](https://orcid.org/0009-0009-4468-1497) · [HAL](https://hal.science/search/index?q=idriss+merah) · [GitHub](https://github.com/Merah-Idriss)

I study how traffic and radio conditions jointly determine the energy consumption of mobile networks. My work combines wireless channel models, signal processing and queueing theory to design 6G networks that maintain coverage and throughput as demand changes.

## Research and engineering

**Orange Innovation and L2S, CentraleSupélec** · CIFRE doctoral researcher · January 2025–present

I work with Michel Kieffer and Salah-Eddine Elayoubi at Université Paris-Saclay through the Orange-funded [Sustainable 6G Chair](https://www.centralesupelec.fr/chaire-6g-durable). I also contribute to [INTENTION-6G](https://www.ericsson.com/fr/press-releases/3/2026/intention-6g), led by Ericsson France with Orange, CentraleSupélec and BubbleRAN.

- Developed a [PHY–MAC model](research/mu-mimo/) linking channel conditions and user scheduling to file transfer times, base station activity and inter-cell interference.
- Built Orange’s [Network Design to Impact simulator](research/ran-pruning/) in MATLAB to compare site decommissioning and sleep modes. The public examples use synthetic traffic.
- Optimised MU-MIMO array size and user grouping for energy efficiency. In [Split to Assist](research/split-to-assist/), I studied how sharing traffic between two transmission points changes cell-edge throughput.
- Investigate how video bitrate caps affect network energy consumption and perceptual quality.
- Named inventor on two patents approved by Orange, covering MU-MIMO scheduling and radio resource allocation under carbon budgets.

**Orange Innovation, Châtillon** · 5G PHY research intern · March–August 2024

Built a [spatially consistent 5G channel simulator](internships/spatial-consistency/) based on 3GPP TR 38.901. Tracked delays, arrival angles and Doppler shifts along a moving user’s path and studied the effect on transmission rank, SINR, coverage and throughput.

**Institut Langevin, Paris** · Signal processing research intern · October 2023–January 2024

Simulated metamaterial antennas in CST Studio Suite and used their frequency-dependent radiation patterns to [estimate directions of arrival](internships/langevin/) for multiple sources. [Slides](internships/langevin/docs/langevin-slides.pdf) · [Research poster](internships/langevin/docs/angular-localization-poster.pdf)

**École Nationale Polytechnique d’Alger** · Final-year research intern · January–June 2023

With Ahmed-Zakaria Ghecham, I implemented online independent vector analysis and adaptive whitening for [blind speech separation](internships/blind-speech-separation/). We evaluated the algorithms on simulated mixtures and recordings from a UMA-16 v2 microphone array. [Defense slides](internships/blind-speech-separation/docs/engineering-degree-defense.pdf) · [Listen online](https://merah-idriss.github.io/Merah-Idriss/#work-bss) · [HAL preprint](https://hal.science/hal-05911921v1) · [PDF](internships/blind-speech-separation/docs/adaptive-whitening-preprint.pdf)

**Centre de Développement des Technologies Avancées, Algiers** · R&D intern · July–September 2022

Developed a one-dimensional convolutional neural network for fall detection from inertial measurements and deployed it on an Arduino Nano 33 BLE Sense with TensorFlow Lite.

## Education

- **CentraleSupélec, Université Paris-Saclay** · PhD in Wireless Communications, expected in 2027. *MAC–PHY Layer Design & Optimisation for Environmentally Sustainable, Energy-Efficient 6G Networks*.
- **Sorbonne Université** · Master 2, WaveWiCom, 2024. Ranked **3rd of 32**, average 16/20. [MIMO project](engineering/mimo-link/) · [ESPRIT](engineering/esprit/)
- **École Nationale Polytechnique d’Alger** · State Engineer’s and Master’s degrees in Electronics, Signals and Telecommunications, 2023. Ranked **6th of 28**. Placed **3rd of 1,961** in Algeria’s national engineering school entrance examination.

## Teaching and supervision

At **CentraleSupélec**, I give lectures and lead tutorials and practical labs in *Digital Communications* and *From Information Theory to IoT Networks*. Topics range from QAM and OFDM receivers to LoRa link budgets and ALOHA access.

| Course | Tutorials | MATLAB lab |
| --- | --- | --- |
| [Digital Communications](teaching/digital-communications/) | [Transmission](teaching/digital-communications/td1-transmission-en.pdf) · [Equalisation (FR)](teaching/digital-communications/td2-equalization-fr.pdf) · [OFDM (FR)](teaching/digital-communications/td3-ofdm-fr.pdf) | [Matched filtering](teaching/digital-communications/matched_filter_lab.m) |
| [From Information Theory to IoT Networks](teaching/lora/) | [LoRa](teaching/lora/td1-lora-en.pdf) · [NB-IoT](teaching/lora/td2-nbiot-en.pdf) | [Industrial LoRa network dimensioning](teaching/lora/tp-lora-en.pdf) |

I wrote [*La corde vibrante* (Waves on a String)](teaching/physics/la-corde-vibrante.pdf) in French for second-year CP-ST students.

From February 2027, I will supervise an Orange research internship on how MU-MIMO, multiband operation and multi-TRP cooperation can maintain coverage and cell-edge throughput after site decommissioning.

## Research papers

| Venue or status | Paper |
| --- | --- |
| IEEE GLOBECOM 2026 · Presented | [A Unified PHY–MAC Queuing Theoretical Framework for MU-MIMO Optimization](https://hal.science/hal-05911868v1) |
| IEEE ICC 2026 · Presented | [Towards Network Design-to-Impact: RAN Pruning for Sustainability](https://hal.science/hal-05646634v1) |
| IEEE ICC 2027 · Under review | [Split to Assist: A Cross Layer Model for Inter-Cell Transmission Points in Massive MIMO Networks](https://hal.science/hal-05911906v1) |
| IEEE Transactions on Wireless Communications · Under review | [A Cross-Layer RAN Pruning Methodology for Sustainability](research/ran-pruning/journal/) |
| HAL preprint · Blind speech separation | [Adaptive Whitening for Online Independent Vector Analysis in Blind Speech Separation Scenarios](https://hal.science/hal-05911921v1) |

[HAL publications](https://hal.science/search/index?q=idriss+merah) · [Papers, slides and posters](documents/) · [BibTeX](research/publications.bib)

## Technical skills and languages

- **Digital communications** · QAM, OFDM, beamforming, spatial multiplexing, MIMO precoding, matched filtering, ZF and L-MMSE receivers.
- **Modelling** · Signal processing, stochastic geometry, queueing theory, Markov chains and constrained optimisation.
- **Programming and simulation** · MATLAB, Python, C/C++, CST Studio Suite, TensorFlow Lite and LaTeX.
- **Languages** · Arabic (native), French (C1, DALF) and English (C1, IELTS).
- **Outreach** · Communications lead at ENP’s Vision and Innovation Club for three years. Taught mathematics and physics at École Trois Quarts and PrepUp.

[Teaching materials](teaching/) · [Engineering projects](engineering/) · [Back to profile](README.md)
