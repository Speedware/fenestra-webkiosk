#!/bin/bash
CONF=/etc/kiosk/kiosk.conf

while true; do
	. "$CONF" 2>/dev/null

	if [ -n "$UPTIME_KUMA_PUSH_URL" ]; then
		curl -fsS --max-time 10 "$UPTIME_KUMA_PUSH_URL" >/dev/null 2>&1
	fi

	sleep "${UPTIME_KUMA_PUSH_INTERVAL_SECONDS:-60}"
done
