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

# The suckless tools live in their own repos, each pinned to a commit. To bump
# one, push to its repo and paste the new commit here.
SUCKLESS_URL=https://github.com/mscamargo
declare -A SUCKLESS_PIN=(
	[dwm]=534cbac5c15763f36e8e0da9b0f1bcae3a2fac74
	[st]=462786efa8ce4d5f26530d95bc8362082809e66f
	[dmenu]=aba247dd966bcf5330c0c47d85372be93d675b53
	[slstatus]=ed0a349fd1d4b24ac6953eb2c2a708ad310055a9
)
# SUCKLESS_SRC=/path builds $SUCKLESS_SRC/<tool> as it is instead of the pinned
# commits. vm/serve.sh bundles local checkouts as suckless/, used if present.
SUCKLESS_SRC=${SUCKLESS_SRC:-}
[[ -z $SUCKLESS_SRC && -d $REPO/suckless ]] && SUCKLESS_SRC=$REPO/suckless

log() { printf '\n\e[1;36m==> %s\e[0m\n' "$*"; }

[[ $EUID -eq 0 ]] || { echo "rice.sh must run as root" >&2; exit 1; }
id "$USERNAME" >/dev/null 2>&1 || { echo "no such user: $USERNAME" >&2; exit 1; }
HOME_DIR=$(getent passwd "$USERNAME" | cut -d: -f6)

log "Installing packages"
pacman -S --needed --noconfirm "${PACKAGES[@]}"

as_user() { runuser -u "$USERNAME" -- "$@"; }

if [[ -n $SUCKLESS_SRC ]]; then
	log "Building suckless tools from $SUCKLESS_SRC"
else
	log "Building suckless tools at their pinned commits in ~/.local/src"
fi
for tool in dwm st dmenu slstatus; do
	if [[ -n $SUCKLESS_SRC ]]; then
		src=$SUCKLESS_SRC/$tool
		make -C "$src" clean install >/dev/null
		make -C "$src" clean >/dev/null
		continue
	fi
	src=$HOME_DIR/.local/src/$tool
	if [[ ! -d $src/.git ]]; then
		as_user mkdir -p "$HOME_DIR/.local/src"
		as_user git clone -q "$SUCKLESS_URL/$tool.git" "$src"
	fi
	as_user git -C "$src" fetch -q origin
	as_user git -C "$src" checkout -q "${SUCKLESS_PIN[$tool]}"
	as_user make -C "$src" clean all >/dev/null
	make -C "$src" install >/dev/null
	as_user make -C "$src" clean >/dev/null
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
