#!/usr/bin/env bash
# marc-os rice: packages, suckless builds, dev tools, system config and dotfiles.
#
# Run as root, either inside the installer's chroot (install.sh does this) or
# on an already installed Arch system to re-apply the rice:
#
#   sudo ./rice.sh <username>
#
# Safe to run again: packages use --needed, files are overwritten in place.
set -euo pipefail

USERNAME=${1:?usage: rice.sh <username>}
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

PACKAGES=(
	# X session
	xorg-server xorg-xinit xorg-xsetroot xorg-xrandr xorg-xset xclip
	# suckless build dependencies
	base-devel libx11 libxft libxinerama freetype2 fontconfig
	# fonts
	ttf-jetbrains-mono-nerd terminus-font noto-fonts noto-fonts-emoji
	# tools
	git curl neovim lf btop man-db man-pages less bash-completion
	jq ripgrep fd unzip rsync shellcheck
	# dev: remote access, containers, runtimes, cloud
	openssh spice-vdagent docker docker-compose docker-buildx mise github-cli
	pgcli
)
# From the AUR, built with yay
AUR_PACKAGES=(google-chrome microsoft-edge-stable-bin google-cloud-cli)
# Language runtimes and CLIs for the user, installed with mise
MISE_TOOLS=(node@lts bun python pnpm npm:skills)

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

as_user() {
	runuser -u "$USERNAME" -- env HOME="$HOME_DIR" USER="$USERNAME" \
		PATH="$HOME_DIR/.local/bin:$PATH" "$@"
}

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

# yay and makepkg call sudo, which asks for a password: allow it without one
# until this script ends
NOPASSWD=/etc/sudoers.d/00-rice-nopasswd
trap 'rm -f "$NOPASSWD"' EXIT
echo "$USERNAME ALL=(ALL:ALL) NOPASSWD: ALL" >"$NOPASSWD"
chmod 0440 "$NOPASSWD"

if ! command -v yay >/dev/null; then
	log "Installing yay"
	# as in https://github.com/Jguer/yay#installation (the prebuilt yay-bin)
	src=$HOME_DIR/.local/src/yay-bin
	rm -rf "$src"
	as_user mkdir -p "$HOME_DIR/.local/src"
	as_user git clone -q https://aur.archlinux.org/yay-bin.git "$src"
	as_user bash -c 'cd "$1" && makepkg -si --noconfirm --needed' _ "$src"
	rm -rf "$src"
fi

log "Installing AUR packages: ${AUR_PACKAGES[*]}"
as_user yay -S --needed --noconfirm --answerdiff None --answerclean None \
	--removemake "${AUR_PACKAGES[@]}"

log "Installing Claude Code"
as_user bash -c 'curl -fsSL https://claude.ai/install.sh | bash'

log "Installing ${MISE_TOOLS[*]} with mise"
as_user mise use --global --yes "${MISE_TOOLS[@]}"

log "Applying system config"
cp -rT --no-preserve=ownership "$REPO/rootfs" /
chmod 0440 /etc/sudoers.d/wheel
systemctl enable systemd-networkd.service systemd-resolved.service systemd-timesyncd.service \
	sshd.service docker.socket
usermod -aG docker "$USERNAME"

log "Installing dotfiles for $USERNAME"
cp -rT --no-preserve=ownership "$REPO/dotfiles" "$HOME_DIR"
chmod +x "$HOME_DIR/.xinitrc"
chown -R "$USERNAME:" "$HOME_DIR"
if [[ -d $HOME_DIR/.ssh ]]; then
	chmod 0700 "$HOME_DIR/.ssh"
	chmod 0600 "$HOME_DIR"/.ssh/authorized_keys 2>/dev/null || true
fi

log "Rice applied. Log in on tty1 to start dwm."
