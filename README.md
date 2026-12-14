# Electrical Conductivity Regulation Using a PI Controller

**Author:** Magaly Luna  
**Course:** ECEN 4138 – Control Systems Analysis  
**Instructor:** Dr. Talles Santos  
**Fall 2026**
https://github.com/magalyluna2905/Conductivity-Controller-Project/upload 
## 1. Introduction

The motivation behind this project came from my interest in biomedical engineering and automated insulin delivery systems. The objective was to develop a controller capable of decreasing the electrical conductivity of a saltwater solution by introducing water with a lower conductivity.

This was inspired by the general principle of automated insulin delivery, where a measured variable is regulated through controlled fluid delivery, and excessive actuation can have undesirable consequences.

The project involved developing a homemade conductivity probe, calibrating its measurements, implementing proportional (P) and proportional-integral (PI) controllers, and evaluating the controller using MATLAB.

Due to instability in the conductivity measurements, the final controller was tested using a potentiometer to simulate changes in probe resistance while maintaining physical pump actuation.

## 2. Hardware and System Design

### Hardware Components

| Component | Purpose |
|---|---|
| Arduino UNO R4 | Data acquisition and control |
| TB6612FNG motor driver | Pump actuation |
| 12 V DC water pump | Fluid delivery |
| Apera Instruments EC20 | Reference conductivity measurements |
| Homemade two-electrode probe | Conductivity sensing |
| 10 kΩ potentiometer | Simulated probe resistance |
| Reference resistor | Voltage-divider circuit |
| Water containers and tubing | Dilution system |
| External power supply | Motor power |

<img width="512" height="384" alt="image" src="https://github.com/user-attachments/assets/e191d6e1-9912-4d53-9098-5449c99633ec" />

### Figure 1: Experimental Setup

### System Operation

The original system was designed to measure the conductivity of the target solution and automatically adjust the pump.

```text
                  Reference
                   700 uS/cm
                       |
                       v
Conductivity ----> [ Error ] ----> [ PI Controller ]
     ^                                    |
     |                                    v
[ Conductivity ]                    [ Motor Driver ]
[    Probe     ]                          |
     ^                                    v
     |                              [ Water Pump ]
     |                                    |
[ Target Container ] <--------------------+
                                     Low-conductivity
                                           water
```

*Figure 2. Intended closed-loop control system.*

### Container Selection

A larger target container was selected to allow conductivity to change more gradually during pump operation.

### Pump Control Using PWM

The pump was controlled using pulse-width modulation (PWM) through the TB6612FNG motor driver. The Arduino generated the control signal, while an external power supply provided motor power.

PWM varies the proportion of time during which the voltage applied to the motor is active.

```text
Low Duty Cycle:

    +--+        +--+        +--+
____|  |________|  |________|  |____


High Duty Cycle:

    +--------+  +--------+  +--------+
____|        |__|        |__|        |__
```

With an 8-bit PWM resolution:

```text
Duty Cycle (%) = (PWM / 255) * 100
```

PWM was selected instead of simple ON/OFF control because it allows the controller to vary the electrical input to the pump according to the conductivity error [6].

The active PWM range was limited to 10–70, with zero representing shutdown. The relationship between PWM and actual flow rate was not independently characterized.

### Hardware Connections

```text
              10 kΩ Potentiometer
            R           \
  5V -----/\/\/\ ---- /\/\/----- GND
                   ^
                   |
                   A0

  Arduino UNO R4          TB6612FNG
  +-------------+        +-------------+
  |          D5 |------->| PWMA        |
  |          D7 |------->| AIN1        |
  |          D8 |------->| AIN2        |
  |          D9 |------->| STBY        |
  |          5V |------->| VCC         |
  |         GND |--------| GND         |
  +-------------+        |             |
                         | VM          |<--- Motor Supply (+)
                         | GND         |<--- Motor Supply (-)
                         |             |
                         | AO1     AO2 |
                         +--|-------|--+
                            |       |
                         +------------+
                         | Water Pump |
                         +------------+
```

*Figure 3. Final experimental wiring diagram. All grounds are connected together.*

The pump supply and motor driver current ratings must be verified before reproducing the circuit.

## 3. Conductivity Measurement and Calibration

### Homemade Conductivity Probe

