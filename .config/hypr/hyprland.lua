-- Hyprland 0.57 config for thallium (Lua). Started from the TTY with `start-hyprland`.
-- Docs: https://wiki.hypr.land/configuring/ (read the release notes before every upgrade).
-- The modules sit next to this file: Hyprland adds the config directory to package.path.

require("theme")    -- palette, borders, animations
require("monitors")
require("input")
require("layouts")  -- termfair layout and the Super+Space cycle
require("binds")
require("rules")

local home = os.getenv("HOME")

-- fuzzel password prompt for ssh-tpm-agent's TPM PIN (and anything using SSH_ASKPASS).
-- The third argument also exports the variable to D-Bus and the systemd user manager.
hl.env("SSH_ASKPASS", home .. "/.local/bin/wl-askpass", true)
-- Electron apps (VS Code, Slack) on native Wayland
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

hl.on("hyprland.start", function()
    -- SSH_AUTH_SOCK comes from ~/.zprofile (TTY login); user services need it too
    hl.exec_cmd("systemctl --user import-environment SSH_AUTH_SOCK")
    hl.exec_cmd("quickshell")  -- bar, notifications, side panel, dashboard, wallpaper
    hl.exec_cmd("hypridle")
    hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
    -- XDG autostart entries (slack, gnome-keyring, at-spi), started by dex under awesome
    hl.exec_cmd("systemctl --user start xdg-desktop-autostart.target")
end)
