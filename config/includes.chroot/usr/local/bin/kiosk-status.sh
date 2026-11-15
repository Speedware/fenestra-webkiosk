#!/bin/bash
CONF=/etc/kiosk/kiosk.conf
. "$CONF" 2>/dev/null

IDLE_MS=$(DISPLAY=:0 XAUTHORITY=/home/kiosk/.Xauthority xprintidle 2>/dev/null || echo 0)
IDLE_SEC=$((IDLE_MS / 1000))
LAST_RELOAD=$(cat /run/kiosk/last-reload 2>/dev/null || echo 0)
CHROMIUM_PID=$(pgrep -u kiosk -f "chromium.*--kiosk" | head -n1)
IP=$(hostname -I 2>/dev/null | awk '{print $1}')

cat <<EOF
URL: ${KIOSK_URL}
Обновление: каждые ${REFRESH_INTERVAL_MINUTES} мин простоя
Chromium: $([ -n "$CHROMIUM_PID" ] && echo "работает (pid $CHROMIUM_PID)" || echo "НЕ ЗАПУЩЕН")
Простой: ${IDLE_SEC} сек
Последнее обновление страницы: $(date -d @"$LAST_RELOAD" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo "н/д")
Uptime системы: $(uptime -p)
IP: ${IP}
EOF