Electrical conductivity depends on the presence of dissolved ions in a solution. For a fixed electrode geometry, increasing conductivity generally decreases electrical resistance.

I developed a homemade two-electrode probe connected to a voltage-divider circuit. Similar low-cost measurement systems have been investigated using Arduino and handmade conductivity cells [1].

<img width="384" height="512" alt="image" src="https://github.com/user-attachments/assets/7bea334c-19b5-4957-bd88-6908c960f230" />


### Figure 4: Close-up picture of the homemade conductivity probe made with a solid hot glue stick and two jumper cables as electrodes, spaced 1cm apart.

The original measurement circuit consisted of a known reference resistor and the unknown resistance of the solution.

```text
Arduino 5V
Excitation
    |
    |
  [ Rref ]
    |
    +----------------> Arduino A0
    |                  Measured voltage Vs
    |
  Electrode 1
    |
  [ Rprobe ]           Water sample
    |
  Electrode 2
    |
   GND
```

*Figure 5. Original conductivity measurement circuit.*

Using the voltage-divider equation, the probe resistance was calculated as:

```text
R = Rref * Vs / (Vexc - Vs)
```

Where Vs is the measured voltage across the probe and Vexc is the applied voltage.

Resistance was converted into conductance in microsiemens:

```text
G = 1,000,000 / R
```

Conductivity is related to conductance through the cell constant [2]:

```text
C = Kcell * G
```

Since the effective cell constant of the homemade probe was unknown, experimental calibration was necessary to determine the model that the readings would follow.

### Calibration Using the Apera EC20

Several water samples with different salt concentrations were prepared. The Apera EC20 was used to measure conductivity, while the Arduino recorded corresponding resistance measurements from the homemade probe.

All conductivity measurements were expressed in µS/cm.

```text
1 mS/cm = 1000 uS/cm
```

Multiple resistance measurements were collected and processed in MATLAB to develop a linear regression model:

```text
C_estimated = a * G + b
```

The coefficients were calculated using least-squares regression, and the coefficient of determination (R²) was used to evaluate the model [3].

```matlab
R_avg = mean(R_meas,2);
G = 1e6 ./ R_avg;

X = [G, ones(length(G),1)];
theta = X \ Y;

Y_pred = X * theta;

R2 = 1 - sum((Y-Y_pred).^2) / ...
         sum((Y-mean(Y)).^2);
```

The initial calibration resulted in an R² of approximately 0.5787. Additional measurements were collected over a narrower conductivity range to improve the calibration.

The final calibration equation implemented in Arduino was:

```text
C_estimated = 19.320473 * G - 2431.280446
```
<img width="512" height="331" alt="image" src="https://github.com/user-attachments/assets/446b10e6-79da-4f07-afaa-71ac8346ce36" />

### Figure 6: Initial MATLAB calibration graph showing R²
<img width="512" height="306" alt="image" src="https://github.com/user-attachments/assets/9b64125e-4487-42e3-adfe-477abba88e4d" />

### Figure 7: Improved MATLAB calibration graph showing final R²

### Probe Limitations

Developing the conductivity probe was the most challenging part of this project. Resistance measurements fluctuated significantly, even when the probe remained in the same solution.

The Apera EC20 also exhibited fluctuations during some experiments, making it difficult to establish a consistent calibration reference. These observations alone were not sufficient to conclude that the commercial instrument was defective.

Possible sources of instability included:

- Electrode polarization caused by DC excitation.
- Electrode geometry and immersion depth.
- Electrode material and surface conditions.
- Temperature variations.
- Electrical noise and unstable connections.

DC excitation was a concern because ions can accumulate at the electrode surfaces and affect the measured resistance [2].

Although the calibration improved, a higher R² did not guarantee stable or repeatable real-time measurements.

### Transition to a Potentiometer

To continue developing the controller independently of the sensing limitations, I replaced the homemade probe with a 10 kΩ potentiometer.

The potentiometer was mapped to a simulated probe resistance range of approximately 5.32–6.27 kΩ, corresponding to conductivity values between 650 and 1200 µS/cm.

The resistance limits were determined by rearranging the calibration equation:

```text
R = (a * 1,000,000) / (C - b)
```

This allowed me to preserve the original resistance, conductance, and conductivity calculations.

