#!/usr/bin/env bash
# Serve install.sh and a snapshot of this repo to VM guests.
# A passt guest reaches it at its default gateway, port 8000 (bound to
# localhost only, so nothing is exposed to your LAN and the firewall is untouched).
#
#   vm/serve.sh                      # for a normal, interactive install
#   MARC_PASSWORD=xxx vm/serve.sh    # also serve autorun.sh for vm/create-vm.sh --auto
#   SUCKLESS_SRC=~/src vm/serve.sh   # build ~/src/{dwm,st,dmenu,slstatus} instead of the pins
#   NEW_HOSTNAME=x MARC_PASSWORD=xxx vm/serve.sh  # unattended install named x
#   SSH_PUBKEY=~/.ssh/x.pub vm/serve.sh  # authorize this key for SSH into the VM
#                                        # (default: ~/.ssh/id_ed25519.pub, if it exists)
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
SSH_PUBKEY=${SSH_PUBKEY:-$HOME/.ssh/id_ed25519.pub}
if [[ -f $SSH_PUBKEY ]]; then
	# rice.sh copies dotfiles/ to ~, so this becomes ~/.ssh/authorized_keys
	install -Dm644 "$SSH_PUBKEY" "$OUT/keys/dotfiles/.ssh/authorized_keys"
	tar -rf "$OUT/marc-os.tar" -C "$OUT/keys" ./dotfiles/.ssh/authorized_keys
	echo "Authorizing $SSH_PUBKEY for SSH into the VM"
fi
gzip "$OUT/marc-os.tar"
cp "$REPO/install.sh" "$OUT/install.sh"

if [[ -n ${MARC_PASSWORD:-} ]]; then
	# run by the live ISO on tty1 (script= kernel parameter); output also goes to the serial log
	cat >"$OUT/autorun.sh" <<-AUTORUN
		#!/bin/bash
		exec > >(tee /dev/ttyS0) 2>&1
		host=\$(ip -4 route show default | awk '{print \$3; exit}')
		curl -fsSL http://\$host:$PORT/install.sh -o /tmp/install.sh
		MARC_PASSWORD=$(printf %q "$MARC_PASSWORD") AUTO_POWEROFF=1 \
			NEW_HOSTNAME=$(printf %q "${NEW_HOSTNAME:-marc-os}") \
			bash /tmp/install.sh \
			&& echo MARC-OS-INSTALL-OK || echo MARC-OS-INSTALL-FAILED
	AUTORUN
fi

echo "Serving $REPO on http://127.0.0.1:$PORT (guests: their default gateway, port $PORT)"
exec python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$OUT"
