"""
Smart Luggage Monitoring System - Flask backend.

Flow:
  1. Prompt for the Arduino COM port and connect.
  2. Start the background serial reader thread.
  3. Only then start the Flask API server.

REST endpoints (consumed by the Flutter app):
  GET /api/status        - device + GPS + sensor snapshot
  GET /api/location      - current coordinates + Google Maps link
  GET /api/notifications - recent tamper alerts (newest first)
  GET /api/summary       - aggregate stats / uptime

(Email alerts are intentionally not included yet.)
"""

import logging

from flask import Flask, jsonify
from flask_cors import CORS

import serial_reader
from geocode import LocationResolver
from state import DeviceState

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    datefmt="%H:%M:%S",
)

app = Flask(__name__)
CORS(app)  # allow the Flutter app to call from any origin during development

state = DeviceState()


@app.route("/")
def index():
    # Simple landing page so "/" isn't a confusing 404 — also a health check.
    return jsonify({
        "service": "Smart Luggage Monitoring System API",
        "device_status": state.device_status,
        "endpoints": [
            "/api/status",
            "/api/location",
            "/api/notifications",
            "/api/summary",
        ],
    })


@app.route("/api/status")
def api_status():
    return jsonify(state.status_payload())


@app.route("/api/location")
def api_location():
    return jsonify(state.location_payload())


@app.route("/api/notifications")
def api_notifications():
    return jsonify(state.notifications_payload())


@app.route("/api/summary")
def api_summary():
    return jsonify(state.summary_payload())


def main():
    port = serial_reader.select_port()
    try:
        ser = serial_reader.connect(port)
    except Exception as exc:  # noqa: BLE001 - surface any connection error clearly
        print(f"\nFailed to connect to {port}: {exc}")
        return

    print("\nArduino Connected Successfully")
    print("Reading Live Device Data...\n")

    # Background reverse-geocoder: resolves valid GPS fixes to a place name
    # without blocking the serial reader. Writes the result back into state.
    resolver = LocationResolver(on_resolved=state.set_place)
    resolver.start()
    serial_reader.start_reader(ser, state, resolver)

    # Start the API server. use_reloader=False so we don't fork a second
    # process that would try to grab the serial port again.
    app.run(host="0.0.0.0", port=5000, debug=False, use_reloader=False)


if __name__ == "__main__":
    main()
