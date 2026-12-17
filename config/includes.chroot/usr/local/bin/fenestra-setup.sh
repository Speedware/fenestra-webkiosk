#!/bin/bash
setfont LatArCyrHeb-16 2>/dev/null || true

READ_CONF=/etc/kiosk/kiosk.conf
[ -f "$READ_CONF" ] || READ_CONF=/etc/kiosk/kiosk.conf.default
. "$READ_CONF" 2>/dev/null

KIOSK_URL="${KIOSK_URL:-https://example.com}"
REFRESH_INTERVAL_MINUTES="${REFRESH_INTERVAL_MINUTES:-10}"
SCREEN_ORIENTATION="${SCREEN_ORIENTATION:-normal}"
UPTIME_KUMA_PUSH_URL="${UPTIME_KUMA_PUSH_URL:-}"
UPTIME_KUMA_PUSH_INTERVAL_SECONDS="${UPTIME_KUMA_PUSH_INTERVAL_SECONDS:-60}"

BACKTITLE="Fenestra — настройка веб-киоска"

NEW_URL=$(whiptail --backtitle "$BACKTITLE" --title "Адрес сайта" \
	--inputbox "Ссылка, которую будет показывать киоск:" 10 70 "$KIOSK_URL" 3>&1 1>&2 2>&3) || NEW_URL="$KIOSK_URL"

NEW_INTERVAL=$(whiptail --backtitle "$BACKTITLE" --title "Интервал обновления" \
	--inputbox "Через сколько минут простоя обновлять страницу:" 10 70 "$REFRESH_INTERVAL_MINUTES" 3>&1 1>&2 2>&3) || NEW_INTERVAL="$REFRESH_INTERVAL_MINUTES"

NEW_ORIENTATION=$(whiptail --backtitle "$BACKTITLE" --title "Ориентация экрана" --menu \
	"Выберите ориентацию:" 16 70 4 \
	"normal" "Горизонтально" \
	"left" "Вертикально (поворот влево)" \
	"right" "Вертикально (поворот вправо)" \
	"inverted" "Горизонтально, вверх ногами" \
	3>&1 1>&2 2>&3) || NEW_ORIENTATION="$SCREEN_ORIENTATION"

NEW_PUSH_URL=$(whiptail --backtitle "$BACKTITLE" --title "Uptime Kuma" \
	--inputbox "Ссылка push-монитора (пусто — не использовать):" 10 70 "$UPTIME_KUMA_PUSH_URL" 3>&1 1>&2 2>&3) || NEW_PUSH_URL="$UPTIME_KUMA_PUSH_URL"

NEW_PUSH_INTERVAL=$(whiptail --backtitle "$BACKTITLE" --title "Интервал push-монитора" \
	--inputbox "Как часто слать heartbeat в Uptime Kuma, сек:" 10 70 "$UPTIME_KUMA_PUSH_INTERVAL_SECONDS" 3>&1 1>&2 2>&3) || NEW_PUSH_INTERVAL="$UPTIME_KUMA_PUSH_INTERVAL_SECONDS"

mkdir -p /etc/kiosk
cat >/etc/kiosk/kiosk.conf <<EOF
KIOSK_URL="${NEW_URL}"
REFRESH_INTERVAL_MINUTES=${NEW_INTERVAL}
SCREEN_ORIENTATION="${NEW_ORIENTATION}"
UPTIME_KUMA_PUSH_URL="${NEW_PUSH_URL}"
UPTIME_KUMA_PUSH_INTERVAL_SECONDS=${NEW_PUSH_INTERVAL}
EOF

whiptail --backtitle "$BACKTITLE" --title "Готово" --msgbox "Настройки сохранены. Киоск запускается..." 8 60

exit 0
