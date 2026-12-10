#!/usr/bin/env bash
# Remove the marc-os VM, its UEFI vars and its disk.
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
DIR=$(cd "$(dirname "$0")" && pwd)
VM=${VM:-marc-os}
virsh destroy "$VM" &>/dev/null || true
virsh undefine "$VM" --nvram &>/dev/null || true
rm -f "$DIR/$VM.qcow2" "$DIR/serial.log"
echo "Removed $VM"
