#!/usr/bin/env bash
# marc-os installer: a minimal, riced Arch Linux in one run.
#
# Boot the Arch live ISO (UEFI), then:
#
#   curl -fsSL http://$(ip route | awk '/default/{print $3}'):8000/install.sh | bash
#
# (A VM on passt networking reaches the host's localhost at its default
# gateway; vm/serve.sh serves this repo there.) THIS WIPES $DISK.
#
# Every setting below can be overridden from the environment, e.g.
#   DISK=/dev/nvme0n1 bash install.sh
# MARC_PASSWORD skips the password prompt (for unattended test runs).
set -euo pipefail

DISK=${DISK:-/dev/vda}
NEW_HOSTNAME=${NEW_HOSTNAME:-marc-os}
USERNAME=${USERNAME:-mscamargo}
TIMEZONE=${TIMEZONE:-America/Sao_Paulo}
LOCALE=${LOCALE:-en_US.UTF-8}
MARC_HOST=${MARC_HOST:-$(ip -4 route show default | awk '{print $3; exit}')}
MARC_SRC=${MARC_SRC:-http://$MARC_HOST:8000/marc-os.tar.gz}
AUTO_POWEROFF=${AUTO_POWEROFF:-0}

# gruvbox palette for the kernel console (colors from the first boot message)
PALETTE=(282828 cc241d 98971a d79921 458588 b16286 689d6a a89984
         928374 fb4934 b8bb26 fabd2f 83a598 d3869b 8ec07c ebdbb2)

log() { printf '\n\e[1;36m==> %s\e[0m\n' "$*"; }
die() { printf '\e[1;31merror:\e[0m %s\n' "$*" >&2; exit 1; }
part() { [[ $DISK =~ [0-9]$ ]] && echo "${DISK}p$1" || echo "${DISK}$1"; }
wait_unit() { # wait for a oneshot unit on the live ISO to finish
	while [[ $(systemctl show -P ActiveState "$1" 2>/dev/null) == activating ]]; do sleep 1; done
}

# ---------------------------------------------------------------- checks ---
[[ $EUID -eq 0 ]] || die "run as root"
[[ -d /run/archiso ]] || die "run this from the Arch live ISO"
[[ -d /sys/firmware/efi ]] || die "boot the ISO in UEFI mode"
[[ -b $DISK ]] || die "disk $DISK not found"

# --------------------------------------------------------------- password ---
if [[ -z ${MARC_PASSWORD:-} ]]; then
	while :; do
		read -rsp "Password for $USERNAME: " MARC_PASSWORD </dev/tty; echo
		read -rsp "Repeat password: " again </dev/tty; echo
		[[ -n $MARC_PASSWORD && $MARC_PASSWORD == "$again" ]] && break
		echo "Passwords are empty or do not match, try again."
	done
fi

# ----------------------------------------------------------------- source ---
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]:-.}")" 2>/dev/null && pwd || true)
if [[ -f $SCRIPT_DIR/rice.sh && -d $SCRIPT_DIR/rootfs ]]; then
	SRC_DIR=$SCRIPT_DIR
else
	log "Downloading marc-os from $MARC_SRC"
	SRC_DIR=/tmp/marc-os
	rm -rf "$SRC_DIR" && mkdir -p "$SRC_DIR"
	curl -fsSL "$MARC_SRC" | tar -xz -C "$SRC_DIR"
fi

# ------------------------------------------------------------- live setup ---
log "Waiting for the live ISO to finish keyring and mirror setup"
timedatectl set-ntp true
wait_unit pacman-init.service
wait_unit reflector.service

# ------------------------------------------------------------------- disk ---
log "Partitioning $DISK (GPT: 512M EFI + ext4 root)"
umount -R /mnt 2>/dev/null || true
wipefs -af "$DISK" >/dev/null
sfdisk --quiet --label gpt "$DISK" <<-EOF
	size=512MiB, type=uefi, name=EFI
	type=linux, name=root
