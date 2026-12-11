<#
.SYNOPSIS
    Zero-install PowerShell Serial-to-ThingSpeak bridge for Arduino Uno.
.DESCRIPTION
    Reads vibration events ('1') over USB Serial from the Arduino Uno and
    publishes Field 1 (vibration detected: 0/1) and Field 2 (event count) to
    ThingSpeak Channel 3617287 (https://thingspeak.com/channels/3617287).
#>

param(
    [string]$Port = $(if ($env:ARDUINO_PORT) { $env:ARDUINO_PORT } else { "COM3" }),
    [string]$WriteKey = $env:THINGSPEAK_WRITE_KEY,
    [int]$BaudRate = 9600,
    [int]$IntervalSeconds = 16
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

if ([string]::IsNullOrWhiteSpace($WriteKey) -or $WriteKey -eq "YOUR_WRITE_API_KEY") {
    $WriteKey = Read-Host "Enter your ThingSpeak Write API Key (Channel 3617287)"
}

if ([string]::IsNullOrWhiteSpace($WriteKey)) {
    throw "A ThingSpeak Write API Key is required."
}

$serial = New-Object System.IO.Ports.SerialPort $Port, $BaudRate, ([System.IO.Ports.Parity]::None), 8, ([System.IO.Ports.StopBits]::One)
$serial.ReadTimeout = 500
$serial.DtrEnable = $true

$eventCount = 0
$lastSent = Get-Date

try {
    $serial.Open()
    Write-Host "Listening on $Port at $BaudRate baud -> ThingSpeak Channel 3617287 (Ctrl+C to stop)..."

    while ($true) {
        try {
            $line = $serial.ReadLine().Trim()
            if ($line -eq "1") {
                $eventCount++
                Write-Host "Vibration detected! (events since last upload: $eventCount)"
            }
        }
        catch [System.TimeoutException] {
            # Normal when no serial line arrived within 500 ms
        }

        $now = Get-Date
        if (($now - $lastSent).TotalSeconds -ge $IntervalSeconds) {
            $detected = if ($eventCount -gt 0) { 1 } else { 0 }
            $uri = "https://api.thingspeak.com/update?api_key=$([uri]::EscapeDataString($WriteKey))&field1=$detected&field2=$eventCount"
            $entryId = Invoke-RestMethod -Uri $uri -Method Get -TimeoutSec 10
            Write-Host "ThingSpeak updated (entry=$entryId, field1=$detected, field2=$eventCount)"
            $eventCount = 0
            $lastSent = $now
        }
    }
}
finally {
    if ($serial.IsOpen) {
        $serial.Close()
    }
    $serial.Dispose()
}
