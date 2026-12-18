# Set keyboard layout FR
#setxkbmap -layout fr
setxkbmap -model pc86,pc105 -layout gb,fr -variant extd,azerty -option grp:alt_shift_toggle

# SSH agent: ssh-tpm-agent (systemd user socket), serves the TPM-bound key.
# The private key cannot be copied off the machine; its PIN is asked once per agent start
# (x11-ssh-askpass window), then cached by the agent.
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-tpm-agent.sock"

#xscreensaver -no-splash&

# Read resources file
[[ -f ~/.Xresources ]] && xrdb -merge ~/.Xresources

xrandr --auto

#Inject graphical environment into systemd user services (for immich upload button)
export XDG_CURRENT_DESKTOP=awesome
export DISPLAY=:0

dbus-update-activation-environment --systemd DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP SSH_AUTH_SOCK
systemctl --user import-environment DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP SSH_AUTH_SOCK

# Session target: starts the units WantedBy=graphical-session.target (hyprwhspr) and stops them
# when awesome exits. awesome is not exec'd so the stop line runs.
systemctl --user start awesome-session.target
awesome
systemctl --user stop awesome-session.target
