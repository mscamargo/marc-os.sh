#!/usr/bin/env bash
# Open a VM's desktop (default marc-os; VM=name for another), starting the VM
# first if it is off. Closing the window leaves the VM running.
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
VM=${VM:-marc-os}
[[ $(virsh domstate "$VM") == running ]] || virsh start "$VM" >/dev/null
virt-viewer --wait "$VM" &>/dev/null &
disown
