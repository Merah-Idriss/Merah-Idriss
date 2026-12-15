# Digital communications

Teaching at CentraleSupélec: modulation, link dimensioning and waveform-level simulation.

| Material | Language |
|---|---|
| [TD1 — transmission tutorial](td1-transmission-fr.pdf) | French |
| [TD1 — transmission tutorial](td1-transmission-en.pdf) | English |
| [TD1 — illustrated notes](td1-notes-fr.pdf) | French |
| [TD2 — detailed correction](td2-equalization-fr.pdf) | French |
| [TD3 — detailed correction](td3-ofdm-fr.pdf) | French |
| [OFDM — instructor guide](ofdm-instructor-fr.pdf) | French |

A separate runnable matched-filter example demonstrates how the sampling instant influences error-vector magnitude, even without additive noise. From MATLAB:

```matlab
cd teaching/digital-communications
out = matched_filter_lab(true);
```

The example reuses the portfolio's reconstructed MIMO-link helper functions. It is not the original classroom lab archive.
