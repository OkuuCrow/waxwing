#!/usr/bin/env python3
"""Makes the Waxwing icon set.

All the drawings live in the ICONS dictionary below. Running this file writes:
  assets/icons/<name>.svg     one file per icon
  shell/parts/IconData.js     the same drawings, for the shell to use

How the icons are drawn:
  - The grid is 16 x 16 and lines are 1.5 thick with round ends.
  - Lines stay between 2 and 14, so the thick edge never touches the border.
  - The main outline has one small gap at its lower right. That is what makes
    the icons look like a family, so keep it when you add a new one.

To add an icon, add a line to ICONS and run:  python3 tools/make_icons.py
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SVG_FOLDER = ROOT / "assets" / "icons"
JS_FILE = ROOT / "shell" / "parts" / "IconData.js"


def dot(x, y, r=1):
    """A small filled circle."""
    return {"x": x, "y": y, "r": r}


def faint(path):
    """A line drawn see-through, for the part of a signal that is missing."""
    return {"faint": path}


# Shapes that more than one icon uses.
RING = "M11 13.2 A6 6 0 1 1 13.2 11"
WIDE_BOX = "M8.9 13 H4 A2 2 0 0 1 2 11 V5 A2 2 0 0 1 4 3 H12 A2 2 0 0 1 14 5 V11 A2 2 0 0 1 12 13"
SCREEN = "M8.9 11.25 H3.75 A1.75 1.75 0 0 1 2 9.5 V4.25 A1.75 1.75 0 0 1 3.75 2.5 H12.25 A1.75 1.75 0 0 1 14 4.25 V9.5 A1.75 1.75 0 0 1 12.25 11.25"
SPEAKER_CONE = "M5.4 10.75 L4.5 10 H2 V6 H4.5 L8 3 V9.6"
BATTERY = "M6.9 11.5 H3.5 A1.5 1.5 0 0 1 2 10 V6 A1.5 1.5 0 0 1 3.5 4.5 H10 A1.5 1.5 0 0 1 11.5 6 V10 A1.5 1.5 0 0 1 10 11.5"
BATTERY_TIP = "M14 7.25 V8.75"
BELL = "M8.9 11.5 H3 L4 9.75 V6.25 A4 4 0 0 1 12 6.25 V9.75 L13 11.5"
SLASH = "M2.5 2.5 L13.5 13.5"

CLOUD = "M9 9.75 H4.75 A2.6 2.6 0 0 1 4.4 4.6 A3.8 3.8 0 0 1 11.8 4.2 A2.8 2.8 0 0 1 12 9.75"

ICONS = {
    # The sky
    "cloud": ["M9 12 H4.75 A2.75 2.75 0 0 1 4.4 6.53 A3.9 3.9 0 0 1 11.9 5.9 A3 3 0 0 1 12 12"],
    "sun-cloud": ["M9.4 13 H5.9 A2.35 2.35 0 0 1 5.6 8.3 A3.3 3.3 0 0 1 11.9 7.8 A2.6 2.6 0 0 1 12 13", "M3.7 7 A2.9 2.9 0 0 1 8.3 4", "M5.8 1.9 V2", "M2 4.2 L2.2 4.3"],
    "rain": [CLOUD, "M5 12 L4.3 13.7", "M8 12 L7.3 13.7", "M11 12 L10.3 13.7"],
    "snow": [CLOUD, dot(4.8, 12.6), dot(8, 13.5), dot(11.2, 12.6)],
    "storm": [CLOUD, "M8.6 7.4 L6.7 11 H9.2 L7.5 14"],
    "fog": ["M2.5 4.5 H11", "M4.5 8 H13.5", "M2.5 11.5 H9.5"],

    # Newer things
    "todo": ["M2.5 4 L3.7 5.2 L5.9 2.9", "M8.5 4 H13.5", "M2.5 9 L3.7 10.2 L5.9 7.9", "M8.5 9 H13.5", "M8.5 13.2 H11", dot(4, 13.2)],
    "bird": ["M9 13.6 A4.9 4.9 0 1 1 12.4 10", "M12.3 7 L14.4 8.5 L12.4 10", "M6.2 4.3 C4.9 3.4 4.7 2.4 4.9 1.8 C6.6 1.9 8 2.7 8.6 3.9", dot(9.8, 7.8, 0.9)],
    "auto": ["M3 4 H8.5 A3 3 0 0 1 8.5 10 H5", "M7.4 7.4 L4.8 10 L7.4 12.6", dot(12.4, 12.4, 1.2)],
    "cursor": ["M3.5 2.3 L3.9 12.3 L6.5 10 L8.3 13.8 L10.5 12.8 L8.700 9.100 L12.2 8.9 Z"],
    "apps": ["M3.5 2.5 H5.75 A1 1 0 0 1 6.75 3.5 V5.75 A1 1 0 0 1 5.75 6.75 H3.5 A1 1 0 0 1 2.5 5.75 V3.5 A1 1 0 0 1 3.5 2.5 Z", "M10.25 2.5 H12.5 A1 1 0 0 1 13.5 3.5 V5.75 A1 1 0 0 1 12.5 6.75 H10.25 A1 1 0 0 1 9.25 5.75 V3.5 A1 1 0 0 1 10.25 2.5 Z", "M3.5 9.25 H5.75 A1 1 0 0 1 6.75 10.25 V12.5 A1 1 0 0 1 5.75 13.5 H3.5 A1 1 0 0 1 2.5 12.5 V10.25 A1 1 0 0 1 3.5 9.25 Z", "M9.2 11.4 A2.2 2.2 0 1 1 13.6 11.4 A2.2 2.2 0 1 1 9.2 11.4 Z"],
    "bars": ["M3 10 V12.5", "M6.3 5 V12.5", "M9.6 8 V12.5", "M13 3 V9"],
    # Basic controls
    "menu": ["M2.5 4 H13.5", "M2.5 8 H13.5", "M2.5 12 H9.5"],
    "search": ["M7.08 11.49 A4.75 4.75 0 1 1 10.11 10.11 L14 14"],
    "close": ["M4 4 L12 12", "M12 4 L4 12"],
    "check": ["M3 8.5 L6.5 12 L13 4.5"],
    "plus": ["M8 3 V13", "M3 8 H13"],
    "minus": ["M3 8 H13"],
    "chevron-down": ["M4 6 L8 10 L12 6"],
    "chevron-up": ["M4 10 L8 6 L12 10"],
    "chevron-left": ["M10 4 L6 8 L10 12"],
    "chevron-right": ["M6 4 L10 8 L6 12"],
    "more": [dot(3, 8, 1.2), dot(8, 8, 1.2), dot(13, 8, 1.2)],
    "settings": [
        "M9.47 12.04 L9.25 13.87 H6.75 L6.53 12.04 L5.24 11.29 L3.54 12.01 L2.29 9.85 L3.77 8.75"
        " V7.25 L2.29 6.15 L3.54 3.99 L5.24 4.71 L6.53 3.96 L6.75 2.13 H9.25 L9.47 3.96"
        " L10.76 4.71 L12.46 3.99 L13.71 6.15 L12.23 7.25 V8.75 L13.71 9.85 L12.46 12.01",
        dot(8, 8, 1.4),
    ],

    # Power and session
    "power": ["M8 2 V7.5", "M4.6 4 A5.5 5.5 0 1 0 11.4 4"],
    "lock": [
        "M8.4 14 H5 A2 2 0 0 1 3 12 V9 A2 2 0 0 1 5 7 H11 A2 2 0 0 1 13 9 V12 A2 2 0 0 1 11.4 13.95",
        "M5 7 V5 A3 3 0 0 1 11 5 V7",
        dot(8, 10.5),
    ],
    "sleep": ["M2.5 7 H8 L2.5 13.5 H8", "M10 2.5 H13.5 L10 6.5 H13.5"],
    "restart": ["M11.15 12.51 A5.5 5.5 0 1 1 12.33 4.61", "M12.75 2 V5 H9.75"],
    "logout": [
        "M9 2.5 H4.5 A2 2 0 0 0 2.5 4.5 V11.5 A2 2 0 0 0 4.5 13.5 H9",
        "M6.5 8 H14", "M11.25 5.25 L14 8 L11.25 10.75",
    ],

    # Network
    "wifi": ["M2 6.25 A8.6 8.6 0 0 1 14 6.25", "M4.6 9 A4.9 4.9 0 0 1 11.4 9", dot(8, 12.25, 1.2)],
    "wifi-weak": [faint("M2 6.25 A8.6 8.6 0 0 1 14 6.25"), "M4.6 9 A4.9 4.9 0 0 1 11.4 9", dot(8, 12.25, 1.2)],
    "wifi-off": [
        SLASH, "M2 6.25 A8.6 8.6 0 0 1 2.75 5.6", "M7 3.85 A8.6 8.6 0 0 1 14 6.25",
        "M4.6 9 A4.9 4.9 0 0 1 5.4 8.25", dot(8, 12.25, 1.2),
    ],
    "ethernet": [
        "M8.5 13 H5 V10.5 H2 V3 H14 V10.5 H11.25",
        "M5.25 3 V6", "M8 3 V6", "M10.75 3 V6",
    ],
    "vpn": [
        "M8.4 13.85 L8 14 C4.6 12.8 2.75 10.75 2.75 7.5 V4 L8 2 L13.25 4 V7.5 C13.25 9 12.85 10.2 12.1 11.2",
        dot(8, 6.75, 1.2), "M8 7 V9.75",
    ],
    "bluetooth": ["M4.5 5 L11.5 11 L8 14 V2 L11.5 5 L4.5 11"],
    "bluetooth-off": [SLASH, "M8 5 V2 L11.5 5 L9.9 6.4", "M4.5 11 L6.3 9.45", "M8 11 V14 L10 12.3"],

    # Sound and capture
    "volume": [SPEAKER_CONE, "M10.6 6 A3.3 3.3 0 0 1 10.6 10", "M12.35 3.9 A6 6 0 0 1 12.35 12.1"],
    "volume-low": [SPEAKER_CONE, "M10.6 6 A3.3 3.3 0 0 1 10.6 10"],
    "volume-off": [SPEAKER_CONE, "M10.5 6.25 L14 9.75", "M14 6.25 L10.5 9.75"],
    "mic": [
        "M5.75 4.25 A2.25 2.25 0 0 1 10.25 4.25 V7.25 A2.25 2.25 0 0 1 5.75 7.25 Z",
        "M10.6 11.3 A5 5 0 0 1 3 7", "M13 7 A5 5 0 0 1 12.8 8.4", "M8 12 V14",
    ],
    "mic-off": [
        SLASH, "M6.2 2.9 A2.25 2.25 0 0 1 10.25 4.25 V7",
        "M8 12 A5 5 0 0 1 3 7", "M13 7 A5 5 0 0 1 12.8 8.4", "M8 12 V14",
    ],
    "camera": [
        "M4.9 12.25 H3.5 A1.5 1.5 0 0 1 2 10.75 V5.25 A1.5 1.5 0 0 1 3.5 3.75 H8 A1.5 1.5 0 0 1 9.5 5.25 V10.75 A1.5 1.5 0 0 1 8 12.25",
        "M9.5 6.75 L14 4.25 V11.75 L9.5 9.25",
    ],
    "screen-share": [SCREEN, "M5.5 14 H10.5", "M8 9 V5.25", "M6 7 L8 5 L10 7"],
    "screenshot": [
        "M2 5 V4 A2 2 0 0 1 4 2 H5", "M11 2 H12 A2 2 0 0 1 14 4 V5",
        "M2 11 V12 A2 2 0 0 0 4 14 H5", "M11 14 H12 A2 2 0 0 0 14 12 V11",
        "M9 10.3 A2.5 2.5 0 1 1 10.3 9",
    ],

    # Battery and light
    "battery": [BATTERY, BATTERY_TIP, "M4.5 7 V9", "M6.75 7 V9", "M9 7 V9"],
    "battery-low": [BATTERY, BATTERY_TIP, "M4.5 7 V9"],
    "charging": [
        "M4 11.5 H3.5 A1.5 1.5 0 0 1 2 10 V6 A1.5 1.5 0 0 1 3.5 4.5 H4.5",
        "M9.5 4.5 H10 A1.5 1.5 0 0 1 11.5 6 V9", BATTERY_TIP,
        "M7.5 4 L5 8.25 H8.5 L6.5 12",
    ],
    "brightness": [
        "M8.75 10.8 A2.9 2.9 0 1 1 10.8 8.75",
        dot(8, 2.25, 0.9), dot(8, 13.75, 0.9), dot(2.25, 8, 0.9), dot(13.75, 8, 0.9),
        dot(3.95, 3.95, 0.9), dot(12.05, 3.95, 0.9), dot(3.95, 12.05, 0.9), dot(12.05, 12.05, 0.9),
    ],
    "sun": [
        "M8.75 10.8 A2.9 2.9 0 1 1 10.8 8.75",
        "M8 2 V2.6", "M8 13.4 V14", "M2 8 H2.6", "M13.4 8 H14",
        "M3.75 3.75 L4.2 4.2", "M12.25 3.75 L11.8 4.2", "M3.75 12.25 L4.2 11.8", "M12.25 12.25 L11.8 11.8",
    ],
    "moon": ["M10.3 13.4 A5.7 5.7 0 1 1 7 2.6 A5.2 5.2 0 0 0 13.6 9.2 A5.7 5.7 0 0 1 12.65 11.45"],
    "nightlight": [
        "M2 10.5 H14", "M5.5 13.5 H9", "M4.5 10.5 A3.5 3.5 0 0 1 11.5 10.5",
        "M8 2.5 V3.75", "M3 5.5 L3.9 6.4", "M13 5.5 L12.1 6.4",
    ],
    "candle": [
        "M8.8 14 H5 V8.5 H11 V11.9",
        "M8 2 C8.8 3.3 9.1 4 9.1 4.6 A1.1 1.1 0 0 1 6.9 4.6 C6.9 4 7.2 3.3 8 2 Z",
    ],

    # Time and alerts
    "bell": [BELL, "M7 14 H9"],
    "bell-off": [SLASH, "M6 2.8 A4 4 0 0 1 12 6.25 V9", "M8.4 11.5 H3 L4 9.75 V7.1", "M7 14 H9"],
    "calendar": [
        "M8.9 14 H4 A2 2 0 0 1 2 12 V5.5 A2 2 0 0 1 4 3.5 H12 A2 2 0 0 1 14 5.5 V12 A2 2 0 0 1 12 14",
        "M2 7.25 H14", "M5 2 V4", "M11 2 V4", dot(5.5, 10.5),
    ],
    "clock": [RING, "M8 4.75 V8 L10.25 9.5"],
    "timer": ["M4 2 H12", "M4 14 H12", "M4.75 2 V4.25 L8 8 L4.75 11.75 V14", "M11.25 2 V4.25 L8 8 L8.9 9.1", "M11.25 11.9 V14"],
    "stopwatch": ["M10.42 13.37 A5 5 0 1 1 12.46 11.27", "M6.5 2 H9.5", "M8 2 V4", "M8 6.5 V9"],
    "alarm": ["M10.23 12.94 A4.75 4.75 0 1 1 12.19 10.98", "M2 4.25 L4.25 2", "M14 4.25 L11.75 2", "M8 6.25 V8.75 L9.75 9.75"],

    # Hardware
    "cpu": [
        "M9.75 14 V12 H5.5 A1.5 1.5 0 0 1 4 10.5 V5.5 A1.5 1.5 0 0 1 5.5 4 H10.5 A1.5 1.5 0 0 1 12 5.5 V9.75 H14",
        "M6.25 2 V4", "M9.75 2 V4", "M2 6.25 H4", "M2 9.75 H4", "M12 6.25 H14", "M6.25 12 V14",
        dot(8, 8, 1.3),
    ],
    "gpu": [
        "M2 2.25 V13.75", "M9.4 11.75 H2",
        "M2 3.5 H12.5 A1.5 1.5 0 0 1 14 5 V10.25 A1.5 1.5 0 0 1 12.5 11.75",
        "M5 13.75 H7.5", "M8.25 5.6 A2 2 0 1 0 8.26 5.6 Z",
    ],
    "ram": [
        "M9.1 10 H2 V3.5 H14 V10 H12.2", "M5 6.25 V7.25", "M8 6.25 V7.25", "M11 6.25 V7.25",
        "M4 10 V12.5", "M7 10 V12.5", "M12.2 10 V12.5",
    ],
    "disk": [
        "M8.9 13 H3.5 A1.5 1.5 0 0 1 2 11.5 V8.5 L4 3 H12 L14 8.5 V11.5 A1.5 1.5 0 0 1 12.5 13",
        "M2 8.5 H14", dot(5, 10.75, 0.9),
    ],
    "net": ["M5 13 V3", "M2.25 5.75 L5 3 L7.75 5.75", "M11 3 V13", "M8.25 10.25 L11 13 L13.75 10.25"],
    "fan": [
        RING,
        "M8 8 C6.6 6.6 7 4.9 9 4.6", "M8 8 C9.9 7.5 11.2 8.7 10.4 10.6", "M8 8 C7.5 9.9 5.8 10.4 4.6 8.8",
    ],
    "temperature": [
        "M7.27 13.7 A3 3 0 0 1 4.25 8.56 V3.75 A1.75 1.75 0 0 1 7.75 3.75 V8.56 A3 3 0 0 1 8.99 11.26",
        dot(6, 11), "M11 3.5 H13.25", "M11 6.5 H12.25",
    ],

    # Files and editing
    "folder": ["M8.9 13 H4 A2 2 0 0 1 2 11 V4.5 A1.5 1.5 0 0 1 3.5 3 H6 L8 5 H12 A2 2 0 0 1 14 7 V11 A2 2 0 0 1 12 13"],
    "file": [
        "M7.9 14 H5 A1.5 1.5 0 0 1 3.5 12.5 V3.5 A1.5 1.5 0 0 1 5 2 H9 L12.5 5.5 V12.5 A1.5 1.5 0 0 1 11 14",
        "M9 2 V5.5 H12.5",
    ],
    "image": [WIDE_BOX, "M2 11 L5.5 7.5 L8.5 10.5", dot(10.5, 6.25, 1.1)],
    "link": [
        "M6.25 9.75 L9.75 6.25",
        "M7.5 4.5 L9.1 2.9 A2.83 2.83 0 0 1 13.1 6.9 L11.5 8.5",
        "M4.5 7.5 L2.9 9.1 A2.83 2.83 0 0 0 6.9 13.1 L8.5 11.5",
    ],
    "palette": [
        "M9 13.9 A5.98 5.98 0 1 1 14 8 C14 9.6 12.9 10.25 11.5 10.25 H10.25 C9.2 10.25 8.6 11 8.9 11.9",
        dot(5, 9), dot(6, 5.5), dot(9.75, 5.25),
    ],
    "picker": [
        "M7 4.5 L11.5 9", "M8.05 5.55 L10.85 2.75 A1.7 1.7 0 0 1 13.25 5.15 L10.45 7.95",
        "M8.05 5.55 L2.5 11.1 V13.5 H4.9 L7.2 11.2", "M10.45 7.95 L9.4 9",
    ],
    "clipboard": [
        "M8.4 14 H4.75 A1.75 1.75 0 0 1 3 12.25 V5 A1.75 1.75 0 0 1 4.75 3.25 H5.5",
        "M10.5 3.25 H11.25 A1.75 1.75 0 0 1 13 5 V12.25 A1.75 1.75 0 0 1 11.4 14",
        "M5.75 2 H10.25 V4.5 H5.75 Z", "M6 7.75 H10", "M6 10.5 H8",
    ],
    "pin": ["M5 2 H11", "M8.5 9.25 H4 L6 6 V2", "M10 2 V6 L12 9.25", "M8 9.25 V14"],
    "unpin": [SLASH, "M6 2 H11", "M10 2 V6 L11 7.6", "M4 9.25 H6.1", "M8 11.2 V14"],
    "trash": ["M2.5 4.25 H13.5", "M6 2 H10", "M8.2 14 H5.9 A1.5 1.5 0 0 1 4.4 12.6 L3.75 4.25", "M12.25 4.25 L11.6 12.6 A1.5 1.5 0 0 1 11.2 13.5"],
    "copy": [
        "M9.4 14 H7.5 A1.5 1.5 0 0 1 6 12.5 V7.5 A1.5 1.5 0 0 1 7.5 6 H12.5 A1.5 1.5 0 0 1 14 7.5 V12.5 A1.5 1.5 0 0 1 12.5 14",
        "M3 10 A1.5 1.5 0 0 1 2 8.6 V3.5 A1.5 1.5 0 0 1 3.5 2 H8.6 A1.5 1.5 0 0 1 10 3",
    ],
    "edit": ["M7.4 10.9 L5.25 13 L2 14 L3 10.75 L10.6 3.1 A1.7 1.7 0 0 1 12.9 5.4 L9.6 8.7", "M10 14 H14"],

    # Media
    "play": ["M7 11.55 L4.5 13 V3 L13 8 L9.7 9.95"],
    "pause": ["M5.25 3.5 V12.5", "M10.75 3.5 V12.5"],
    "next": ["M5 11.65 L3 13 V3 L10.5 8 L7.6 9.95", "M13 3.5 V12.5"],
    "previous": ["M13 8 V3 L5.5 8 L13 13 V11.2", "M3 3.5 V12.5"],
    "headphones": [
        "M2 10 H4 A1 1 0 0 1 5 11 V12.5 A1 1 0 0 1 4 13.5 H3.5 A1.5 1.5 0 0 1 2 12 V8.5 A6 6 0 0 1 14 8.5 V11",
        "M14 10 H12 A1 1 0 0 0 11 11 V12.5 A1 1 0 0 0 12 13.5",
    ],
    "speaker": [
        "M7.9 14 H5 A1.5 1.5 0 0 1 3.5 12.5 V3.5 A1.5 1.5 0 0 1 5 2 H11 A1.5 1.5 0 0 1 12.5 3.5 V12.5 A1.5 1.5 0 0 1 11 14",
        "M8 7.5 A2 2 0 1 0 8.01 7.5 Z", dot(8, 4.75, 0.9),
    ],

    # Devices and places
    "keyboard": [
        "M8.9 12.5 H3.75 A1.75 1.75 0 0 1 2 10.75 V5.25 A1.75 1.75 0 0 1 3.75 3.5 H12.25 A1.75 1.75 0 0 1 14 5.25 V10.75 A1.75 1.75 0 0 1 12.25 12.5",
        dot(5, 6.5, 0.9), dot(8, 6.5, 0.9), dot(11, 6.5, 0.9), "M6 9.5 H10",
    ],
    "monitor": [SCREEN, "M5.5 14 H10.5"],
    "coffee": [
        "M5.9 13.5 H4.5 A2 2 0 0 1 2.5 11.5 V6.25 H11 V11.5 A2 2 0 0 1 9 13.5",
        "M11 7.5 H12 A1.9 1.9 0 0 1 12 11.3 H11", "M5.25 2 V3.5", "M8.25 2 V3.5",
    ],
    "window": [WIDE_BOX, "M2 6.25 H14"],
    "workspace": [WIDE_BOX, "M6.25 3 V13", "M6.25 7.75 H14"],
    "terminal": [WIDE_BOX, "M5 6 L7 8 L5 10", "M9 9.75 H11"],
    "globe": [RING, "M2.25 8 H13.75", "M8 2 C4.75 5.5 4.75 10.5 8 14", "M8 2 C10.2 4.4 10.9 7.4 10.1 10.25"],
    "puzzle": [
        "M6.6 14 H3 A1 1 0 0 1 2 13 V5 H5.1 A1.75 1.75 0 1 1 7.9 5 H11 V8.1 A1.75 1.75 0 1 1 11 10.9 V13 A1 1 0 0 1 10 14 H9.7",
    ],

    # Messages and small helpers
    "info": [RING, dot(8, 5), "M8 7.75 V11"],
    "warning": ["M8.9 13.25 H3 A1 1 0 0 1 2.15 11.75 L7.1 3 A1 1 0 0 1 8.9 3 L13.85 11.75 A1 1 0 0 1 13 13.25", "M8 6 V8.5", dot(8, 10.9, 0.9)],
    "error": ["M9 13.8 H5.6 L2.2 10.4 V5.6 L5.6 2.2 H10.4 L13.8 5.6 V10.4 L12 12.2", "M6.25 6.25 L9.75 9.75", "M9.75 6.25 L6.25 9.75"],
    "download": ["M8 2 V10", "M4.75 6.75 L8 10 L11.25 6.75", "M2.5 11 V12 A2 2 0 0 0 4.5 14 H8.4", "M13.5 11 V12 A2 2 0 0 1 11.5 14"],
    "upload": ["M8 10 V2", "M4.75 5.25 L8 2 L11.25 5.25", "M2.5 11 V12 A2 2 0 0 0 4.5 14 H8.4", "M13.5 11 V12 A2 2 0 0 1 11.5 14"],
    "refresh": [
        "M2.55 7.25 A5.5 5.5 0 0 1 12.33 4.6", "M12.75 2 V5 H9.75",
        "M13.45 8.75 A5.5 5.5 0 0 1 3.67 11.4", "M3.25 14 V11 H6.25",
    ],
    "star": ["M8 11.4 L4.3 13.6 L5.24 9.4 L2 6.55 L6.3 6.15 L8 2.2 L9.7 6.15 L14 6.55 L10.76 9.4 L11.3 11.9"],
    "eye": [
        "M9 12.4 C5.8 12.8 3.4 10.9 2 8 C3.3 5.3 5.4 3.6 8 3.6 C10.6 3.6 12.7 5.3 14 8 C13.5 9.1 12.8 10 12 10.8",
        dot(8, 8, 1.8),
    ],
    "eye-off": [
        SLASH, "M6.9 3.75 C9.9 3.1 12.5 4.9 14 8 C13.7 8.6 13.4 9.1 13 9.6",
        "M3.1 6.3 C2.7 6.8 2.3 7.4 2 8 C3.5 11 6 12.9 9.2 12.35",
    ],
    "emoji": [RING, dot(5.9, 6.4), dot(10.1, 6.4), "M5.5 9.4 A3 3 0 0 0 10.5 9.4"],
    "calculator": [
        "M8.4 14 H4.75 A1.75 1.75 0 0 1 3 12.25 V3.75 A1.75 1.75 0 0 1 4.75 2 H11.25 A1.75 1.75 0 0 1 13 3.75 V12.25 A1.75 1.75 0 0 1 11.4 14",
        "M6 5 H10", dot(5.9, 8.25, 0.9), dot(10.1, 8.25, 0.9), dot(5.9, 11, 0.9), dot(10.1, 11, 0.9),
    ],
    # ---- Screenshots, drawing and extras
    "record": [RING, dot(8, 8, 2.5)],
    "phone": ["M8.9 14 H6 A1.5 1.5 0 0 1 4.5 12.5 V3.5 A1.5 1.5 0 0 1 6 2 H10 A1.5 1.5 0 0 1 11.5 3.5 V12.5 A1.5 1.5 0 0 1 11.4 13", "M7.25 4.25 H8.75"],
    "usb": ["M8.4 14 H6 A1.5 1.5 0 0 1 4.5 12.5 V6.5 H11.5 V12.5 A1.5 1.5 0 0 1 11.2 13.4", "M6 6.5 V2 H10 V6.5", dot(8, 9.75, 0.9)],
    "note": ["M8.5 13.5 H4 A1.5 1.5 0 0 1 2.5 12 V4 A1.5 1.5 0 0 1 4 2.5 H12 A1.5 1.5 0 0 1 13.5 4 V9 L9.5 13.2", "M5.5 6 H10.5", "M5.5 9 H8"],
    "game": ["M9.4 10.5 H6.2 L4.6 12.2 A1.6 1.6 0 0 1 2 11 L2.6 6.6 A2.6 2.6 0 0 1 5.2 4.5 H10.8 A2.6 2.6 0 0 1 13.4 6.6 L14 11 A1.6 1.6 0 0 1 11.6 12.3", "M5.75 6.5 V8.5", "M4.75 7.5 H6.75", dot(10.5, 7.5, 0.9)],
    "crop": ["M4.5 2 V11.5 H9", "M11.6 11.5 H14", "M2 4.5 H11.5 V14"],
    "arrow": ["M3 13 L12.5 3.5", "M6.5 3 H13 V9"],
    "square": ["M8.9 13 H3 V3 H13 V11"],
    "text": ["M3 5 V3 H13 V5", "M8 3 V13", "M6 13 H10"],
    "blur": [dot(4, 4, 1.2), dot(8, 4, 1.2), dot(12, 4, 1.2), dot(4, 8, 1.2), dot(8, 8, 1.2), dot(12, 8, 0.7), dot(4, 12, 1.2), dot(8, 12, 0.7), dot(12, 12, 0.5)],
    "qr": ["M2.5 2.5 H6.5 V6.5 H2.5 Z", "M9.5 2.5 H13.5 V6.5 H9.5 Z", "M2.5 9.5 H6.5 V13.5 H2.5 Z", "M9.5 9.5 V11", "M13.5 9.5 V11.5 H11.5", "M9.5 13.5 H10", "M13.5 13.5 V13.6"],
    "ruler": ["M8.9 11 H2 V5 H14 V11 H11.8", "M4.75 5 V7.25", "M7.5 5 V8.25", "M10.25 5 V7.25"],
    "dice": ["M4.5 2.5 H11.5 A2 2 0 0 1 13.5 4.5 V11.5 A2 2 0 0 1 11.5 13.5 H4.5 A2 2 0 0 1 2.5 11.5 V4.5 A2 2 0 0 1 4.5 2.5 Z", dot(5.6, 5.6, 0.9), dot(8, 8, 0.9), dot(10.4, 10.4, 0.9)],
    "undo": ["M5 3 L2.5 5.5 L5 8", "M2.5 5.5 H9.5 A4 4 0 0 1 9.5 13.5 H6"],
    "pen": ["M2.5 13.5 C5 9 6 13 8 10.5 C10 8 8.5 6.5 6.5 8 C4 10 10 5 13.5 2.5"],
    "layout": [WIDE_BOX, "M6 3 V13", "M10 3 V9.5"],
    "chart": ["M2.5 13.5 H9", "M11.6 13.5 H13.5", "M4.25 10.5 V8", "M8 10.5 V3", "M11.75 10.5 V6"],
}


def make_markup(shapes):
    """Turn one icon's list of shapes into SVG tags.

    Dots use the word COLOR, which gets swapped for a real colour later.
    """
    tags = []
    for shape in shapes:
        if isinstance(shape, str):
            tags.append('<path d="%s"/>' % shape)
        elif "faint" in shape:
            tags.append('<path d="%s" stroke-opacity="0.35"/>' % shape["faint"])
        else:
            tags.append(
                '<circle cx="%g" cy="%g" r="%g" fill="COLOR" stroke="none"/>'
                % (shape["x"], shape["y"], shape["r"])
            )
    return "".join(tags)


def make_svg(markup):
    """Wrap the markup so it works as a normal SVG file."""
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16">'
        '<g fill="none" stroke="currentColor" stroke-width="1.5"'
        ' stroke-linecap="round" stroke-linejoin="round">'
        + markup.replace("COLOR", "currentColor")
        + "</g></svg>\n"
    )


def make_js(all_markup):
    """Build the text of IconData.js."""
    lines = [
        ".pragma library",
        "",
        "// Made by tools/make_icons.py. Change the drawings there, not here.",
        "// Put the markup inside a <g> that sets the stroke, and swap COLOR for a real colour.",
        "var paths = {",
    ]
    entries = []
    for name, markup in all_markup.items():
        # json.dumps adds the quotes and escapes the ones inside
        entries.append("    %s: %s" % (json.dumps(name), json.dumps(markup)))
    lines.append(",\n".join(entries))
    lines.append("};")
    return "\n".join(lines) + "\n"


def main():
    SVG_FOLDER.mkdir(parents=True, exist_ok=True)
    JS_FILE.parent.mkdir(parents=True, exist_ok=True)

    # Clear out old files so a renamed icon doesn't leave its old copy behind
    for old_file in SVG_FOLDER.glob("*.svg"):
        old_file.unlink()

    all_markup = {}
    for name, shapes in ICONS.items():
        markup = make_markup(shapes)
        all_markup[name] = markup
        (SVG_FOLDER / (name + ".svg")).write_text(make_svg(markup))

    JS_FILE.write_text(make_js(all_markup))
    print("Wrote %d icons to %s" % (len(ICONS), SVG_FOLDER))
    print("Wrote %s" % JS_FILE)


if __name__ == "__main__":
    main()
