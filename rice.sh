#!/usr/bin/env bash
# marc-os rice: packages, suckless builds, system config and dotfiles.
#
# Run as root, either inside the installer's chroot (install.sh does this) or
# on an already installed Arch system to re-apply the rice:
#
#   sudo ./rice.sh <username>
#
# Safe to run again: packages use --needed, files are overwritten in place.
set -euo pipefail

USERNAME=${1:?usage: rice.sh <username>}
WITH_BROWSER=${WITH_BROWSER:-0}
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

PACKAGES=(
	# X session
	xorg-server xorg-xinit xorg-xsetroot xorg-xrandr xorg-xset xclip
	# suckless build dependencies
	base-devel libx11 libxft libxinerama freetype2 fontconfig
	# fonts
	ttf-jetbrains-mono-nerd terminus-font
	# tools
	git curl neovim lf btop man-db man-pages less bash-completion
)
((WITH_BROWSER)) && PACKAGES+=(firefox)

log() { printf '\n\e[1;36m==> %s\e[0m\n' "$*"; }

[[ $EUID -eq 0 ]] || { echo "rice.sh must run as root" >&2; exit 1; }
id "$USERNAME" >/dev/null 2>&1 || { echo "no such user: $USERNAME" >&2; exit 1; }
HOME_DIR=$(getent passwd "$USERNAME" | cut -d: -f6)

log "Installing packages"
pacman -S --needed --noconfirm "${PACKAGES[@]}"

log "Building suckless tools (dwm, st, dmenu, slstatus)"
for tool in dwm st dmenu slstatus; do
	make -C "$REPO/suckless/$tool" clean install >/dev/null
	make -C "$REPO/suckless/$tool" clean >/dev/null
done

log "Applying system config"
cp -rT --no-preserve=ownership "$REPO/rootfs" /
chmod 0440 /etc/sudoers.d/wheel
systemctl enable systemd-networkd.service systemd-resolved.service systemd-timesyncd.service

log "Installing dotfiles for $USERNAME"
cp -rT --no-preserve=ownership "$REPO/dotfiles" "$HOME_DIR"
chmod +x "$HOME_DIR/.xinitrc"
chown -R "$USERNAME:" "$HOME_DIR"

log "Rice applied. Log in on tty1 to start dwm."
