# Smart Luggage Monitoring System

An IoT smart-luggage prototype that combines **real-time GPS tracking**, **tamper detection** and
**mobile alerts**, so passengers can monitor, locate and secure their bags during a journey.

```
Arduino Uno (GPS + ultrasonic) ──USB serial, JSON lines @9600──▶ Flask API (Backend/) ◀──REST polling── Flutter app (Mobile/)
```

## How it works

- **Firmware** (`Arduino/luggage_tracker/`) reads a NEO-6M GPS and an HC-SR04 ultrasonic sensor once per
  second and prints one JSON line:

  ```json
  {"distance":40,"tamper":false,"lat":-17.8292,"lng":31.0523,"sats":8,"fix":true}
  ```

  Without a GPS fix, `lat`/`lng` are `null`, `fix` is `false` and `sats` is 0.
  **Tamper logic**: the board sits inside the closed bag, so a short (blocked) reading below
  `TAMPER_DISTANCE` (10 cm) means *secure*. A longer reading, or no echo, means the bag was opened. On
  tamper, the buzzer and red LED are activated.
- **Backend** (`Backend/`) asks for the COM port, starts a background serial reader, tracks device state
  and tamper notifications, and reverse-geocodes GPS fixes to place names with geopy/Nominatim. Geocoding
  runs on its own thread, is rate-limited, and is cached by rounded coordinate, so it never blocks the
  serial reader and fails safely when offline. The API starts only after the serial connection opens.
- **Mobile app** (`Mobile/`) has three tabs (Status / Location / Alerts) plus Settings, where the server
  URL can be changed. It polls the REST API.

## REST API (port 5000)

| Endpoint | Returns |
|---|---|
| `GET /api/status` | Device, GPS and sensor snapshot |
| `GET /api/location` | Current coordinates, place name and a Google Maps link |
| `GET /api/notifications` | Recent tamper alerts (newest first) |
| `GET /api/summary` | Aggregate stats and uptime |

## Hardware

| Component | Arduino Uno pin |
|---|---|
| NEO-6M GPS (SoftwareSerial, 9600 baud) | RX D4 ← GPS TX, TX D3 → GPS RX |
| HC-SR04 TRIG / ECHO | D9 / D10 |
| Red LED | D6 |
| Active buzzer | D11 |
| Power | 9 V battery |

## Technology stack

- Arduino C++ with **TinyGPSPlus**
- Python 3: Flask, flask-cors, pyserial, geopy
- Flutter (Android, iOS, Windows, Web targets)

## Installation and running

**Firmware**: open `Arduino/luggage_tracker/luggage_tracker.ino` in the Arduino IDE, install
**TinyGPSPlus** (Tools → Manage Libraries), and upload it to the Uno.

**Backend**:

```bash
cd Backend
pip install -r requirements.txt
python app.py            # choose the COM port, then the API serves on http://0.0.0.0:5000
```

**Mobile app**:

```bash
cd Mobile
flutter pub get
flutter run
```

On a physical phone, open **Settings** in the app and enter `http://<backend-LAN-IP>:5000`. A prebuilt
APK is in `release/smart-luggage.apk`.

## Project structure

```
smart-luggage-monitoring-system/
├── Arduino/
│   ├── luggage_tracker/   System firmware (JSON output for the backend)
│   └── hardware_test/     Stand-alone sensor test sketch (plain-text distance/GPS output, buzzer on movement)
├── Backend/               app.py, serial_reader.py, gps_parser.py, geocode.py, state.py
├── Mobile/                Flutter app (lib/{models,screens,services,theme,widgets})
├── docs/                  chapter-1-introduction.md (project background and objectives)
├── release/               prebuilt Android APK
└── DESIGN.md              Design-token reference used by the Flutter theme
```

## Limitations

- E-mail alerts are out of scope for this prototype.
- Reverse geocoding needs internet access. Coordinates are still reported when it is unavailable.
