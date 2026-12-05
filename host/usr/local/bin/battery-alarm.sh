#!/bin/bash

BATTERY="/sys/class/power_supply/BAT0"
SHUTDOWN_AT=5
low_readings=0

while true; do
    capacity=$(cat "$BATTERY/capacity")
    status=$(cat "$BATTERY/status")

    if [[ "$status" == "Discharging" && "$capacity" -le "$SHUTDOWN_AT" ]]; then
        low_readings=$((low_readings + 1))
        if [[ "$low_readings" -ge 3 ]]; then
            logger -t battery-alarm "battery at ${capacity}%, shutting down"
            beep -f 600 -l 1000
            systemctl poweroff
            exit 0
        fi
    else
        low_readings=0
    fi

    if [[ "$status" == "Discharging" && "$capacity" -lt 10 ]]; then
        beep -f 1000 -l 300
        sleep 3
    else
        sleep 5
    fi
done
