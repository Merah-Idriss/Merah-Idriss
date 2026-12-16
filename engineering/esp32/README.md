# ESP32 remote-controlled robot

[Original Arduino sketch](../../remote%20controlled%20robot%20using%20ESP32%20and%20Dabble) · [Engineering projects](../)

The Dabble gamepad selects remote control with Start, autonomous navigation with Select and line following with Triangle. The two motors control translation and turning. The diagram separates mode selection from the wheel commands.

![Dabble, ultrasonic and line sensors feed the ESP32 mode selector and a two-wheel drive.](../../assets/illustrations/rendered/robot.png)

## From a pulse width to a distance

The ultrasonic sensor times an echo. The signal travels to the obstacle and back, so the distance in centimetres for a duration in microseconds is

$$
d=\frac{c_{\rm sound}\Delta t}{2},\qquad
c_{\rm sound}=0.034\ \mathrm{cm}/\mu\mathrm{s}.
$$

A 1,000 microsecond echo corresponds to 17 cm. The original sketch uses this conversion for the left, right and forward measurements.

## How wheel speed changes heading

For wheel speeds $v_L,v_R$ in metres per second and wheel separation $b$, the ideal differential-drive model gives

$$
v=\frac{v_R+v_L}{2},\qquad \omega=\frac{v_R-v_L}{b}.
$$

Equal wheel speeds give a straight path. Opposite speeds of equal magnitude give a turn about the axle midpoint. The sketch commands PWM duty settings. Converting those to actual wheel speeds requires motor calibration.

The sketch uses DabbleESP32 and analogWrite. Hardware timing and motor response have not been verified here.

[TikZ source](../../assets/illustrations/drawings/robot.tex)
