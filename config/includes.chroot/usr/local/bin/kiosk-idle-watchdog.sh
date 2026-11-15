#!/bin/bash
CONF=/etc/kiosk/kiosk.conf
LOG=/var/log/kiosk/watchdog.log
STATE=/run/kiosk
LAST_RELOAD_FILE="$STATE/last-reload"

mkdir -p "$STATE" /var/log/kiosk
[ -f "$LAST_RELOAD_FILE" ] || date +%s >"$LAST_RELOAD_FILE"

while true; do
	. "$CONF" 2>/dev/null

	interval_sec=$((${REFRESH_INTERVAL_MINUTES:-10} * 60))
	idle_ms=$(xprintidle 2>/dev/null || echo 0)
	idle_sec=$((idle_ms / 1000))
	last_reload=$(cat "$LAST_RELOAD_FILE" 2>/dev/null || echo 0)
	now=$(date +%s)
	since_reload=$((now - last_reload))

	if [ "$idle_sec" -ge "$interval_sec" ] && [ "$since_reload" -ge "$interval_sec" ]; then
		if /usr/local/bin/kiosk-reload; then
			echo "$now" >"$LAST_RELOAD_FILE"
			echo "$(date -Iseconds) reload triggered (idle=${idle_sec}s interval=${interval_sec}s)" >>"$LOG"
		fi
	fi

	sleep 5
done
