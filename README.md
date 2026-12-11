# Vibration Sensor Alarm (Arduino Uno + ThingSpeak)

## Hardware Setup
- **Board:** Arduino Uno (connected via USB to laptop)
- **Vibration Sensor:** SW-420 DO -> Pin `A5` (`sensorPin`), VCC -> `5V`, GND -> `GND`
- **Buzzer:** Positive -> Pin `11` (`buzzerPin`), Negative -> `GND`

## Files
- `vibration_sensor_alarm.ino` — Arduino sketch that beeps the buzzer 10 times when vibration is detected on `A5` and logs `1` over Serial (`9600` baud).
- `thingspeak_bridge.py` — Python USB-Serial bridge that reads vibration events from the Arduino Uno and updates ThingSpeak every 16 seconds (`field1`: vibration detected `0`/`1`, `field2`: event count).

## ThingSpeak Dashboard
- **Channel ID:** `3617287`
- **Public Dashboard:** https://thingspeak.com/channels/3617287

## Running the ThingSpeak Bridge
```powershell
pip install pyserial
$env:ARDUINO_PORT = "COM3"
$env:THINGSPEAK_WRITE_KEY = "YOUR_WRITE_API_KEY"
python thingspeak_bridge.py
```
