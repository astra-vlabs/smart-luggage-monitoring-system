#include <SoftwareSerial.h>

// GPS: RX, TX
SoftwareSerial GPS(4, 3);

// LED and buzzer
#define RED_LED 6
#define BUZZER 11

// Ultrasonic Sensor
#define TRIG 9
#define ECHO 10

long duration;
int distance;

void setup() {
  Serial.begin(9600);

  // GPS communication
  GPS.begin(9600);

  // Outputs
  pinMode(RED_LED, OUTPUT);
  pinMode(BUZZER, OUTPUT);

  // Ultrasonic pins
  pinMode(TRIG, OUTPUT);
  pinMode(ECHO, INPUT);

  Serial.println("SMART LUGGAGE SYSTEM TEST STARTED");

  // Startup indication
  digitalWrite(RED_LED, HIGH);
  digitalWrite(BUZZER, HIGH);
  delay(1000);
  digitalWrite(RED_LED, LOW);
  digitalWrite(BUZZER, LOW);
}


void loop() {

  // =====================
  // TEST ULTRASONIC SENSOR
  // =====================

  digitalWrite(TRIG, LOW);
  delayMicroseconds(2);

  digitalWrite(TRIG, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG, LOW);

  duration = pulseIn(ECHO, HIGH);

  distance = duration * 0.034 / 2;


  Serial.print("Distance: ");
  Serial.print(distance);
  Serial.println(" cm");


  // Detect tampering/movement
  if(distance < 10 && distance > 0)
  {
    Serial.println("WARNING: LUGGAGE MOVEMENT DETECTED!");

    digitalWrite(RED_LED, HIGH);
    digitalWrite(BUZZER, HIGH);

    delay(2000);

    digitalWrite(RED_LED, LOW);
    digitalWrite(BUZZER, LOW);
  }


  // =====================
  // TEST GPS MODULE
  // =====================

  while(GPS.available())
  {
    char gpsData = GPS.read();
    Serial.write(gpsData);
  }


  // =====================
  // STATUS BLINK
  // =====================

  digitalWrite(RED_LED, HIGH);
  delay(200);
  digitalWrite(RED_LED, LOW);

  delay(800);
}


// void setup() {
//   pinMode(6, OUTPUT);
//   pinMode(11, OUTPUT);
// }

// void loop() {
//   digitalWrite(6, HIGH);
//   digitalWrite(11, HIGH);
//   delay(1000);

//   digitalWrite(6, LOW);
//   digitalWrite(11, LOW);
//   delay(1000);
// }