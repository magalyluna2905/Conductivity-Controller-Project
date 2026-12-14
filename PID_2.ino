
// PID Controller - Conductivity V11
// PI control using simulated resistance
// Updated potentiometer calibration

// #include <PID_v1.h>

// Conductivity sensor
const int probePin = 4;
const int sensorPin = A0;

// Original calibration coefficients
const double a = 19.320473;
const double b = -2431.280446;

// Reference resistance and voltage
const double Rref = 26746.0;
const double ADCmax = 16383.0;
const double Vcc = 5.0;

// Sensor variables
double sensorVoltage = 0.0;
double resistance = 0.0;
double conductance = 0.0;
double conductivity = 0.0;

// Previous potentiometer calibration
// const double potMin = 0.0;
// const double potMax = 4860.0;

// NEW: Updated potentiometer calibration
const double potMin = 55.0;
const double potMax = 4740.0;

// Physical potentiometer resistance
const double potResistance = 10000.0;

double Rpot = 0.0;

// Simulated conductivity range
const double sourceConductivity = 650.0;
const double initialConductivity = 1200.0;

// Simulated resistance range
const double Rmin =
  (a * 1000000.0) /
  (initialConductivity - b);

const double Rmax =
  (a * 1000000.0) /
  (sourceConductivity - b);


// Motor driver - PWM
const int PWM_PIN = 5;
const int AIN1 = 7;
const int AIN2 = 8;
const int STBY = 9;

const int minPWM = 10;
const int maxPWM = 70;

int duty = 0;


// PID variables
double input_var = 0.0;
double output_var = 0.0;
double reference_var = 700.0;

// Original proportional controller
// double iKp = 0.14;
// double iKi = 0.0;

// Current PI controller gains
double iKp = 0.05;
double iKi = 0.005;
double iKd = 0.0;

// PI controller variables
double integral = 0.0;
double proportionalTerm = 0.0;
double integralTerm = 0.0;

// Original PID library
/*
PID conductivity_PID(
  &input_var,
  &output_var,
  &reference_var,
  iKp, iKi, iKd,
  REVERSE
);
*/


// Exponential moving average filter
const double alpha = 0.5;
double filteredConductivity = 0.0;
bool firstReading = true;

// Sampling period
const unsigned long Ts = 1000;
unsigned long previousTime = 0;

// Enable pump
const bool enablePump = true;

// Five-minute experiment cutoff
const unsigned long experimentTime = 300000;
unsigned long startTime = 0;


// =========================================
// Setup
// =========================================

void setup() {

  Serial.begin(115200);

  analogReadResolution(14);
  analogWriteResolution(8);

  // Original conductivity probe
  // pinMode(probePin, OUTPUT);
  // digitalWrite(probePin, HIGH);

  // Potentiometer
  pinMode(sensorPin, INPUT);

  // Motor driver
  pinMode(PWM_PIN, OUTPUT);
  pinMode(AIN1, OUTPUT);
  pinMode(AIN2, OUTPUT);
  pinMode(STBY, OUTPUT);

  // Fixed motor direction
  digitalWrite(AIN1, HIGH);
  digitalWrite(AIN2, LOW);

  // Initially stop pump
  digitalWrite(STBY, LOW);
  analogWrite(PWM_PIN, 0);

  // Original PID configuration
  /*
  conductivity_PID.SetOutputLimits(0, maxPWM);
  conductivity_PID.SetSampleTime(Ts);
  conductivity_PID.SetMode(AUTOMATIC);
  */

  startTime = millis();
  previousTime = millis();

  // Serial header for MATLAB
  Serial.println(
    "Time_ms,Conductivity,Controller_Output,Reference,Error,PWM"
  );
}


// =========================================
// Main Loop
// =========================================

