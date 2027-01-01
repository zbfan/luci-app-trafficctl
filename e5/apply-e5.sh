#!/bin/sh
# Apply the E5 adaptations to an already installed trafficctl package.
# Run from the repository root on the router (or set SRC to the directory
# holding the adapted ucode files).
#
# Backs up the originals to /tmp/tc_e5_backup/ and reloads rpcd so that the
# LuCI ubus plugin picks up the new modules without logging users out.
set -e

SRC="${SRC:-trafficctl/files/usr/share/ucode/trafficctl}"
DST="/usr/share/ucode/trafficctl"
BK="/tmp/tc_e5_backup"
FILES="conntrack.uc net.uc notify.uc report.uc portfw.uc"

[ -d "$DST" ] || { echo "trafficctl backend not installed at $DST" >&2; exit 1; }
mkdir -p "$BK"

for f in $FILES; do
	[ -f "$SRC/$f" ] || { echo "missing $SRC/$f" >&2; exit 1; }
	if [ -f "$DST/$f" ] && [ ! -f "$BK/$f" ]; then
		cp "$DST/$f" "$BK/$f"
	fi
	cp "$SRC/$f" "$DST/$f"
	echo "installed $f"
done

/etc/init.d/rpcd reload
echo "E5 adaptation applied. Verify with: trafficctl summary"
