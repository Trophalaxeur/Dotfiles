-- Key bindings ported from the awesome rc.lua: same keys unless a comment says otherwise.
-- Every bind has a description: Super+S lists them (bin/hypr-keys).
local layouts = require("layouts")

local mod, alt = "SUPER", "ALT"
local terminal, browser, editor, launcher = "kitty", "firefox", "code", "fuzzel"

local function bind(keys, action, description, opts)
    opts = opts or {}
    opts.description = description
    hl.bind(keys, action, opts)
end

local function sh(cmd)
    return hl.dsp.exec_cmd(cmd)
end

-- Launchers
bind(mod .. " + Return", sh(terminal), "Terminal")
bind(mod .. " + Q",      sh(browser),  "Firefox")
bind(mod .. " + A",      sh(editor),   "VS Code")
bind(mod .. " + R",      sh(launcher), "Launcher (was the run prompt)")
bind(mod .. " + P",      sh(launcher), "Launcher (was the menubar)")
bind(mod .. " + S",      sh("hypr-keys"), "Key bindings help")

-- Session
bind(mod .. " + CTRL + R",  hl.dsp.reload_config(), "Reload the config")
bind(mod .. " + SHIFT + Q", hl.dsp.exit(),          "Quit Hyprland")
bind(alt .. " + CTRL + L",  sh("loginctl lock-session"), "Lock the screen (hyprlock through hypridle)")
-- Esc in slurp ends here: no empty file, clipboard untouched
local screenshot = 'region=$(slurp) || exit; f=~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png; mkdir -p "${f%/*}" && grim -g "$region" "$f" && wl-copy < "$f"'
bind("Print",      sh(screenshot), "Screenshot of a region (file + clipboard)")
bind(alt .. " + P", sh(screenshot), "Screenshot of a region (file + clipboard)")

-- Shell (Quickshell IPC targets, see quickshell/shell.qml)
bind(mod .. " + B", sh("quickshell ipc call bar toggle"),       "Show or hide the bar")
bind(alt .. " + C", sh("quickshell ipc call dashboard toggle"), "Dashboard: clock, calendar, system")

-- Focus
bind(mod .. " + J", hl.dsp.focus({ direction = "down" }),  "Focus down")
bind(mod .. " + K", hl.dsp.focus({ direction = "up" }),    "Focus up")
bind(mod .. " + H", hl.dsp.focus({ direction = "left" }),  "Focus left")
bind(mod .. " + L", hl.dsp.focus({ direction = "right" }), "Focus right")
bind(alt .. " + J", hl.dsp.window.cycle_next({ next = true }),  "Focus next window")
bind(alt .. " + K", hl.dsp.window.cycle_next({ next = false }), "Focus previous window")
bind(mod .. " + Tab", hl.dsp.focus({ last = true }),           "Focus the previous window")
bind(mod .. " + U",   hl.dsp.focus({ urgent_or_last = true }), "Jump to the urgent window")
bind(mod .. " + CTRL + J", hl.dsp.focus({ monitor = "+1" }), "Focus the next screen")
bind(mod .. " + CTRL + K", hl.dsp.focus({ monitor = "-1" }), "Focus the previous screen")

-- Workspaces (awesome tags 1-9). Digits are bound by keycode, as in rc.lua, so they work with
-- both gb and fr (AZERTY) layouts.
bind(mod .. " + Left",   hl.dsp.focus({ workspace = "r-1" }),      "Previous workspace")
bind(mod .. " + Right",  hl.dsp.focus({ workspace = "r+1" }),      "Next workspace")
bind(alt .. " + Left",   hl.dsp.focus({ workspace = "m-1" }),      "Previous non-empty workspace")
bind(alt .. " + Right",  hl.dsp.focus({ workspace = "m+1" }),      "Next non-empty workspace")
bind(mod .. " + Escape", hl.dsp.focus({ workspace = "previous" }), "Back to the previous workspace")
for i = 1, 9 do
    local key = "code:" .. (9 + i)
    bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }), "Workspace " .. i)
    bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }), "Move the window to workspace " .. i)
end

