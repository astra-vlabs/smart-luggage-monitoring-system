/*
 * Smart Luggage Monitoring System - Arduino firmware
 *
 * Reads GPS (Neo-6M) + ultrasonic (HC-SR04), drives a buzzer/LED on tamper,
 * and emits ONE JSON line per cycle on the USB serial port so the Flask
 * backend can parse it with a single json.loads().
 *
 * Output line format (9600 baud), e.g.:
 *   {"distance":40,"tamper":false,"lat":-17.8292,"lng":31.0523,"sats":8,"fix":true}
 * When there is no GPS fix yet: "lat" and "lng" are null, "fix" is false, "sats":0.
 *
 * Requires library: TinyGPSPlus  (Arduino IDE: Tools > Manage Libraries > "TinyGPSPlus")
 */

#include <SoftwareSerial.h>
#include <TinyGPSPlus.h>

// ---- Pin map ----
SoftwareSerial GPS(4, 3);   // GPS module: Arduino RX=4 (<- GPS TX), Arduino TX=3 (-> GPS RX)
#define RED_LED 6
#define BUZZER  11
#define TRIG    9
#define ECHO    10

// ---- Tamper threshold (cm) ----
// A reading below this (and > 0) means the sensor is blocked by the closed
// bag/box wall = SECURE. At/above this (or no echo) = bag opened = TAMPER.
#define TAMPER_DISTANCE 10

TinyGPSPlus gps;

long duration;
int  distance;

unsigned long lastReport = 0;
const unsigned long REPORT_INTERVAL = 1000;  // emit one JSON line per second

void setup() {
  Serial.begin(9600);
  GPS.begin(9600);

  pinMode(RED_LED, OUTPUT);
  pinMode(BUZZER, OUTPUT);
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);

  // Startup indication (LED + buzzer blip)
  digitalWrite(RED_LED, HIGH);
  digitalWrite(BUZZER, HIGH);
  delay(800);
  digitalWrite(RED_LED, LOW);
  digitalWrite(BUZZER, LOW);
}

int readDistanceCm() {
  digitalWrite(TRIG, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);

  duration = pulseIn(ECHO, HIGH, 30000UL);  // 30ms timeout (~5m max) so we never block forever
  return (int)(duration * 0.034 / 2);
}

void loop() {
  // Continuously feed GPS bytes to the parser so a fix accumulates over time.
  while (GPS.available() > 0) {
    gps.encode(GPS.read());
  }

  // Emit a status line once per interval.
  if (millis() - lastReport >= REPORT_INTERVAL) {
    lastReport = millis();

    distance = readDistanceCm();
    // Reversed tamper logic: the board sits inside a small closed bag/box, so a
    // short reading means the sensor is blocked by the bag wall -> SECURE. When
    // the bag is opened the nearest surface is far (or out of range), giving a
    // large reading (or none) -> TAMPER. This is the inverse of the old rule.
    bool tamper = !(distance > 0 && distance < TAMPER_DISTANCE);

    // Local alarm on tamper
    if (tamper) {
      digitalWrite(RED_LED, HIGH);
      digitalWrite(BUZZER, HIGH);
    } else {
      digitalWrite(BUZZER, LOW);
      // brief heartbeat blink when secure
      digitalWrite(RED_LED, HIGH);
      delay(30);
      digitalWrite(RED_LED, LOW);
    }

    // Build the JSON line
    Serial.print("{\"distance\":");
    Serial.print(distance);
    Serial.print(",\"tamper\":");
    Serial.print(tamper ? "true" : "false");

    if (gps.location.isValid()) {
      Serial.print(",\"lat\":");
      Serial.print(gps.location.lat(), 6);
      Serial.print(",\"lng\":");
      Serial.print(gps.location.lng(), 6);
      Serial.print(",\"fix\":true");
    } else {
      Serial.print(",\"lat\":null,\"lng\":null,\"fix\":false");
    }

    Serial.print(",\"sats\":");
    Serial.print(gps.satellites.isValid() ? gps.satellites.value() : 0);

    Serial.println("}");
  }
}
