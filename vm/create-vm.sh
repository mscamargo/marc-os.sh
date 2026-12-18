#!/usr/bin/env bash
# Create the marc-os VM in the libvirt *user session* (qemu:///session): it runs
# as you, so no root, no permission changes on your home and no firewall rules.
# In virt-manager: File > Add Connection > "QEMU/KVM user session".
#
#   vm/create-vm.sh          boot the ISO; in the live shell run the curl command
#                            this script prints
#   vm/create-vm.sh --auto   boot the ISO kernel directly and install unattended
#                            (start MARC_PASSWORD=xxx vm/serve.sh first)
#
# Settings: VM (name, default marc-os), RAM (MB), CPUS, DISK_GB, and SSH_PORT,
# which forwards 127.0.0.1:$SSH_PORT on the host to the VM's SSH server.
#
# The network is passt: the guest shares the host's address and reaches the
# host's localhost (vm/serve.sh) at the host's default gateway.
#
# Then: vm/view.sh (or virt-viewer -c qemu:///session $VM)
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
DIR=$(cd "$(dirname "$0")" && pwd)
VM=${VM:-marc-os}
RAM=${RAM:-1024}
CPUS=${CPUS:-2}
DISK_GB=${DISK_GB:-20}
SSH_PORT=${SSH_PORT:-}
# what the guest uses to reach the host's localhost (see vm/serve.sh)
HOST=$(ip -4 route show default | awk '{print $3; exit}')
[[ -n $HOST ]] || { echo "the host has no default route; passt needs one" >&2; exit 1; }
ISO=${ISO:-$(ls "$DIR"/../iso/archlinux-*-x86_64.iso 2>/dev/null | sort | tail -1)}
[[ -f $ISO ]] || { echo "no ISO in iso/ (set ISO=...)" >&2; exit 1; }

if virsh dominfo "$VM" &>/dev/null; then
	echo "VM $VM already exists; remove it first with vm/destroy-vm.sh" >&2
	exit 1
fi
LOG=$DIR/$VM.serial.log
rm -f "$DIR/$VM.qcow2" "$LOG"

args=(
	--name "$VM" --memory "$RAM" --vcpus "$CPUS" --osinfo archlinux
	# plain OVMF, not the Secure Boot build: that one needs SMM, whose TSEG takes
	# 64 MB of guest RAM, and then a 256 MB VM can't even load the kernel
	--boot uefi,hd,cdrom,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no,firmware.feature1.name=enrolled-keys,firmware.feature1.enabled=no
	--features smm.state=off
	--disk "path=$DIR/$VM.qcow2,size=$DISK_GB,format=qcow2,bus=virtio"
	--disk "path=$ISO,device=cdrom,readonly=on"
	--network "passt,model=virtio${SSH_PORT:+,portForward=127.0.0.1:$SSH_PORT:22}"
	--graphics spice --video virtio
	--serial "file,path=$LOG"
	--noautoconsole
)

if [[ ${1:-} == --auto ]]; then
	# boot the ISO's kernel with script=, which archiso runs as root on tty1
	BOOT=$DIR/boot
	[[ -d $BOOT ]] && chmod -R u+w "$BOOT" && rm -rf "$BOOT"
	mkdir -p "$BOOT"
	bsdtar -xf "$ISO" -C "$BOOT" arch/boot/x86_64/vmlinuz-linux arch/boot/x86_64/initramfs-linux.img 'boot/*.uuid'
	chmod -R u+w "$BOOT"
	UUID=$(basename "$(ls "$BOOT"/boot/*.uuid)" .uuid)
	args+=(--install "kernel=$BOOT/arch/boot/x86_64/vmlinuz-linux,initrd=$BOOT/arch/boot/x86_64/initramfs-linux.img,kernel_args=archisobasedir=arch archisosearchuuid=$UUID script=http://$HOST:8000/autorun.sh console=tty0 console=ttyS0")
else
	args+=(--import)
fi

# use the system python (a mise/pyenv python3 lacks the gi bindings)
PATH=/usr/bin:$PATH virt-install "${args[@]}"
echo "Created $VM. View it with: VM=$VM vm/view.sh"
[[ ${1:-} == --auto ]] && echo "Install log: $LOG"
[[ ${1:-} == --auto ]] || echo "In the live shell: curl -fsSL http://$HOST:8000/install.sh | bash"
[[ -n $SSH_PORT ]] && echo "SSH, once installed: ssh -p $SSH_PORT $USER@127.0.0.1"
true
