# From information theory to IoT networks

LoRa connects physical coverage (link budget, spreading factor and airtime) to MAC performance (random channel access and collision probability).

- [Teaching workbook (French)](lora-workbook-fr.pdf)
- [Standalone MATLAB ALOHA example](aloha_lab.m)

```matlab
cd teaching/lora
out = aloha_lab(true);
```

![A two-airtime collision interval and the predicted probability of delivery.](../../assets/illustrations/rendered/aloha.png)

The example uses a synthetic disk, illustrative sensitivities and the classical pure ALOHA success law. It omits capture, inter-SF interference, acknowledgements, duty-cycle policing and retransmissions. It is a teaching model, not a LoRaWAN network capacity prediction.

## From airtime to delivery probability

Let $s$ be the spreading factor, $B$ the bandwidth, $T_s$ the full packet airtime and $p_s$ the fraction of all devices assigned to that factor. The LoRa symbol duration is $2^s/B$. For $N$ devices, mean reporting interval $T$ and $C$ channels, the offered load per channel is

$$
G_s=\frac{N p_s T_s}{CT},\qquad
P_{\rm delivery}=\sum_s p_s e^{-2G_s}.
$$

Under pure ALOHA, another equal-duration packet can start up to one airtime before or after this packet’s start and overlap it. The probability of no Poisson starts in that interval gives $e^{-2G_s}$. Devices outside coverage never enter any group, so $\sum_s p_s$ may be below one. In [the example](aloha_lab.m) this explains the zero-load intercept of about 65.4%.

[TikZ source](../../assets/illustrations/drawings/aloha.tex) · [Illustrations](../../assets/illustrations/) · [Portfolio](../../)
