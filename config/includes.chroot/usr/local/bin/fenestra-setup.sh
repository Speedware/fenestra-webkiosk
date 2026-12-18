#!/bin/bash
setfont LatArCyrHeb-16 2>/dev/null || true

READ_CONF=/etc/kiosk/kiosk.conf
[ -f "$READ_CONF" ] || READ_CONF=/etc/kiosk/kiosk.conf.default
. "$READ_CONF" 2>/dev/null

URL="${KIOSK_URL:-https://example.com}"
INTERVAL="${REFRESH_INTERVAL_MINUTES:-10}"
ORIENTATION="${SCREEN_ORIENTATION:-normal}"
PUSH_URL="${UPTIME_KUMA_PUSH_URL:-}"
PUSH_INTERVAL="${UPTIME_KUMA_PUSH_INTERVAL_SECONDS:-60}"

BACKTITLE="Fenestra — настройка веб-киоска"
STEP=1

while [ "$STEP" -le 5 ]; do
	case "$STEP" in
	1)
		VALUE=$(whiptail --backtitle "$BACKTITLE" --title "Адрес сайта" --nocancel \
			--inputbox "Ссылка, которую будет показывать киоск:" 10 70 "$URL" 3>&1 1>&2 2>&3)
		RC=$?
		URL="$VALUE"
		;;
	2)
		VALUE=$(whiptail --backtitle "$BACKTITLE" --title "Интервал обновления" \
			--ok-button "Далее" --cancel-button "Назад" \
			--inputbox "Через сколько минут простоя обновлять страницу:" 10 70 "$INTERVAL" 3>&1 1>&2 2>&3)
		RC=$?
		[ "$RC" -eq 0 ] && INTERVAL="$VALUE"
		;;
	3)
		VALUE=$(whiptail --backtitle "$BACKTITLE" --title "Ориентация экрана" \
			--ok-button "Далее" --cancel-button "Назад" --menu \
			"Выберите ориентацию:" 16 70 4 \
			"normal" "Горизонтально" \
			"left" "Вертикально (поворот влево)" \
			"right" "Вертикально (поворот вправо)" \
			"inverted" "Горизонтально, вверх ногами" \
			3>&1 1>&2 2>&3)
		RC=$?
		[ "$RC" -eq 0 ] && ORIENTATION="$VALUE"
		;;
	4)
		VALUE=$(whiptail --backtitle "$BACKTITLE" --title "Uptime Kuma" \
			--ok-button "Далее" --cancel-button "Назад" \
			--inputbox "Ссылка push-монитора (пусто — не использовать):" 10 70 "$PUSH_URL" 3>&1 1>&2 2>&3)
		RC=$?
		[ "$RC" -eq 0 ] && PUSH_URL="$VALUE"
		;;
	5)
		VALUE=$(whiptail --backtitle "$BACKTITLE" --title "Интервал push-монитора" \
			--ok-button "Готово" --cancel-button "Назад" \
			--inputbox "Как часто слать heartbeat в Uptime Kuma, сек:" 10 70 "$PUSH_INTERVAL" 3>&1 1>&2 2>&3)
		RC=$?
		[ "$RC" -eq 0 ] && PUSH_INTERVAL="$VALUE"
		;;
	esac

	if [ "$RC" -eq 0 ]; then
		STEP=$((STEP + 1))
	elif [ "$STEP" -gt 1 ]; then
		STEP=$((STEP - 1))
	fi
done

mkdir -p /etc/kiosk
cat >/etc/kiosk/kiosk.conf <<EOF
KIOSK_URL="${URL}"
REFRESH_INTERVAL_MINUTES=${INTERVAL}
SCREEN_ORIENTATION="${ORIENTATION}"
UPTIME_KUMA_PUSH_URL="${PUSH_URL}"
UPTIME_KUMA_PUSH_INTERVAL_SECONDS=${PUSH_INTERVAL}
EOF

whiptail --backtitle "$BACKTITLE" --infobox "Киоск настроен." 6 40
sleep 1

exit 0
