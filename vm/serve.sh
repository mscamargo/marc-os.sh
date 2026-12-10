#!/usr/bin/env bash
# Serve install.sh and a snapshot of this repo to VM guests.
# A QEMU user-network guest reaches it at http://10.0.2.2:8000 (bound to
# localhost only, so nothing is exposed to your LAN and the firewall is untouched).
#
#   vm/serve.sh                      # for a normal, interactive install
#   MARC_PASSWORD=xxx vm/serve.sh    # also serve autorun.sh for vm/create-vm.sh --auto
#   SUCKLESS_SRC=~/src vm/serve.sh   # build ~/src/{dwm,st,dmenu,slstatus} instead of the pins
#
# The tarball is a snapshot taken at start: restart after editing the repo.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
PORT=${PORT:-8000}
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT

tar -cf "$OUT/marc-os.tar" -C "$REPO" \
	--exclude=./.git --exclude=./iso --exclude=./vm/boot --exclude=./vm/screens \
	--exclude='./vm/*.qcow2' --exclude='./vm/*.log' .
if [[ -n ${SUCKLESS_SRC:-} ]]; then
	# test unpushed suckless changes: rice.sh builds a bundled suckless/ as is
	tar -rf "$OUT/marc-os.tar" -C "$SUCKLESS_SRC" --exclude=.git \
		--transform 's,^,./suckless/,' dwm st dmenu slstatus
	echo "Bundling suckless sources from $SUCKLESS_SRC"
fi
gzip "$OUT/marc-os.tar"
cp "$REPO/install.sh" "$OUT/install.sh"

if [[ -n ${MARC_PASSWORD:-} ]]; then
	# run by the live ISO on tty1 (script= kernel parameter); output also goes to the serial log
	cat >"$OUT/autorun.sh" <<-AUTORUN
		#!/bin/bash
		exec > >(tee /dev/ttyS0) 2>&1
		curl -fsSL http://10.0.2.2:$PORT/install.sh -o /tmp/install.sh
		MARC_PASSWORD=$(printf %q "$MARC_PASSWORD") AUTO_POWEROFF=1 \
			WITH_BROWSER=${WITH_BROWSER:-0} bash /tmp/install.sh \
			&& echo MARC-OS-INSTALL-OK || echo MARC-OS-INSTALL-FAILED
	AUTORUN
fi

echo "Serving $REPO on http://127.0.0.1:$PORT (guests: http://10.0.2.2:$PORT)"
exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$OUT"
