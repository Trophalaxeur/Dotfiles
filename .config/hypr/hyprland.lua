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
-- Electron apps (VS Code, Slack) on native Wayland; exported for Slack's XDG autostart unit
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto", true)
-- ssh-tpm-agent socket, set by ~/.zprofile (TTY login); user services need it too
local agent = os.getenv("SSH_AUTH_SOCK")
if agent then
    hl.env("SSH_AUTH_SOCK", agent, true)
end

-- The polkit agent and the XDG autostart entries (~/.config/autostart: Slack) are pulled in
-- by hyprland-session.target, which Hyprland starts after these hooks:
-- ~/.config/systemd/user/hyprland-session.target.d/session.conf
hl.on("hyprland.start", function()
    hl.exec_cmd("quickshell")  -- bar, notifications, side panel, dashboard, wallpaper
    hl.exec_cmd("hypridle")
end)
