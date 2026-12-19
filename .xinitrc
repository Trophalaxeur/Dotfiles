# Keyboard layout: /etc/X11/xorg.conf.d/00-keyboard.conf (set with localectl).

# SSH agent: ssh-tpm-agent (systemd user socket), serves the TPM-bound key.
# The private key cannot be copied off the machine; its PIN is asked once per agent start
# (x11-ssh-askpass window), then cached by the agent.
export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-tpm-agent.sock"

# Read resources file
[[ -f ~/.Xresources ]] && xrdb -merge ~/.Xresources

xrandr --auto

#Inject graphical environment into systemd user services (for immich upload button)
export XDG_CURRENT_DESKTOP=awesome
export DISPLAY=:0

dbus-update-activation-environment --systemd DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP SSH_AUTH_SOCK
systemctl --user import-environment DISPLAY XAUTHORITY XDG_CURRENT_DESKTOP SSH_AUTH_SOCK

exec awesome
