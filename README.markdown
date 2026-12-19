# Dotfiles

Contains all my configuration files.

## Installation

Clone the repo and create symlinks:

```bash
git clone git@github.com:Trophalaxeur/Dotfiles.git ~/Project/Dotfiles
cd ~/Project/Dotfiles
```

### Root dotfiles

```bash
ln -s ~/Project/Dotfiles/.bashrc       ~/.bashrc
ln -s ~/Project/Dotfiles/.gitconfig    ~/.gitconfig
ln -s ~/Project/Dotfiles/.vimrc        ~/.vimrc
ln -s ~/Project/Dotfiles/.vim          ~/.vim
ln -s ~/Project/Dotfiles/.xinitrc      ~/.xinitrc
ln -s ~/Project/Dotfiles/.zshrc        ~/.zshrc
ln -s ~/Project/Dotfiles/.zprofile     ~/.zprofile
```

### Scripts

```bash
ln -s ~/Project/Dotfiles/scripts_startup ~/scripts_startup
```

### Binaries (`~/.local/bin`, in `PATH`)

```bash
mkdir -p ~/.local/bin
ln -s ~/Project/Dotfiles/bin/creds ~/.local/bin/creds
ln -s ~/Project/Dotfiles/bin/wl-askpass ~/.local/bin/wl-askpass
ln -s ~/Project/Dotfiles/bin/hypr-keys ~/.local/bin/hypr-keys
```

`creds` stores secrets TPM2-sealed with `systemd-creds --user` (one file per secret in
`~/.config/credstore/`). On a new machine, re-enter each one from LastPass:
`creds set <name>` (hidden prompt). Used by `blog-publish` and gallium-homelab's
`scripts/vault-pass-client.sh`.

### XDG config (~/.config)

```bash
mkdir -p ~/.config/kitty ~/.config/awesome ~/.config/pacman
ln -s ~/Project/Dotfiles/.config/kitty/kitty.conf     ~/.config/kitty/kitty.conf
ln -s ~/Project/Dotfiles/.config/awesome/rc.lua        ~/.config/awesome/rc.lua
ln -s ~/Project/Dotfiles/.config/pacman/makepkg.conf   ~/.config/pacman/makepkg.conf
```

`makepkg.conf` disables `-debug` packages for AUR builds.

### Hyprland session (Wayland)

Whole directories are linked; create the links before the first `start-hyprland`, which
otherwise writes a default `~/.config/hypr/hyprland.lua`.

```bash
ln -s ~/Project/Dotfiles/.config/hypr       ~/.config/hypr
ln -s ~/Project/Dotfiles/.config/quickshell ~/.config/quickshell
ln -s ~/Project/Dotfiles/.config/fuzzel     ~/.config/fuzzel
ln -s ~/Project/Dotfiles/.config/systemd/user/hyprland-session.target.d \
      ~/.config/systemd/user/hyprland-session.target.d
gsettings set org.gnome.desktop.interface color-scheme prefer-dark # GTK4, Firefox, portals
```

Run one session per boot: Hyprland and awesome share the systemd user manager, so going back
to `startx` after Hyprland needs a reboot.

- `hypr/`: Hyprland Lua config (`hyprland.lua` loads the other modules), `hypridle.conf`,
  `hyprlock.conf`. `hypr/theme.lua` holds the Cyberdream palette; the copies in
  `quickshell/Theme.qml`, `fuzzel/fuzzel.ini` and `hypr/hyprlock.conf` must match it.
  `hypr/monitors.lua` holds the saved screen layout; `wdisplays` changes it live, until the
  next reload.
- `systemd/user/hyprland-session.target.d/`: starts the polkit agent and the XDG autostart
  entries (`~/.config/autostart`) with the session.
- `quickshell/`: bar, notifications, quick settings panel, dashboard and wallpaper.
- `quickshell/wallpaper/`: animated circuit board. `generate.py` draws `circuit.png` and the
  trace data the shader `circuit.frag` reads; `circuit.frag.qsb` is its compiled form. The
  pulses run only on an empty workspace and on AC power. To change the board, rerun the
  generator, and after editing the shader rebuild the `.qsb` (commands in each file's header).
- `bin/wl-askpass`: fuzzel password prompt, exported as `SSH_ASKPASS` by Hyprland.
- `bin/hypr-keys`: searchable list of the key bindings (Super+S).

### System files

System-wide configuration (`/etc`, firewall, sudo, udev, package lists) lives in
[`system/thallium/`](system/thallium/README.md), with its restore steps.

### Vim plugins

```bash
git submodule init
git submodule update
```

## Customization

.gitconfig :
Create ~/.gitconfig_perso
```
[user]
	email = mail@domain.com
	name = My Name
```

# Misc
Install oh-my-zsh :
sh -c "$(curl -fsSL https://raw.github.com/robbyrussell/oh-my-zsh/master/tools/install.sh)"
