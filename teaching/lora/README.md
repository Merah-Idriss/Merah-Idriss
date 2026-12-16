# From Information Theory to IoT Networks

<p align="center"><img src="../../assets/illustrations/rendered/iot-card.png" width="520" alt="A gateway collects readings from industrial sensors at different distances."></p>

A gateway may hear each sensor on its own and still miss readings when several devices transmit at once. In these CentraleSupélec sessions, students calculate radio coverage, model contention and size a network for an industrial site.

## Tutorial and lab slides

| Session | What students calculate | English | Français |
| --- | --- | --- | --- |
| **TD1** · Dimensioning a LoRa network | Link budget, spreading factors, airtime and collisions | [30 slides](td1-lora-en.pdf) | [30 diapositives](td1-lora-fr.pdf) |
| **TD2** · Dimensioning an NB-IoT network | Slotted access, retries and waiting time for a data channel | [28 slides](td2-nbiot-en.pdf) | [28 diapositives](td2-nbiot-fr.pdf) |
| **TP** · Industrial LoRa in MATLAB | Gateway placement, sensor assignments and duty cycle at Flins and Valladolid | [36 slides](tp-lora-en.pdf) | [36 diapositives](tp-lora-fr.pdf) |

## TD1 · Why does the collision window span two packet durations?

![A two-airtime collision interval and the predicted probability of delivery.](../../assets/illustrations/rendered/aloha.png)

Let $s$ be the spreading factor, $B$ the bandwidth, $T_s$ the full packet airtime and $p_s$ the fraction of all devices assigned to that factor. The LoRa symbol duration is $2^s/B$. For $N$ devices, mean reporting interval $T$ and $C$ channels, the offered load per channel is

$$
G_s=\frac{N p_s T_s}{CT},\qquad
P_{\rm delivery}=\sum_s p_s e^{-2G_s}.
$$

Under pure ALOHA, another equal-duration packet can start up to one airtime before or after this packet’s start and overlap it. The probability of no Poisson starts in that interval gives $e^{-2G_s}$. Devices outside coverage never enter any group, so $\sum_s p_s$ may be below one.

## TD2 · What changes when access is slotted?

In the tutorial’s NB-IoT model, requests start on slot boundaries. If the number of attempts in a slot is Poisson with mean $x$, the slot carries a successful request exactly when one device transmits.

$$
S(x)=\Pr\{K=1\}=xe^{-x},\qquad S'(x)=(1-x)e^{-x}.
$$

The maximum is $1/e$ successful requests per slot at $x=1$. A successful request still needs a free data channel. The second part of the tutorial uses an $M/M/c$ queue to calculate that wait.

## TP · Can one gateway serve a factory?

At Flins and Valladolid, the lab compares gateway locations and spreading-factor assignments. A quick check is to double the sensor reporting rate $\lambda$ while keeping the assignments, packet lengths and channel count fixed. Under the pure ALOHA model, the load of each group doubles, so its success probability becomes

$$
P_s(2\lambda)=e^{-4G_s(\lambda)}=\bigl[P_s(\lambda)\bigr]^2.
$$

A group with 95% delivery would fall to 90.25%. In the lab, students check the worst group, retry stability and the gateway’s downlink duty cycle before choosing a deployment.

## Supplementary materials

[French LoRa workbook](lora-workbook-fr.pdf) · [Standalone MATLAB example](aloha_lab.m)

Run the example from the repository root.

~~~matlab
cd teaching/lora
out = aloha_lab(true);
~~~

The example places synthetic devices in a disk. With its illustrative receiver sensitivities, only about 65.4% are in range even at zero load. The example isolates pure ALOHA and omits capture, inter-SF interference, acknowledgements, duty-cycle limits and retries. The industrial case studies are in the TP slides.

[Cover illustration](../../assets/illustrations/drawings/iot-card.tex) · [Diagram source](../../assets/illustrations/drawings/aloha.tex) · [All teaching materials](../) · [Portfolio](../../)
