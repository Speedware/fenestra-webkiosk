#!/bin/bash
CONF=/etc/kiosk/kiosk.conf
LOG=/var/log/kiosk/watchdog.log
STATE=/run/kiosk
RELOADED_FLAG="$STATE/reloaded-this-idle"

mkdir -p "$STATE" /var/log/kiosk

while true; do
	. "$CONF" 2>/dev/null

	interval_sec=$((${REFRESH_INTERVAL_MINUTES:-10} * 60))
	idle_ms=$(xprintidle 2>/dev/null || echo 0)
	idle_sec=$((idle_ms / 1000))

	if [ "$idle_sec" -lt "$interval_sec" ]; then
		rm -f "$RELOADED_FLAG"
	elif [ ! -f "$RELOADED_FLAG" ]; then
		if /usr/local/bin/kiosk-reload; then
			touch "$RELOADED_FLAG"
			echo "$(date -Iseconds) reload triggered (idle=${idle_sec}s interval=${interval_sec}s)" >>"$LOG"
		fi
	fi

	sleep 5
done
