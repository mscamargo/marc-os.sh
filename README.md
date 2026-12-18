# marc-os

A bare-bones riced Arch Linux: dwm, st, dmenu and slstatus, themed with the
classic gruvbox palette. It uses **under 256 MB of RAM** after login (the
`used` column of `free -m`, idle with one terminal open).

One script goes from the Arch live ISO to a riced desktop with a full dev
toolbox (Docker, Google Chrome, gcloud, Claude Code, mise), so you can reinstall
as often as you like. The dev tools cost nothing at idle: Docker starts on
first use.

## Philosophy

marc-os follows the [suckless](https://suckless.org/philosophy/) ideas of
minimalism, with an equal focus on resource efficiency:

- **Simple:** few features, few dependencies, nothing running that you
  didn't ask for.
- **Clear:** small code and config you can read end to end, configured by
  editing source (`config.h`), not through layers of settings.
- **Frugal:** every package, daemon and megabyte has to earn its place.
- **Efficient:** low RAM, CPU and startup time, checked by measuring, not
  assumed.

When simplicity and efficiency pull in different directions, measure first.
Give up simplicity only when the numbers show it's worth it.

## Install in the VM

```sh
vm/serve.sh                  # terminal 1: serves this repo to the VM
vm/create-vm.sh              # terminal 2: creates the VM and boots the ISO
vm/view.sh                   # opens the VM's screen
```

In the live ISO shell, run the `curl … | bash` line that `create-vm.sh`
printed. The VM reaches the host's `serve.sh` at the host's default gateway
address (see *Networking* below).

The installer asks for your password once, then runs unattended. When it
finishes, run `poweroff`, then `vm/view.sh` and log in on tty1. dwm starts
automatically.

To reinstall from scratch, run `vm/destroy-vm.sh` and repeat.

**Fully unattended:** `MARC_PASSWORD=... vm/serve.sh`, then
`vm/create-vm.sh --auto`. The VM powers off when the install is done, and the
log is in `vm/<name>.serial.log`.

### More than one VM

Every `vm/` script takes `VM=<name>`, so each VM is one command line to rebuild.
For example, a 4 GB dev VM named `work`, reachable by SSH on port 2222:

```sh
NEW_HOSTNAME=work MARC_PASSWORD=... vm/serve.sh
VM=work RAM=4096 CPUS=2 DISK_GB=60 SSH_PORT=2222 vm/create-vm.sh --auto
# when it powers off:
VM=work vm/view.sh
```

`create-vm.sh` settings: `VM` (`marc-os`), `RAM` in MB (`1024`), `CPUS` (`2`),
`DISK_GB` (`20`; the disk is sparse, so it only uses what's written) and
`SSH_PORT` (off).

### Networking, SSH and the desktop

The VM uses [passt](https://passt.top) networking: it shares the host's
address and connections, and reaches the host's `localhost` at the host's
default gateway address. Nothing is exposed to your LAN.

- **SSH:** with `SSH_PORT`, the host's `127.0.0.1:$SSH_PORT` forwards to the
  VM's port 22, so `ssh -p 2222 $USER@127.0.0.1` works, as does a Herdr
  machine (`herdr machine add`). `serve.sh` installs your
  `~/.ssh/id_ed25519.pub` (or `SSH_PUBKEY=...`) as the only way in: passwords
  and root login are off.
- **Desktop:** `vm/view.sh` starts the VM if needed and opens its screen in
  `virt-viewer`, over SPICE, through a local socket. Closing the window leaves
  the VM running. `spice-vdagent` shares the clipboard with the host and resizes
  the VM's screen to the window.

The VM uses the libvirt *user session* (`qemu:///session`), so it runs as you
and needs no root, firewall rules or permission changes. To see it in
virt-manager: *File → Add Connection → QEMU/KVM user session*.

## Settings

These are at the top of `install.sh`, and each can be overridden from the
environment:

| Variable | Default |
|---|---|
| `DISK` | `/dev/vda` (**wiped**) |
| `NEW_HOSTNAME` | `marc-os` |
| `USERNAME` | `mscamargo` |
| `TIMEZONE` | `America/Sao_Paulo` |
| `LOCALE` | `en_US.UTF-8` |
| `MARC_PASSWORD` | prompt |

## Dev tools

| What | How it's installed |
|---|---|
| Docker (+ compose, buildx), GitHub CLI, mise, jq, ripgrep, fd, shellcheck, pgcli, OpenSSH, spice-vdagent | pacman |
| [yay](https://github.com/Jguer/yay) (`yay-bin`), then Google Chrome and the Google Cloud CLI | AUR |
| Claude Code | its native installer, in `~/.local/bin` (updates itself) |
| Node (LTS), Bun, Python, pnpm and [`skills`](https://skills.sh) | mise, globally for the user |

Your user is in the `docker` group, which is root-equivalent. `sudo` still
asks for your password. While `rice.sh` runs, it allows sudo without one, so
that yay can build in the chroot, and removes that rule when it ends.

**Claude Code** gets machine-wide settings in
`/etc/claude-code/managed-settings.json`, which only root can change: auto mode
is the default permission mode, and Bash commands that deploy, delete, change
IAM or read secrets in Google Cloud (`gcloud … deploy/delete/…-iam-policy…`,
`gcloud secrets versions access`, `deploy/*` scripts) are denied. That's a
guardrail against mistakes, not a security boundary: a rule only matches the
command as written.

The logins are yours to do, once, from a terminal on the VM's desktop, so the
browser opens in the VM: `claude`, `gcloud auth login`,
`gcloud auth application-default login` and `gh auth login`.

## Keys

| Key | Action |
|---|---|
| `Super+Return` | terminal (st) |
| `Super+Space` | launcher (dmenu) |
| `Super+W` | close window |
| `Super+1…9` | go to a tag |
| `Super+Shift+1…9` | move the window to a tag |
| `Super+J/K` | focus the next/previous window |
| `Super+H/L` | shrink/grow the master area |
| `Super+F` | monocle (fullscreen) toggle |
| `Super+T` | floating toggle |
| `Super+Shift+Return` | swap with master |
| `Super+G` | gaps toggle |
| `Super+B` | bar toggle |
| `Super+Shift+Q` | quit dwm (logs out) |
| `Shift+PageUp/Down`, `Shift+wheel` | scroll in st |

## Changing the rice

On the installed system the repo is at `~/marc-os`. Edit it there, then
re-apply the rice:

```sh
sudo ~/marc-os/rice.sh $USER
```

The suckless tools have their own repos, forked from git.suckless.org, with
each patch and `config.h` as a separate commit on top of the upstream release:
[dwm](https://github.com/mscamargo/dwm), [st](https://github.com/mscamargo/st),
[dmenu](https://github.com/mscamargo/dmenu) and
[slstatus](https://github.com/mscamargo/slstatus). `rice.sh` clones them into
`~/.local/src` and builds the commits pinned in `SUCKLESS_PIN`.

To change one, commit and push in its repo, then paste the new commit into
`SUCKLESS_PIN` and re-run `rice.sh`. To try changes before pushing, point
`SUCKLESS_SRC` at a folder with all four checkouts:

```sh
sudo SUCKLESS_SRC=$HOME/.local/src ~/marc-os/rice.sh $USER   # on marc-os
SUCKLESS_SRC=~/src vm/serve.sh                               # in the VM
```

Patches already applied: dwm `attachbottom`, `pertag`, `hide_vacant_tags`,
`vanitygaps`; st `scrollback`, `scrollback-mouse`, `anysize`; dmenu `center`,
`border`. slstatus reports RAM as `total - available`, the same as `free`.
New upstream releases are merged into the forks, never rebased, so old pins
keep working.

## How it stays under 256 MB

- No display manager, compositor, wallpaper or NetworkManager: you log in on
  tty1, which runs `startx`, and the network is `systemd-networkd` +
  `systemd-resolved`.
- `vm.min_free_kbytes = 4096` (`/etc/sysctl.d/10-marc-os.conf`): the kernel
  boots with a ~43 MB free-memory reserve, which `free` counts as used. THP
  is off (`transparent_hugepage=never`) so khugepaged doesn't raise it again.
- Xorg without glamor (`/etc/X11/xorg.conf.d/20-modesetting.conf`): in a VM,
  glamor runs OpenGL in software (llvmpipe) and costs ~40 MB. **Delete that
  file on real hardware with a GPU.**

## Measured

| VM RAM | `free -m` used (idle, one terminal) |
|---|---|
| 1 GB | 144 MB (before the dev tools) |
| 256 MB | 137 MB (boots straight to dwm, before the dev tools) |
| 4 GB | 199 MB (with the dev tools; Docker not started) |

The VM uses plain OVMF (UEFI without Secure Boot). The Secure Boot build needs
SMM, which reserves 64 MB of guest RAM, and at 256 MB systemd-boot then can't
load the kernel.

## Layout

```
install.sh   live ISO → partitions → pacstrap → config → bootloader → rice.sh
rice.sh      packages, pinned suckless builds, rootfs/ and dotfiles/ (re-runnable)
rootfs/      files copied to / (keyboard, network, journald, sudo, sshd, Claude Code)
dotfiles/    files copied to ~ (bash, xinitrc, nvim, lf, btop)
vm/          host helpers: serve, create/view/destroy VM, screenshot, type keys
iso/         the Arch ISO (git-ignored)
```

## License

[MIT](LICENSE)
