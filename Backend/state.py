"""
Thread-safe shared state between the serial reader thread and Flask request
handlers. A single DeviceState instance is created in app.py and read by the
API endpoints while the reader thread writes to it.
"""

import threading
import time
from datetime import datetime

from gps_parser import map_url

MAX_NOTIFICATIONS = 50


class DeviceState:
    def __init__(self):
        self._lock = threading.Lock()
        self._start_time = time.time()

        self.device_status = "disconnected"  # "connected" once serial is open
        self.distance = None
        self.tamper = False
        self.latitude = None
        self.longitude = None
        self.satellites = 0
        self.fix = False
        self.place = None                # reverse-geocoded "City, Country"
        self.last_update = None          # datetime of last reading
        self.last_movement = None        # datetime of last tamper event
        self.total_alerts = 0
        self.notifications = []          # newest first

        self._prev_tamper = False

    def set_connected(self, connected):
        with self._lock:
            self.device_status = "connected" if connected else "disconnected"

    def set_place(self, latitude, longitude, place):
        """Called by the geocoder worker once a coordinate is resolved. Only
        applied if it still matches the current position (avoids a stale
        async result overwriting a newer fix)."""
        with self._lock:
            if latitude == self.latitude and longitude == self.longitude:
                self.place = place

    def update(self, reading):
        """Apply a parsed reading dict from gps_parser.parse_line()."""
        with self._lock:
            now = datetime.now()
            self.distance = reading["distance"]
            self.tamper = reading["tamper"]

            # Drop a stale place name if the position moved or the fix was lost;
            # the geocoder worker will refill it for the new coordinate.
            if (reading["latitude"] != self.latitude
                    or reading["longitude"] != self.longitude
                    or not reading["fix"]):
                self.place = None

            self.latitude = reading["latitude"]
            self.longitude = reading["longitude"]
            self.satellites = reading["satellites"]
            self.fix = reading["fix"]
            self.last_update = now

            # Record a notification only on the rising edge of tamper
            # (secure -> tampered), not every line.
            if reading["tamper"] and not self._prev_tamper:
                self.total_alerts += 1
                self.last_movement = now
                self.notifications.insert(0, {
                    "type": "tamper",
                    "message": "Luggage movement detected",
                    "time": now.strftime("%H:%M"),
                })
                del self.notifications[MAX_NOTIFICATIONS:]
            self._prev_tamper = reading["tamper"]

    # ---- Read snapshots for the API (each grabs the lock) ----

    def gps_status(self):
        return "active" if self.fix else "searching"

    def status_payload(self):
        with self._lock:
            return {
                "device_status": self.device_status,
                "gps_status": self.gps_status(),
                "latitude": self.latitude,
                "longitude": self.longitude,
                "satellites": self.satellites,
                "distance": self.distance,
                "tamper": self.tamper,
                "place": self.place,
            }

    def location_payload(self):
        with self._lock:
            return {
                "latitude": self.latitude,
                "longitude": self.longitude,
                "place": self.place,
                "map_url": map_url(self.latitude, self.longitude),
            }

    def notifications_payload(self):
        with self._lock:
            return list(self.notifications)

    def summary_payload(self):
        with self._lock:
            uptime_seconds = int(time.time() - self._start_time)
            return {
                "total_alerts": self.total_alerts,
                "gps_status": self.gps_status(),
                "security_status": "tampered" if self.tamper else "secure",
                "last_movement": (
                    self.last_movement.strftime("%Y-%m-%d %H:%M:%S")
                    if self.last_movement else None
                ),
                "uptime_seconds": uptime_seconds,
            }
