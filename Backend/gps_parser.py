"""
Parsing helpers for the Arduino serial stream.

The Arduino emits one JSON object per line, e.g.:
    {"distance":40,"tamper":false,"lat":-17.8292,"lng":31.0523,"sats":8,"fix":true}

So parsing is just json.loads() with light validation. This module keeps that
logic in one place plus a helper to build a Google Maps URL from coordinates.
"""

import json


def parse_line(line):
    """Parse one serial line into a normalized reading dict, or return None.

    Lines that are not valid JSON (boot banners, partial reads, noise) are
    ignored by returning None.
    """
    line = line.strip()
    if not line.startswith("{"):
        return None
    try:
        data = json.loads(line)
    except (ValueError, json.JSONDecodeError):
        return None

    # Normalize the fields we care about with safe defaults.
    return {
        "distance": _as_int(data.get("distance")),
        "tamper": bool(data.get("tamper", False)),
        "latitude": _as_float(data.get("lat")),
        "longitude": _as_float(data.get("lng")),
        "satellites": _as_int(data.get("sats")) or 0,
        "fix": bool(data.get("fix", False)),
    }


def map_url(latitude, longitude):
    """Google Maps link for a coordinate, or None if we have no fix yet."""
    if latitude is None or longitude is None:
        return None
    return f"https://maps.google.com/?q={latitude},{longitude}"


def _as_int(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return None


def _as_float(value):
    if value is None:
        return None
    try:
        return float(value)
    except (TypeError, ValueError):
        return None
