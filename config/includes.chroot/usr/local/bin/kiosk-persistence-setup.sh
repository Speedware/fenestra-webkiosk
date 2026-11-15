#!/bin/bash
set -uo pipefail

LOG=/var/log/kiosk-persistence-setup.log
log() { echo "$(date -Iseconds) $*" >>"$LOG"; }

if blkid -L persistence >/dev/null 2>&1; then
	log "persistence partition already exists, skipping"
	exit 0
fi

MEDIUM_SRC=$(findmnt -n -o SOURCE /run/live/medium 2>/dev/null || true)
if [ -z "$MEDIUM_SRC" ]; then
	log "live medium not found, skipping persistence setup"
	exit 0
fi

DISK_NAME=$(lsblk -no PKNAME "$MEDIUM_SRC" 2>/dev/null | head -n1)
if [ -z "$DISK_NAME" ]; then
	log "could not determine parent disk of $MEDIUM_SRC"
	exit 0
fi
DISK="/dev/$DISK_NAME"

FREE_LINE=$(parted -sm "$DISK" unit MiB print free 2>/dev/null | tail -n1)
if [[ "$FREE_LINE" != *"free"* ]]; then
	log "no free space on $DISK for persistence partition"
	exit 0
fi

START=$(echo "$FREE_LINE" | cut -d: -f2)
FREE_SIZE=$(echo "$FREE_LINE" | cut -d: -f4 | tr -d 'MiB')
if [ -n "$FREE_SIZE" ] && awk "BEGIN{exit !($FREE_SIZE < 64)}"; then
	log "free space too small (${FREE_SIZE} MiB) for persistence partition"
	exit 0
fi

log "creating persistence partition on $DISK starting at $START"
parted -s "$DISK" mkpart primary ext4 "$START" 100%
partprobe "$DISK" 2>/dev/null || true
udevadm settle 2>/dev/null || true
sleep 1

PART=$(lsblk -lnpo NAME "$DISK" | tail -n1)
mkfs.ext4 -F -L persistence "$PART"

MNT=$(mktemp -d)
mount "$PART" "$MNT"
cat >"$MNT/persistence.conf" <<'EOF'
/etc/kiosk union
/var/log/kiosk union
/etc/NetworkManager/system-connections union
EOF
umount "$MNT"
rmdir "$MNT"

log "persistence partition created on $PART, rebooting to activate"
systemctl reboot