-- Layout
bind(mod .. " + space",         function() layouts.step(1) end,  "Next layout: tile, termfair, centerwork, max, tile.left")
bind(mod .. " + SHIFT + space", function() layouts.step(-1) end, "Previous layout")
bind(alt .. " + SHIFT + L", hl.dsp.layout("mfact +0.05"),  "Wider master", { repeating = true })
bind(alt .. " + SHIFT + H", hl.dsp.layout("mfact -0.05"),  "Narrower master", { repeating = true })
bind(mod .. " + SHIFT + H", hl.dsp.layout("addmaster"),    "One more master window")
bind(mod .. " + SHIFT + L", hl.dsp.layout("removemaster"), "One less master window")
bind(mod .. " + CTRL + H",  hl.dsp.layout("colsinc"),      "termfair: one more column")
bind(mod .. " + CTRL + L",  hl.dsp.layout("colsdec"),      "termfair: one less column")

-- Gaps, like lain.util.useless_gaps_resize
local gaps = { inner = 4, outer = 8 }
local function resize_gaps(delta)
    gaps.inner = math.max(0, gaps.inner + delta)
    gaps.outer = math.max(0, gaps.outer + delta)
    hl.config({ general = { gaps_in = gaps.inner, gaps_out = gaps.outer } })
end
-- Binds resolve keys without modifiers on the first layout (gb): the "+" key is "equal"
bind(alt .. " + CTRL + equal", function() resize_gaps(2) end,  "Larger gaps", { repeating = true })
bind(alt .. " + CTRL + minus", function() resize_gaps(-2) end, "Smaller gaps", { repeating = true })

-- Windows
bind(mod .. " + SHIFT + C",      hl.dsp.window.close(), "Close the window")
bind(mod .. " + F",              hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Fullscreen")
bind(mod .. " + M",              hl.dsp.window.fullscreen({ mode = "maximized" }),  "Maximize")
bind(mod .. " + CTRL + space",   hl.dsp.window.float({ action = "toggle" }), "Floating")
bind(mod .. " + CTRL + Return",  hl.dsp.layout("swapwithmaster"), "Swap with the master")
bind(mod .. " + SHIFT + J",      hl.dsp.window.swap({ next = true }), "Swap with the next window")
bind(mod .. " + SHIFT + K",      hl.dsp.window.swap({ prev = true }), "Swap with the previous window")
bind(mod .. " + O",              hl.dsp.window.move({ monitor = "+1" }), "Move the window to the next screen")
-- awesome "keep on top" has no Wayland equivalent: pin keeps a floating window on every workspace
bind(mod .. " + T",              hl.dsp.window.pin(), "Pin a floating window (was keep on top)")
-- No minimize in Hyprland: minimized windows wait in a special workspace
bind(mod .. " + N",              hl.dsp.window.move({ workspace = "special:minimized", follow = false }), "Minimize")
bind(mod .. " + CTRL + N",       hl.dsp.workspace.toggle_special("minimized"), "Show or hide minimized windows")

-- lain magnify: float the window, 60 % of the screen, centred; again to tile it back
local function magnify()
    local win, mon = hl.get_active_window(), hl.get_active_monitor()
    if not win or not mon then
        return
    end
    if win.floating then
        hl.dispatch(hl.dsp.window.float({ action = "off" }))
        return
    end
    hl.dispatch(hl.dsp.window.float({ action = "on" }))
    hl.dispatch(hl.dsp.window.resize({ x = math.floor(mon.width * 0.6), y = math.floor(mon.height * 0.6) }))
    hl.dispatch(hl.dsp.window.center())
end
bind(alt .. " + SHIFT + M", magnify, "Magnify the window")

-- Mouse: Super + left drag moves, Super + right drag resizes
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Media keys (also on the lock screen). amixer in rc.lua becomes wpctl (PipeWire).
local vol = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ "
bind("XF86AudioRaiseVolume", sh(vol .. "5%+"), "Volume up",   { locked = true, repeating = true })
bind("XF86AudioLowerVolume", sh(vol .. "5%-"), "Volume down", { locked = true, repeating = true })
bind("XF86AudioMute",        sh("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),   "Mute",            { locked = true })
bind("XF86AudioMicMute",     sh("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), "Mute the microphone", { locked = true })
bind(alt .. " + CTRL + M",   sh(vol .. "100%"), "Volume 100 %")
bind(alt .. " + CTRL + 0",   sh(vol .. "0%"),   "Volume 0 %")
-- xbacklight was a no-op under awesome (modesetting driver); brightnessctl works
bind("XF86MonBrightnessUp",   sh("brightnessctl -e4 -n2 set 5%+"), "Brightness up",   { locked = true, repeating = true })
bind("XF86MonBrightnessDown", sh("brightnessctl -e4 -n2 set 5%-"), "Brightness down", { locked = true, repeating = true })