EOF
udevadm settle
mkfs.fat -F 32 -n EFI "$(part 1)" >/dev/null
mkfs.ext4 -q -F -L root "$(part 2)"
mount "$(part 2)" /mnt
mount --mkdir -o umask=0077 "$(part 1)" /mnt/boot

# ------------------------------------------------------------------- base ---
log "Installing the base system"
# vconsole.conf must exist before the kernel builds its initramfs
install -Dm644 "$SRC_DIR/rootfs/etc/vconsole.conf" /mnt/etc/vconsole.conf
pacstrap -K /mnt base linux sudo terminus-font
genfstab -U /mnt >>/mnt/etc/fstab

log "Configuring the system"
ln -sf "/usr/share/zoneinfo/$TIMEZONE" /mnt/etc/localtime
sed -i "s/^#\($LOCALE\)/\1/" /mnt/etc/locale.gen
echo "LANG=$LOCALE" >/mnt/etc/locale.conf
echo "$NEW_HOSTNAME" >/mnt/etc/hostname
cat >/mnt/etc/hosts <<-EOF
	127.0.0.1 localhost
	::1       localhost
	127.0.1.1 $NEW_HOSTNAME
EOF

arch-chroot /mnt /bin/bash -e <<-EOF
	hwclock --systohc
	locale-gen >/dev/null
	useradd -m -G wheel -s /bin/bash "$USERNAME"
	passwd -l root >/dev/null
EOF
printf '%s:%s\n' "$USERNAME" "$MARC_PASSWORD" | arch-chroot /mnt chpasswd

# ------------------------------------------------------------- bootloader ---
log "Installing systemd-boot"
arch-chroot /mnt bootctl install --esp-path=/boot >/dev/null
arch-chroot /mnt systemctl enable systemd-boot-update.service >/dev/null

vt_colors() { # $1 = byte offset into each RRGGBB (0 red, 2 green, 4 blue)
	local out=() hex
	for hex in "${PALETTE[@]}"; do out+=("0x${hex:$1:2}"); done
	(IFS=,; echo "${out[*]}")
}
ROOT_UUID=$(blkid -s UUID -o value "$(part 2)")
cat >/mnt/boot/loader/loader.conf <<-EOF
	default marc-os.conf
	timeout 0
	editor no
EOF
# transparent_hugepage=never: keeps khugepaged from raising min_free_kbytes
# again (see rootfs/etc/sysctl.d/10-marc-os.conf)
cat >/mnt/boot/loader/entries/marc-os.conf <<-EOF
	title   marc-os
	linux   /vmlinuz-linux
	initrd  /initramfs-linux.img
	options root=UUID=$ROOT_UUID rw quiet loglevel=3 transparent_hugepage=never vt.default_red=$(vt_colors 0) vt.default_grn=$(vt_colors 2) vt.default_blu=$(vt_colors 4)
EOF

# ------------------------------------------------------------------- rice ---
log "Copying marc-os to /home/$USERNAME/marc-os and applying the rice"
REPO_IN=/home/$USERNAME/marc-os
mkdir -p "/mnt$REPO_IN"
cp -rT "$SRC_DIR" "/mnt$REPO_IN"
rm -rf "/mnt$REPO_IN/iso" "/mnt$REPO_IN"/vm/*.qcow2
arch-chroot /mnt bash "$REPO_IN/rice.sh" "$USERNAME"
arch-chroot /mnt chown -R "$USERNAME:" "$REPO_IN"

# resolv.conf is bind-mounted inside arch-chroot, so link it from outside
ln -sf ../run/systemd/resolve/stub-resolv.conf /mnt/etc/resolv.conf

umount -R /mnt
log "Done. Remove the ISO and reboot, then log in as $USERNAME on tty1."
if ((AUTO_POWEROFF)); then
	systemctl poweroff
fi