```text
[ Potentiometer ]
        |
        v
[ Arduino ADC ]
        |
        v
[ Simulated Resistance ]
        |
        v
[ Conductance Calculation ]
        |
        v
[ Conductivity Calculation ]
        |
        +----------------------> [ MATLAB ]
        |
        v
[ Error Calculation ]
        |
        v
[ PI Controller ] -------------> [ MATLAB ]
        |
        v
[ PWM Motor Driver ]
        |
        v
[ Physical Water Pump ]
```

*Figure 8. Final experimental implementation.*

The conductivity was now manually simulated rather than measured directly from the water. Consequently, the physical pump did not automatically influence the controller's conductivity input.

## 4. Controller Implementation

### Proportional Controller

The initial implementation was adapted from Dr. Santos's Ping-Pong controller example, which used the Arduino PID_v1 library [4].

I replaced the original measured variable with conductivity and modified the actuator output to control a DC water pump.

Reverse action was selected because increasing the pump command was intended to decrease conductivity.

The error was defined as:

```text
e = C_measured - C_reference
```

The proportional controller was implemented first:

```text
u = Kp * e
```

The initial proportional gain was calculated by relating the maximum desired PWM to the maximum simulated error:

```text
Kp = 70 / (1200 - 700)

Kp = 0.14
```

This allowed me to verify the relationship between conductivity error and pump actuation before introducing integral control.



### Proportional-Integral Controller

I transitioned from the PID library to a direct implementation of the controller equations to better understand the individual proportional and integral contributions [5].

The discrete PI equations were:

```text
P[k] = Kp * e[k]

I[k] = I[k-1] + e[k] * dt

u[k] = P[k] + Ki * I[k]
```

The proportional term responds to the current error, while the integral term accumulates error over time.

| Controller Parameter | Value |
|---|---:|
| Kp | 0.05 |
| Ki | 0.005 |
| Kd | 0 |
| Reference | 700 µS/cm |
| Sampling period | 1 second |
| Minimum active PWM | 10 |
| Maximum PWM | 70 |

These gains were selected experimentally rather than through analytical design using an identified plant model.

```

When conductivity reached or fell below 700 µS/cm, the integral was reset and the pump was deactivated.

A five-minute timeout was also implemented to prevent indefinite pump operation.

```text
       [ Read Potentiometer ]
                 |
                 v
       [ Calculate Conductivity ]
                 |
                 v
       [ Calculate Error ]
                 |
                 v
       Is error greater than 0
       and operation enabled?
             /        \
           YES         NO
            |           |
            v           v
      [ Calculate ]  [ Reset Integral ]
      [ PI Output ]  [ Disable Pump   ]
            |           |
            v           |
      [ Anti-Windup ]   |
            |           |
            v           |
      [ Apply PWM ]     |
            |           |
            +-----+-----+
                  |
                  v
          [ Send to MATLAB ]
                  |
                  v
          Repeat after 1 s
```

*Controller implementation flowchart.*

## 5. MATLAB Implementation

Two main MATLAB scripts were developed throughout the project.

### Calibration Script

The calibration script processed the resistance and conductivity measurements, calculated regression coefficients, and evaluated R².

The resulting calibration equation was implemented in Arduino.

### Real-Time Controller Visualization

The real-time MATLAB script acquired Arduino serial data at 115200 baud and generated four plots:

- Simulated conductivity compared with the reference.
- Theoretical PI PWM compared with Arduino PWM.
- Conductivity error over time.
- Individual proportional and integral contributions.

### Theoretical vs. Arduino Controller Validation

MATLAB reconstructed the expected PI controller output using the recorded conductivity error, sampling interval, controller gains, anti-windup equations, and actuator constraints.

The Arduino line represents the actual PWM command sent to the motor driver, while the theoretical line represents the PWM calculated independently in MATLAB from the recorded input.

```text
          [ Recorded Conductivity ]
                     |
          +----------+----------+
          |                     |
          v                     v
   [ Arduino PI ]        [ MATLAB PI ]
          |                     |
          v                     v
   Actual PWM             Expected PWM
          |                     |
          +----------+----------+
                     |
                     v
             [ Compare Outputs ]
