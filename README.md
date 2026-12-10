# marc-os

A bare-bones riced Arch Linux: dwm, st, dmenu and slstatus, themed with the
classic gruvbox palette. It uses **under 256 MB of RAM** after login (the
`used` column of `free -m`, idle with one terminal open).

One script goes from the Arch live ISO to a riced desktop, so you can reinstall
as often as you like.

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
virt-viewer -c qemu:///session marc-os
```

In the live ISO shell:

```sh
curl -fsSL http://10.0.2.2:8000/install.sh | bash
```

The installer asks for your password once, then runs unattended. When it
finishes, run `poweroff`, then `virsh -c qemu:///session start marc-os` and
log in on tty1. dwm starts automatically.

To reinstall from scratch, run `vm/destroy-vm.sh` and repeat.

**Fully unattended (testing):** `MARC_PASSWORD=... vm/serve.sh`, then
`vm/create-vm.sh --auto`. The VM powers off when the install is done, and the
log is in `vm/serial.log`.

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
| `WITH_BROWSER` | `0` (`1` adds Firefox) |
| `MARC_PASSWORD` | prompt |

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
| 1 GB | 144 MB |
| 256 MB | 137 MB (boots straight to dwm) |

The VM uses plain OVMF (UEFI without Secure Boot). The Secure Boot build needs
SMM, which reserves 64 MB of guest RAM, and at 256 MB systemd-boot then can't
load the kernel.

## Layout

```
install.sh   live ISO → partitions → pacstrap → config → bootloader → rice.sh
rice.sh      packages, pinned suckless builds, rootfs/ and dotfiles/ (re-runnable)
rootfs/      files copied to / (keyboard, network, journald, sudo, issue)
dotfiles/    files copied to ~ (bash, xinitrc, nvim, lf, btop)
vm/          host helpers: serve, create/destroy VM, screenshot, type keys
iso/         the Arch ISO (git-ignored)
```

## License

[MIT](LICENSE)
