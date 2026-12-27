# thallium system configuration

System files of the `thallium` workstation (Arch Linux, Dell laptop, Intel + NVIDIA Quadro T2000),
stored with their absolute path below this directory (`etc/…` is `/etc/…`). Only files that differ
from their package default, or that no package owns, are kept here.

| File | Purpose |
|---|---|
| `etc/pacman.conf` | Package default + `Color` + `[multilib]` |
| `etc/locale.gen` | `en_US.UTF-8` and `fr_FR.UTF-8` (run `locale-gen` after restoring) |
| `etc/nsswitch.conf` | Package default + `mdns_minimal` (avahi `.local` names, e.g. the printer) |
| `etc/nftables.conf` | Input firewall: drop by default, DHCP, DHCPv6, mDNS from the LAN only |
| `etc/systemd/resolved.conf.d/` | AdGuard (192.168.1.53) as the default resolver; resolved mDNS/LLMNR off (avahi does mDNS) |
| `etc/systemd/journald.conf.d/size.conf` | Journal capped at 500 MB |
| `etc/xdg/reflector/reflector.conf` | Weekly mirrorlist refresh: HTTPS mirrors in France and Germany |
| `etc/sudoers.d/` | `wheel` may sudo with a password; vim as editor |
| `etc/sudo.conf`, `usr/local/bin/sudo-askpass` | Graphical password prompt for `sudo -A`, showing the requesting command |
| `etc/modprobe.d/nvidia-pm.conf`, `etc/udev/rules.d/80-nvidia-pm.rules` | dGPU runtime power management (RTD3): the GPU suspends when unused |
| `etc/udev/rules.d/70-via-keychron.rules` | Keychron keyboard access for VIA (hidraw, logged-in user) |
| `var/etc/fwupd/fwupd.conf` | fwupd mutable config: no peer-to-peer metadata sharing |
| `etc/default/grub` | Package default + `GRUB_TIMEOUT=3` + `drm_kms_helper.poll=0` (no connector polling while the Intel GPU sleeps with the screens off: each poll woke it and failed on the phantom LSPCON of port D, a log error loop every ~25 s) |
| `etc/pam.d/login`, `etc/pam.d/passwd` | Package default + `pam_gnome_keyring`: the TTY login unlocks the GNOME keyring (Slack, Chrome) and `passwd` keeps its password in step |
| `etc/X11/xorg.conf.d/00-keyboard.conf` | Keyboard `gb` (extd) + `fr` (azerty), Alt+Shift toggles; written by `localectl`, applies to hot-plugged keyboards too |
| `etc/vconsole.conf` | TTY keymap `uk` only (the console has no `extd` variant); no `KEYMAP_TOGGLE`: loadkeys loads the toggle map last, so `fr` would override `uk`. Written by `localectl --no-convert set-keymap uk`; run `mkinitcpio -P` after restoring (the `sd-vconsole` hook embeds it) |
| `packages-repo.txt`, `packages-aur.txt` | Explicitly installed packages (`pacman -Qqen`, `pacman -Qqem`) |

Files owned by a package (`pacman.conf`, `locale.gen`, `nsswitch.conf`, `nftables.conf`, `sudo.conf`,
`reflector.conf`, `grub`, `pam.d/login`, `pam.d/passwd`) may get a `.pacnew` on update: merge it
with `pacdiff`, then copy the result back here. Change the keyboard with `localectl --no-convert set-x11-keymap` (graphical) or
`localectl --no-convert set-keymap` (console), not by editing the files: both commands rewrite
`vconsole.conf` and `00-keyboard.conf`, so copy both back here.

## Restore

```bash
cd ~/Project/Dotfiles/system/thallium

# Packages (multilib must be enabled first: restore etc/pacman.conf before this step)
sudo pacman -S --needed - < packages-repo.txt
yay -S --needed - < packages-aur.txt

# Files: sudoers.d must be 0440, the askpass helper 0755, everything else 0644
for f in $(find etc usr var -type f); do
  case "$f" in
    etc/sudoers.d/*) mode=0440 ;;
    usr/local/bin/*) mode=0755 ;;
    *) mode=0644 ;;
  esac
  sudo install -D -o root -g root -m "$mode" "$f" "/$f"
done
sudo visudo -c
sudo locale-gen
sudo udevadm control --reload
sudo grub-mkconfig -o /boot/grub/grub.cfg
sudo mkinitcpio -P   # the sd-vconsole hook embeds vconsole.conf and its keymap in the initramfs
```

The NVIDIA module option applies after a reboot.

## Units

```bash
sudo systemctl enable --now nftables.service systemd-resolved.service avahi-daemon.service \
  power-profiles-daemon.service reflector.timer paccache.timer fstrim.timer
# CUPS on demand: `disable cups.service` also disables socket and path (Also=), so re-enable them
sudo systemctl disable cups.service
sudo systemctl enable --now cups.socket cups.path
# ssh-tpm-agent is the SSH agent: turn off the agent gcr enables for every user
sudo systemctl --global disable gcr-ssh-agent.socket
systemctl --user enable --now ssh-tpm-agent.socket
```

`nftables.service` is a oneshot without `RemainAfterExit`: `inactive` after a successful load is
expected, check the rules with `sudo nft list ruleset`.

## Battery and video

```bash
# Charge between 50 and 80 %: the laptop lives on the dock. Stored by the BIOS (dell-laptop tokens).
echo 80 | sudo tee /sys/class/power_supply/BAT0/charge_control_end_threshold
echo 50 | sudo tee /sys/class/power_supply/BAT0/charge_control_start_threshold
echo Custom | sudo tee /sys/class/power_supply/BAT0/charge_types
vainfo --display drm   # intel-media-driver (iHD): H.264, HEVC, VP8, VP9 decode; no AV1 on this iGPU
```

## User and groups

```bash
sudo usermod -aG wheel,tss,lp,audio,nordvpn flefevre
```

`tss` gives access to the TPM (SSH key, `creds`). Not `docker`: Docker runs rootless.

## Rootless Docker

```bash
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 flefevre
sudo systemctl disable --now docker.service docker.socket containerd.service
systemctl --user enable --now docker.socket
docker context create rootless --description "Rootless dockerd (user unit)" \
  --docker "host=unix://$XDG_RUNTIME_DIR/docker.sock"
docker context use rootless
```
