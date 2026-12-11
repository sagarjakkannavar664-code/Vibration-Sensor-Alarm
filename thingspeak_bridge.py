"""Serial-to-ThingSpeak bridge for the Arduino Uno Vibration Sensor Alarm.

Reads vibration trigger events ('1') over USB Serial from the Arduino Uno
and publishes Field 1 (vibration state: 0 or 1) and Field 2 (event count)
to ThingSpeak Channel 3617287 (https://thingspeak.com/channels/3617287)
every 15+ seconds (ThingSpeak free-tier limit).
"""

import os
import time
import urllib.parse
import urllib.request

try:
    import serial
except ImportError as exc:
    raise SystemExit("Install pyserial first: pip install pyserial") from exc

SERIAL_PORT = os.environ.get("ARDUINO_PORT", "COM3")
BAUD_RATE = 9600
THINGSPEAK_CHANNEL_ID = "3617287"
THINGSPEAK_WRITE_KEY = os.environ.get("THINGSPEAK_WRITE_KEY", "YOUR_WRITE_API_KEY")
UPDATE_INTERVAL_SEC = 16


def send_to_thingspeak(write_key: str, detected: int, count: int) -> str:
    """Send vibration state and event count to ThingSpeak."""
    params = urllib.parse.urlencode({
        "api_key": write_key,
        "field1": detected,
        "field2": count,
    })
    url = f"https://api.thingspeak.com/update?{params}"
    with urllib.request.urlopen(url, timeout=10) as resp:
        return resp.read().decode("utf-8").strip()


def main() -> None:
    if THINGSPEAK_WRITE_KEY == "YOUR_WRITE_API_KEY":
        raise SystemExit(
            "Set THINGSPEAK_WRITE_KEY env var (or replace YOUR_WRITE_API_KEY)."
        )

    event_count = 0
    last_sent = time.monotonic()

    with serial.Serial(SERIAL_PORT, BAUD_RATE, timeout=0.5) as ser:
        print(
            f"Listening on {SERIAL_PORT} at {BAUD_RATE} baud -> "
            f"ThingSpeak Channel {THINGSPEAK_CHANNEL_ID}..."
        )
        while True:
            line = ser.readline().decode("utf-8", errors="ignore").strip()
            if line == "1":
                event_count += 1
                print(f"Vibration detected! (events since last upload: {event_count})")

            now = time.monotonic()
            if now - last_sent >= UPDATE_INTERVAL_SEC:
                detected = 1 if event_count > 0 else 0
                entry_id = send_to_thingspeak(
                    THINGSPEAK_WRITE_KEY, detected, event_count
                )
                print(
                    f"ThingSpeak updated (entry={entry_id}, "
                    f"field1={detected}, field2={event_count})"
                )
                event_count = 0
                last_sent = now


if __name__ == "__main__":
    main()
