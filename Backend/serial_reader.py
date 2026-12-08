"""
Serial port selection + background reader thread.

On startup we list available COM ports, ask the user to pick the Arduino,
open the connection, then spawn a daemon thread that continuously reads lines,
parses them, and pushes them into the shared DeviceState.
"""

import logging
import os
import threading
import time

import serial
from serial.tools import list_ports

from gps_parser import parse_line, map_url

BAUD_RATE = 9600

# How often (seconds) to log a sustained "no GPS fix" condition. The Arduino
# emits ~1 line/sec, so without throttling an unlocked GPS would flood the log.
INVALID_LOG_INTERVAL = 10
# How often (seconds) to log a valid location fix (also throttled).
VALID_LOG_INTERVAL = 10

# Set SHOW_RAW=1 in the environment to echo every raw line from the device,
# exactly as the components send it — useful for confirming the live stream.
RAW_ECHO = os.environ.get("SHOW_RAW", "").lower() in ("1", "true", "yes")

log = logging.getLogger("serial_reader")


def select_port():
    """Prompt the user to choose a serial port. Returns the device name."""
    ports = list(list_ports.comports())
    if not ports:
        raise RuntimeError(
            "No serial ports found. Plug in the Arduino and try again."
        )

    print("\nAvailable Ports:")
    for i, p in enumerate(ports, start=1):
        print(f"{i}. {p.device}  ({p.description})")

    while True:
        choice = input("\nSelect Arduino Port: ").strip()
        if choice.isdigit() and 1 <= int(choice) <= len(ports):
            return ports[int(choice) - 1].device
        # Allow typing the raw port name too, e.g. "COM5".
        for p in ports:
            if p.device.lower() == choice.lower():
                return p.device
        print("Invalid selection, try again.")


def connect(port):
    """Open the serial connection, raising on failure."""
    ser = serial.Serial(port, BAUD_RATE, timeout=2)
    return ser


def start_reader(ser, state, resolver=None):
    """Spawn a daemon thread that reads + parses lines into `state`.

    If `resolver` (a geocode.LocationResolver) is given, valid coordinates are
    handed to it for non-blocking reverse geocoding.
    """
    thread = threading.Thread(
        target=_read_loop, args=(ser, state, resolver), daemon=True
    )
    thread.start()
    return thread


def _read_loop(ser, state, resolver=None):
    state.set_connected(True)
    last_invalid_log = 0.0   # monotonic time of the last "no fix" log
    last_valid_log = 0.0     # monotonic time of the last valid-fix log
    suppressed = 0           # invalid readings since the last log line
    while True:
        try:
            raw = ser.readline()
        except (serial.SerialException, OSError):
            state.set_connected(False)
            break
        if not raw:
            continue  # readline timeout, no full line yet

        line = raw.decode("utf-8", errors="ignore")
        if RAW_ECHO:
            log.info("RAW <- %s", line.strip())
        reading = parse_line(line)
        if reading is None:
            continue

        if _has_valid_location(reading):
            lat, lng = reading["latitude"], reading["longitude"]
            # Hand the coordinate to the geocoder (non-blocking, cached).
            if resolver is not None:
                resolver.update(lat, lng)
            # Throttled log of the live fix + Google Maps link.
            now = time.monotonic()
            if now - last_valid_log >= VALID_LOG_INTERVAL:
                log.info("Location fix: %.6f, %.6f | %s",
                         lat, lng, map_url(lat, lng))
                last_valid_log = now
            suppressed = 0
        else:
            # No usable location (no fix / missing coords). Throttled so a
            # searching GPS doesn't spam the console.
            suppressed += 1
            now = time.monotonic()
            if now - last_invalid_log >= INVALID_LOG_INTERVAL:
                extra = f" ({suppressed} readings)" if suppressed > 1 else ""
                log.warning(
                    "Invalid GPS location: no fix yet (sats=%s, distance=%scm)%s",
                    reading["satellites"], reading["distance"], extra,
                )
                last_invalid_log = now
                suppressed = 0

        state.update(reading)


def _has_valid_location(reading):
    """A reading has a usable location only with a fix and real coordinates."""
    return (
        reading["fix"]
        and reading["latitude"] is not None
        and reading["longitude"] is not None
    )
