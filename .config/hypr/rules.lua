-- Window rules. Dialogs float on their own in Hyprland, so the awesome dialog rule is not needed.

-- rc.lua: Firefox always opens on tag 1
hl.window_rule({
    name      = "firefox-on-workspace-1",
    match     = { class = "^firefox$" },
    workspace = "1",
})

-- rc.lua: GIMP image windows maximized. GIMP 3 runs natively on Wayland without the X11
-- "gimp-image-window" role: match its image window title ("... – GIMP"), to check on TTY2.
hl.window_rule({
    name     = "gimp-image-maximized",
    match    = { class = "^gimp", title = ".* – GIMP$" },
    maximize = true,
})

-- From the official example: ignore maximize requests from apps (Super+M maximizes)
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- From the official example: fix dragging issues with XWayland
hl.window_rule({
    name     = "fix-xwayland-drags",
    match    = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Keep the password prompt (bin/wl-askpass) out of screen sharing
hl.layer_rule({
    name            = "askpass-no-screen-share",
    match           = { namespace = "^askpass$" },
    no_screen_share = true,
})
