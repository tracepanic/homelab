#!/bin/bash

BATTERY="/sys/class/power_supply/BAT0"

while true; do
    capacity=$(cat "$BATTERY/capacity")
    status=$(cat "$BATTERY/status")

    if [[ "$status" == "Discharging" && "$capacity" -lt 10 ]]; then
        # Short warning beep
        beep -f 1000 -l 300

        # Silence between beeps
        sleep 3
    else
        sleep 5
    fi
done