```

When the initial integral state was unknown, MATLAB estimated it using the first Arduino output. Subsequent predictions were calculated using the recorded error. Initialization samples were excluded from the independent error comparison.

The close overlap between the theoretical and Arduino lines indicates agreement between the mathematical PI calculations and the embedded implementation.

This comparison validates the controller algorithm rather than the physical conductivity response or actual pump speed.

## 6. Experimental Results

Three experiments were conducted using different initial simulated conductivity values while maintaining the same controller gains and reference.

### Trial 1 – High Conductivity
<img width="2048" height="1319" alt="image" src="https://github.com/user-attachments/assets/d76dbec1-a90e-449d-9c22-430a7078f068" />

### FIGURE 9: MATLAB Trial 1 plots

The initial conductivity was approximately 1200 µS/cm. The large initial error produced faster integral accumulation and a maximum PWM of approximately 66 before shutdown.

### Trial 2 – Moderate Conductivity
<img width="2048" height="1316" alt="image" src="https://github.com/user-attachments/assets/a0d507e7-4abe-4cff-b088-e59598227d8b" />

### FIGURE 10: MATLAB Trial 2 plots

The initial conductivity was approximately 984 µS/cm. The smaller error resulted in slower integral accumulation and a maximum PWM of approximately 34.

### Trial 3 – Low Conductivity
<img width="2048" height="1314" alt="image" src="https://github.com/user-attachments/assets/efe1f95d-3d65-40ee-a87b-1da5b7423723" />

### FIGURE 11: MATLAB Trial 3 plots

The initial conductivity was approximately 796 µS/cm. This experiment demonstrated the minimum active PWM constraint of 10.

Although the calculated PI output initially remained below 10, the commanded PWM remained at this minimum until the integral contribution increased sufficiently. The maximum PWM reached approximately 15.

### Comparison of Results

| Parameter | Trial 1 | Trial 2 | Trial 3 |
|---|---:|---:|---:|
| Initial conductivity (µS/cm) | 1200 | 984 | 796 |
| Initial error (µS/cm) | 500 | 284 | 96 |
| Initial P contribution | 25 | 14.2 | 4.8 |
| Initial integral rate (PWM/s) | 2.50 | 1.42 | 0.48 |
| Maximum PWM | 66 | 34 | 15 |
| Shutdown time (s) | 26 | 33 | 44 |
| Final simulated conductivity (µS/cm) | 655 | 695 | 684 |

*Values are approximate estimates from the experimental plots.*

All three experiments demonstrated the expected PI controller behavior. Larger errors produced larger proportional contributions, faster integral accumulation, and greater control effort.

The theoretical MATLAB calculations closely followed the Arduino outputs. All three experiments also demonstrated automatic shutdown when the simulated conductivity reached or fell below the reference.

Since conductivity was manually simulated, differences in shutdown times cannot be interpreted as physical settling times or used to establish closed-loop stability.

The upper PWM constraint was not reached during these three trials.

## 7. Future Directions

### Stable Conductivity Probe

The most important improvement would be developing a reliable conductivity measurement system.

A redesigned probe could incorporate:

- Alternating-polarity excitation to reduce electrode polarization.
- Fixed electrode spacing and immersion depth.
- Temperature compensation.
- Improved signal conditioning.
- Calibration using certified conductivity standards.

Alternatively, existing conductivity sensing modules could be investigated:

| Sensor | Advantage |
|---|---|
| DFRobot Gravity EC Sensor (K=1) | Probe and signal-conditioning electronics |
| Atlas Scientific EZO-EC | Digital conductivity measurements |
| Analog Devices CN0359 | Advanced AC-excited measurement design |

With a reliable sensor, the relationship between PWM, flow rate, and conductivity could be experimentally characterized.

```text
Q = Change in Volume / Change in Time
```

This would allow the development of a physical plant model and analytical controller design.

### PID Controller and Two-Pump Implementation

The PI controller could be extended to PID control by introducing a derivative term:

```text
D[k] = Kd * (e[k] - e[k-1]) / dt

