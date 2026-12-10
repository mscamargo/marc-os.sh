#!/usr/bin/env bash
# Create the marc-os VM in the libvirt *user session* (qemu:///session): it runs
# as you, so no root, no permission changes on your home and no firewall rules.
# In virt-manager: File > Add Connection > "QEMU/KVM user session".
#
#   vm/create-vm.sh          boot the ISO; in the live shell run
#                            curl -fsSL http://10.0.2.2:8000/install.sh | bash
#   vm/create-vm.sh --auto   boot the ISO kernel directly and install unattended
#                            (start MARC_PASSWORD=xxx vm/serve.sh first)
#
# Then: virt-viewer -c qemu:///session marc-os
set -euo pipefail
export LIBVIRT_DEFAULT_URI=qemu:///session
DIR=$(cd "$(dirname "$0")" && pwd)
VM=${VM:-marc-os}
RAM=${RAM:-1024}
CPUS=${CPUS:-2}
DISK_GB=${DISK_GB:-20}
ISO=${ISO:-$(ls "$DIR"/../iso/archlinux-*-x86_64.iso 2>/dev/null | sort | tail -1)}
[[ -f $ISO ]] || { echo "no ISO in iso/ (set ISO=...)" >&2; exit 1; }

if virsh dominfo "$VM" &>/dev/null; then
	echo "VM $VM already exists; remove it first with vm/destroy-vm.sh" >&2
	exit 1
fi
rm -f "$DIR/$VM.qcow2" "$DIR/serial.log"

args=(
	--name "$VM" --memory "$RAM" --vcpus "$CPUS" --osinfo archlinux
	# plain OVMF, not the Secure Boot build: that one needs SMM, whose TSEG takes
	# 64 MB of guest RAM, and then a 256 MB VM can't even load the kernel
	--boot uefi,hd,cdrom,firmware.feature0.name=secure-boot,firmware.feature0.enabled=no,firmware.feature1.name=enrolled-keys,firmware.feature1.enabled=no
	--features smm.state=off
	--disk "path=$DIR/$VM.qcow2,size=$DISK_GB,format=qcow2,bus=virtio"
	--disk "path=$ISO,device=cdrom,readonly=on"
	--network type=user,model=virtio
	--graphics spice --video virtio
	--serial "file,path=$DIR/serial.log"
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
	args+=(--install "kernel=$BOOT/arch/boot/x86_64/vmlinuz-linux,initrd=$BOOT/arch/boot/x86_64/initramfs-linux.img,kernel_args=archisobasedir=arch archisosearchuuid=$UUID script=http://10.0.2.2:8000/autorun.sh console=tty0 console=ttyS0")
else
	args+=(--import)
fi

# use the system python (a mise/pyenv python3 lacks the gi bindings)
PATH=/usr/bin:$PATH virt-install "${args[@]}"
echo "Created $VM. View it with: virt-viewer -c qemu:///session $VM"
