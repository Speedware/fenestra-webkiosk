#!/bin/bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
	echo "Запускать от root" >&2
	exit 1
fi

DEVICE="${1:?Использование: $0 /dev/sdX}"

echo "Устройство: $DEVICE"
lsblk "$DEVICE"
read -rp "Это ПРАВИЛЬНОЕ устройство флешки? Все данные в новом разделе будут уничтожены. Введите YES для продолжения: " CONFIRM
[ "$CONFIRM" = "YES" ] || {
	echo "Отменено"
	exit 1
}

FREE_LINE=$(parted -sm "$DEVICE" unit MiB print free | tail -n1)
if [[ "$FREE_LINE" != *"free"* ]]; then
	echo "Не найдено свободного места на устройстве" >&2
	exit 1
fi
START=$(echo "$FREE_LINE" | cut -d: -f2)

parted -s "$DEVICE" mkpart primary ext4 "$START" 100%
partprobe "$DEVICE"
sleep 1

PART=$(lsblk -lnpo NAME "$DEVICE" | tail -n1)
mkfs.ext4 -L persistence "$PART"

MNT=$(mktemp -d)
mount "$PART" "$MNT"
cat >"$MNT/persistence.conf" <<'EOF'
/etc/kiosk union
/var/log/kiosk union
/etc/NetworkManager/system-connections union
EOF
umount "$MNT"
rmdir "$MNT"

echo "Готово. Раздел persistence создан на $PART"
