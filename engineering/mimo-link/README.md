# MIMO Wireless Communications

![Two transmit antennas, four fading coefficients and two receive antennas](figures/cover.png)

**Idriss Merah · Sorbonne Université · Digital communications**

What is the best use of two transmit antennas at a fixed data rate? This MATLAB project compares **Alamouti space–time block coding** with **two-stream spatial multiplexing**. Both schemes use the same end-to-end single-carrier chain, down to the pulse-shaped samples, pilots and matched filters.

The MIMO layer was reconstructed from the surviving digital communications labs. The [implementation notes](docs/MODEL.md) explain which parts came from the labs, what changed and how the model was checked.

[Receiver model](docs/MODEL.md) · [Simulated error counts](reference/ber.csv) · [Validation](docs/VALIDATION.md)

## Run in MATLAB or GNU Octave

Open **engineering/mimo-link** as the current folder. The simulation uses base MATLAB operations and requires no Communications Toolbox. The reference run used GNU Octave 9.4.0. Keep the package folders named **+chain** and **+mimo**.

~~~matlab
run_tests
main
~~~

The quick run opens BER curves, transmit waveforms and receiver constellations. Its output goes to **results/local/**. The variable **trace** contains the bits, complex waveform samples, pilot matrix, true and estimated channels, equalized symbols and detected bits for one frame.

To rerun the full experiment without a graphics window, use

~~~matlab
cfg = mimo_config('study');
out = run_study(cfg);
write_results(out);
~~~

Use **plot_ber(out)** to display the new results. The [reference CSV](reference/ber.csv) lists errors and frame counts for each receiver.

## What changes at the same payload rate?

A pair of 16-QAM symbols carries eight bits. Alamouti sends that pair over two time slots. Spatial multiplexing sends two independent QPSK symbols per slot, also delivering eight bits in two slots. Both methods share one unit of average energy between their transmit antennas.

![Bit error rate for three two-by-two receivers in Rayleigh and Rician fading](figures/ber_comparison.png)

At **15 dB** the measured bit error rates were

| Scheme | TX × RX | Payload bits per slot | Rayleigh | Rician, K = 6 dB |
| --- | --- | ---: | ---: | ---: |
| SISO, 16-QAM | 1 × 1 | 4 | 5.581% | 2.426% |
| Alamouti, 16-QAM | 2 × 1 | 4 | 3.173% | 1.603% |
| **Alamouti, 16-QAM** | **2 × 2** | **4** | **0.439%** | **0.143%** |
| Spatial multiplexing, QPSK, ZF | 2 × 2 | 4 | 3.455% | 7.729% |
| Spatial multiplexing, QPSK, MMSE | 2 × 2 | 4 | 2.355% | 4.425% |
| Spatial multiplexing, 16-QAM, ZF | 2 × 2 | 8 | 10.059% | 17.660% |
| Spatial multiplexing, 16-QAM, MMSE | 2 × 2 | 8 | 8.712% | 14.379% |

In this Rician model, a single plane wave creates a rank-one line-of-sight component. The direct path reduces deep fades for Alamouti combining. It can also make the two streams harder to separate. MMSE limits noise amplification compared with ZF. Different antenna geometries can change these results.

Each channel uses 12,000 independent frames. The last two rows double the payload rate at the same total energy per slot. Ten pilot slots and 96 data slots give 3.62 or 7.25 payload bits per slot including pilot overhead. At 24 dB, Rician Alamouti had zero observed errors in 4,608,000 bits. That point is omitted on the logarithmic plot. Four errors at 21 dB make the tail estimate uncertain.

## Follow one frame through the receiver

Run **inspect_frame(true)** to display the waveform and the three constellations.

The first receive antenna sees a mixture of two streams. The two right panels show stream 1 after equalization using both antennas. Orange circles mark ideal 16-QAM points. All panels use one frame at 20 dB, with 1,000 payload slots and a 6 dB Rician factor. The receiver estimates the channel from ten pilots.

~~~matlab
t = inspect_frame(false);
disp(t.H)
disp(t.Hhat)
disp(t.ber)       % ZF and MMSE, both streams combined
~~~

## Try a different experiment

~~~matlab
cfg = mimo_config('quick');
cfg.channels = {'Rician'};
cfg.KdB = 10;
cfg.pilots = 20;
cfg.snrDb = 0:3:21;
withPilots = run_study(cfg);
cfg.csi = 'perfect';
knownChannel = run_study(cfg);
disp([cfg.snrDb(:), withPilots.ber(:,5), knownChannel.ber(:,5)])
~~~

This compares QPSK MMSE with estimated and perfect channel knowledge using the same frames, pilots and noise. The configuration also offers a **lab** profile with the original 1,000 data slots and a single 20 dB point.

| Location | Role |
| --- | --- |
| [Original chain adapted to MATLAB functions](+chain) | QAM, RC/RRC design, waveform filters, Rayleigh and Rician fading |
| [MIMO layer](+mimo) | Antenna mapping, pilots, channel mixing, LS estimation, combining and detection |
| [Study driver](run_study.m) | Paired Monte Carlo sweeps, BER, FER and estimation error |
| [Tests](tests) | Waveform, receiver and analytical checks |
| [Figures](figures) | Editable TikZ and PGFPlots sources with PNG exports |
| [Reference run](reference) | CSV and exact plotting inputs |
