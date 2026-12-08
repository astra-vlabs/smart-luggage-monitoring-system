"""
Reverse geocoding: turn GPS coordinates (lat/lng from the COM stream) into a
human-readable place name like "Harare, Zimbabwe".

Design goals (robustness first):
  * Network calls run on a dedicated background thread, so reverse geocoding
    NEVER blocks the serial reader.
  * geopy's RateLimiter respects Nominatim's ~1 request/second usage policy and
    retries transient failures.
  * Results are cached by rounded coordinate, so a stationary bag is looked up
    once, not every second.
  * Any failure (offline, timeout, service error) is logged and swallowed —
    the tracker keeps running with the last known place name.

Nominatim (OpenStreetMap) is used because it is accurate and needs no API key.
"""

import logging
import threading

from geopy.geocoders import Nominatim
from geopy.extra.rate_limiter import RateLimiter
from geopy.exc import GeocoderServiceError, GeocoderTimedOut

log = logging.getLogger("geocode")

# ~4 decimals ≈ 11 m: fine enough to re-resolve real movement, coarse enough to
# cache a parked bag and avoid hammering the geocoder.
CACHE_PRECISION = 4


class LocationResolver:
    """Background reverse-geocoder. Call `update(lat, lng)` from any thread
    (non-blocking); resolved place names are delivered via `on_resolved`."""

    def __init__(self, on_resolved=None):
        self._on_resolved = on_resolved
        self._lock = threading.Lock()
        self._pending = None              # latest (lat, lng, key) to resolve
        self._event = threading.Event()
        self._cache = {}                  # (rlat, rlng) -> place string
        self._started = False

        geolocator = Nominatim(user_agent="smart-luggage-tracker", timeout=10)
        # RateLimiter serializes calls to >=1s apart and retries failures.
        self._reverse = RateLimiter(
            geolocator.reverse,
            min_delay_seconds=1.0,
            max_retries=2,
            error_wait_seconds=2.0,
            swallow_exceptions=False,
        )
        self._thread = threading.Thread(target=self._worker, daemon=True)

    def start(self):
        if not self._started:
            self._started = True
            self._thread.start()

    def update(self, lat, lng):
        """Queue the latest coordinate for resolution. Returns immediately.

        If the coordinate is already cached, the callback fires synchronously
        with no network call.
        """
        key = (round(lat, CACHE_PRECISION), round(lng, CACHE_PRECISION))
        with self._lock:
            cached = self._cache.get(key)
            if cached is not None:
                if self._on_resolved:
                    self._on_resolved(lat, lng, cached)
                return
            self._pending = (lat, lng, key)
        self._event.set()

    def _worker(self):
        while True:
            self._event.wait()
            self._event.clear()
            with self._lock:
                item = self._pending
                self._pending = None
            if item is None:
                continue

            lat, lng, key = item
            place = self._resolve(lat, lng)
            if place is None:
                continue

            with self._lock:
                self._cache[key] = place
            log.info("Location %.5f, %.5f -> %s", lat, lng, place)
            if self._on_resolved:
                self._on_resolved(lat, lng, place)

    def _resolve(self, lat, lng):
        """Reverse geocode one coordinate to a concise place string, or None."""
        try:
            location = self._reverse((lat, lng), language="en")
        except (GeocoderTimedOut, GeocoderServiceError) as exc:
            log.warning("Reverse geocoding unavailable (%s)", type(exc).__name__)
            return None
        except Exception as exc:  # offline / DNS / unexpected — stay alive
            log.warning("Reverse geocoding error: %s", exc)
            return None

        if location is None:
            return None
        return _concise_place(location)


def _concise_place(location):
    """Build "Locality, Country" from a geopy result, falling back to the
    full address if the structured fields aren't present."""
    addr = location.raw.get("address", {})
    locality = (
        addr.get("city")
        or addr.get("town")
        or addr.get("village")
        or addr.get("suburb")
        or addr.get("county")
        or addr.get("state")
    )
    country = addr.get("country")
    concise = ", ".join(p for p in (locality, country) if p)
    return concise or location.address
