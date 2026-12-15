# MIMO wireless communications | Sorbonne Université

End-to-end simulation of a digital wireless link with QAM, transmit/receive root-raised-cosine filtering, block fading, pilot-based least-squares estimation and linear receivers. Compare SISO, Alamouti space-time coding and 2×2 spatial multiplexing. Energy is normalized across transmit antennas.

```matlab
cd engineering/mimo-link
run_tests
cfg = mimo_config('quick');
out = run_study(cfg);
plot_ber(out);
inspect_frame();
```

`+chain/` implements the physical waveform; `+mimo/` implements channel propagation, mapping and detection. Tests cover Gray labels, waveform alignment, noiseless bit recovery, pilot MSE and independent BER references. This is a reconstructed and modularized version of earlier lab work. Finite pulse length and imperfect CSI affect comparisons. The tests are provided but have not been executed in MATLAB here.