void loop() {

  unsigned long currentTime = millis();

  // Sampling interval
  if (currentTime - previousTime < Ts) {
    return;
  }

  // Actual sampling interval
  double dt =
    (currentTime - previousTime) / 1000.0;

  previousTime = currentTime;


  // =========================================
  // 1. Read potentiometer
  // =========================================

  int sensorADC = analogRead(sensorPin);

  // ADC to voltage
  sensorVoltage = sensorADC * (Vcc / ADCmax);


  // Original resistance calculation
  /*
  resistance = Rref *
               (sensorVoltage / (Vcc - sensorVoltage));
  */


  // =========================================
  // 2. Potentiometer calibration
  // =========================================

  // Normalize using updated ADC endpoints
  double potPosition =
    (sensorADC - potMin) /
    (potMax - potMin);

  potPosition = constrain(
    potPosition,
    0.0,
    1.0
  );


  // Original potentiometer direction
  // Rpot = potPosition * potResistance;

  // Reversed potentiometer direction
  Rpot = (1.0 - potPosition) *
         potResistance;


  // Map potentiometer to simulated resistance

  resistance = Rmin +
    (Rpot / potResistance) *
    (Rmax - Rmin);

  resistance = constrain(
    resistance,
    Rmin,
    Rmax
  );


  // =========================================
  // 3. Original conductivity calculation
  // =========================================

  // Conductance (uS)
  conductance = 1000000.0 / resistance;

  // Calibrated conductivity (uS/cm)
  conductivity = a * conductance + b;

  // Conductivity limits
  conductivity = constrain(
    conductivity,
    sourceConductivity,
    initialConductivity
  );


  // =========================================
  // Original exponential moving average filter
  // =========================================

  /*
  if (firstReading) {

    filteredConductivity = conductivity;
    firstReading = false;

  } else {

    filteredConductivity =
      alpha * conductivity +
      (1.0 - alpha) * filteredConductivity;
  }
  */

  // input_var = filteredConductivity;


  // =========================================
  // 4. Controller input
  // =========================================

  input_var = conductivity;


  // =========================================
  // 5. Calculate conductivity error
  // =========================================

  double error = input_var - reference_var;

  bool withinTime =
    (currentTime - startTime < experimentTime);


  // =========================================
  // Original P controller
  // =========================================

  /*
  output_var = iKp * error;

  output_var = constrain(
    output_var,
    0.0,
    (double)maxPWM
  );
  */


  // =========================================
  // 6. PI controller
  // =========================================

  if (error > 0.0 &&
      enablePump &&
      withinTime) {

    // Proportional term
    proportionalTerm = iKp * error;

    // Accumulate error
    double candidateIntegral =
      integral + error * dt;

    // Integral anti-windup
    if (iKi > 0.0) {

      double integralLimit =
        max(0.0,
          (maxPWM - proportionalTerm) / iKi);

      integral = constrain(
        candidateIntegral,
        0.0,
        integralLimit
      );

    } else {

      integral = 0.0;
    }

    // Integral term
    integralTerm = iKi * integral;

    // PI controller output
    output_var =
      proportionalTerm + integralTerm;

    // Controller saturation
    output_var = constrain(
      output_var,
      0.0,
      (double)maxPWM
    );

  } else {

    // Reset PI controller when target is reached
    integral = 0.0;

    proportionalTerm = 0.0;
    integralTerm = 0.0;

    output_var = 0.0;
  }


  // =========================================
  // 7. Motor actuation
  // =========================================

  if (enablePump &&
      error > 0.0 &&
      withinTime) {

    // Variable PI-controlled PWM
    duty = constrain(
      (int)output_var,
      minPWM,
      maxPWM
    );

    digitalWrite(STBY, HIGH);

  } else {

    // Stop at or below reference
    duty = 0;

    digitalWrite(STBY, LOW);
  }

  // Final PWM constraint
  duty = constrain(duty, 0, maxPWM);

  // Apply PWM
  analogWrite(PWM_PIN, duty);


  // =========================================
  // 8. Serial output for MATLAB
  // =========================================

  Serial.print(millis());
  Serial.print(",");

  Serial.print(input_var, 4);
  Serial.print(",");

  Serial.print(output_var, 4);
  Serial.print(",");

  Serial.print(reference_var, 4);
  Serial.print(",");

  Serial.print(error, 4);
  Serial.print(",");

  Serial.println(duty);


  // =========================================
  // Alternative diagnostic output
  // Keep commented when using MATLAB
  // =========================================

  /*
  Serial.print("ADC: ");
  Serial.print(sensorADC);

  Serial.print("\tPot Position: ");
  Serial.print(potPosition);

  Serial.print("\tPot Resistance: ");
  Serial.print(Rpot);

  Serial.print("\tSimulated Resistance: ");
  Serial.print(resistance);

  Serial.print("\tConductance: ");
  Serial.print(conductance);

  Serial.print("\tConductivity: ");
  Serial.print(input_var);

  Serial.print("\tP Term: ");
  Serial.print(proportionalTerm);

  Serial.print("\tI Term: ");
  Serial.print(integralTerm);

  Serial.print("\tPWM: ");
  Serial.println(duty);
  */

}
