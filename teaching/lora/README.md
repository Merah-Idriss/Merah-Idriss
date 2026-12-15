# From information theory to IoT networks

LoRa connects physical coverage (link budget, spreading factor and airtime) to MAC performance (random channel access and collision probability).

- [Teaching workbook (French)](lora-workbook-fr.pdf)
- [Standalone MATLAB ALOHA example](aloha_lab.m)

```matlab
cd teaching/lora
out = aloha_lab(true);
```

The example uses a synthetic disk, illustrative sensitivities and the classical pure ALOHA success law. It omits capture, inter-SF interference, acknowledgements, duty-cycle policing and retransmissions. It is a teaching model, not a LoRaWAN network capacity prediction.