u[k] = Kp * e[k] + Ki * I[k] + D[k]
```

Derivative action would allow the controller to respond to how quickly conductivity is changing. However, reliable measurements and filtering would be necessary because derivative action is sensitive to noise.

Another limitation of the current system is its inability to increase conductivity after excessive dilution.

A future implementation could use two pumps: one connected to lower-conductivity water and another connected to a concentrated saltwater solution.

```text
             [ Reference: 700 uS/cm ]
                         |
                         v
                 [ PID Controller ]
                         |
                [ Signed Output u ]
                    /          \
                 u > 0        u < 0
                   |            |
                   v            v
               [ Pump 1 ]   [ Pump 2 ]
                   |            |
             Low-Conductivity  High-Conductivity
                  Water           Water
                   |            |
                   +------+-----+
                          |
                          v
                  [ Target Container ]
                          |
                          v
                  [ Stable EC Probe ]
                          |
                          +----> Feedback to PID
```

*Figure 12. Proposed two-pump PID control system.*

The signed controller output could determine which pump operates:

```text
Pump1_PWM = max(0, u)

Pump2_PWM = max(0, -u)
```

This would allow conductivity to be corrected in either direction. PWM limits, a deadband, bidirectional anti-windup, pump interlocking, and overflow protection would also need to be implemented.

Although two pumps are not required for PID control, they would address the limitations of the current unidirectional system.

## 8. Applications and Conclusion

Conductivity regulation has applications in water treatment, hydroponics, chemical processing, and automated laboratory fluid delivery.

The general feedback architecture is also relevant to biomedical instrumentation and automated insulin delivery systems. However, conductivity is not a selective measurement of glucose, and this project is not intended to function as a medical device.

The biggest challenge throughout this project was obtaining stable conductivity measurements. Replacing the probe with a potentiometer allowed me to continue investigating control systems despite the sensing limitations.

The project successfully demonstrated proportional action, integral accumulation, variable PWM, and reference-based shutdown.

One of the most important lessons from this project was understanding that a properly implemented controller still depends on reliable sensor measurements. Although autonomous conductivity regulation was not achieved, this implementation provides a foundation for future closed-loop development.

## 9. References

[1] *An Open-Source, Low-Cost Apparatus for Conductivity Measurements Based on Arduino and Coupled to a Handmade Cell.* Analytica, 2023.  
https://doi.org/10.3390/analytica4020017

[2] Analog Devices. *CN0359: Fully Automatic High Performance Conductivity Measurement System.*  
https://www.analog.com/en/resources/reference-designs/circuits-from-the-lab/cn0359.html

[3] MathWorks. *Coefficient of Determination (R-Squared).*  
https://www.mathworks.com/help/stats/coefficient-of-determination-r-squared.html

[4] T. Santos. *Ping-Pong PID Controller Example.* ECEN 4138 course materials, Fall 2026.  
Arduino PID Library: https://github.com/br3ttb/Arduino-PID-Library

[5] K. J. Åström and R. M. Murray. *Feedback Systems: An Introduction for Scientists and Engineers.*  
https://fbsbook.org/

[6] Arduino. *analogWrite() Language Reference.*  
https://docs.arduino.cc/language-reference/en/functions/analog-io/analogWrite/

[7] Apera Instruments. *EC20 Conductivity Meter.*  
https://aperainst.com/

[8] DFRobot. *Gravity Analog Electrical Conductivity Sensor.*  
https://wiki.dfrobot.com/dfr0300/

[9] Atlas Scientific. *EZO Conductivity Circuit.*  
https://atlas-scientific.com/embedded-solutions/ezo-conductivity-circuit/

## Appendix A – Project Files

The following files are intended to accompany this repository to allow others to reproduce or improve the project.

| File | Description |
|---|---|
| Conductivity_Calibration.m | Calculates conductance, regression coefficients, and R² |
| PI_Controller_RealTime.m | Acquires serial data and generates theoretical and experimental controller plots |
| Conductivity_V11.ino | Final Arduino PI controller and pump actuation |
| Experimental_Data | CSV and MATLAB data from the three experiments |
| Figures | Hardware pictures, calibration graphs, and experimental plots |

### Running the Project

1. Connect the Arduino, potentiometer, motor driver, and pump.
2. Upload the Arduino sketch.
3. Close the Arduino Serial Monitor.
4. Open the MATLAB real-time plotting script.
5. Configure the correct serial port.
6. Begin below the reference to reset the integral.
7. Increase the simulated conductivity and observe the PI response.
8. Gradually decrease conductivity and verify pump shutdown.
9. Save the experimental data and plots.

The pump should remain supervised during testing and be disconnected after completing the experiment.
