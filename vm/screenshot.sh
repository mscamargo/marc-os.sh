#!/usr/bin/env bash
# Save a PNG of the VM screen to vm/screens/<name>.png
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
DIR=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$DIR/screens"
OUT="$DIR/screens/${1:-$(date +%H%M%S)}.png"
virsh screenshot "${VM:-marc-os}" --file "$OUT" >/dev/null
echo "$OUT"
