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
ln -s ~/Project/Dotfiles/.Xresources   ~/.Xresources
ln -s ~/Project/Dotfiles/.xscreensaver ~/.xscreensaver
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
```

`creds` stores secrets TPM2-sealed with `systemd-creds --user` (one file per secret in
`~/.config/credstore/`). On a new machine, re-enter each one from LastPass:
`creds set <name>` (hidden prompt). Used by `blog-publish` and gallium-homelab's
`scripts/vault-pass-client.sh`.

### XDG config (~/.config)

```bash
mkdir -p ~/.config/kitty ~/.config/awesome ~/.config/pacman ~/.config/systemd/user/hyprwhspr.service.d
ln -s ~/Project/Dotfiles/.config/kitty/kitty.conf     ~/.config/kitty/kitty.conf
ln -s ~/Project/Dotfiles/.config/awesome/rc.lua        ~/.config/awesome/rc.lua
ln -s ~/Project/Dotfiles/.config/pacman/makepkg.conf   ~/.config/pacman/makepkg.conf
ln -s ~/Project/Dotfiles/.config/systemd/user/awesome-session.target \
  ~/.config/systemd/user/awesome-session.target
ln -s ~/Project/Dotfiles/.config/systemd/user/hyprwhspr.service.d/cpu-only.conf \
  ~/.config/systemd/user/hyprwhspr.service.d/cpu-only.conf
systemctl --user daemon-reload
```

`makepkg.conf` disables `-debug` packages for AUR builds. `awesome-session.target` is started by
`.xinitrc` so units `WantedBy=graphical-session.target` (hyprwhspr) follow the X session;
`cpu-only.conf` hides the NVIDIA GPU from hyprwhspr so the dGPU can stay suspended.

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
