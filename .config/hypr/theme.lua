-- Palette and look. Palette: Cyberdream (default variant), scottmckendry/cyberdream.nvim (MIT).
-- fg is softened from #ffffff to #d8dde6. This file is the palette reference: the copies in
-- quickshell/Theme.qml, fuzzel/fuzzel.ini and hyprlock.conf must stay in sync with it.
local palette = {
    bg           = "16181a",
    bg_alt       = "1e2124",
    bg_highlight = "3c4048",
    fg           = "d8dde6",
    grey         = "7b8496",
    blue         = "5ea1ff",
    green        = "5eff6c",
    cyan         = "5ef1ff",
    red          = "ff6e5e",
    yellow       = "f1ff5e",
    magenta      = "ff5ef1",
    pink         = "ff5ea0",
    orange       = "ffbd5e",
    purple       = "bd5eff",
}

local function rgba(hex, alpha)
    return string.format("rgba(%s%s)", hex, alpha or "ff")
end

hl.config({
    general = {
        gaps_in     = 4,
        gaps_out    = 8,
        border_size = 2,
        col = {
            active_border   = { colors = { rgba(palette.blue), rgba(palette.purple) }, angle = 45 },
            inactive_border = rgba(palette.bg_highlight),
        },
        layout = "master", -- awesome "tile", first step of the Super+Space cycle (layouts.lua)
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,
        dim_inactive   = true,
        dim_strength   = 0.15,
        blur           = { enabled = false }, -- nothing is translucent
        shadow         = { enabled = false },
    },

    animations = { enabled = true },

    misc = {
        force_default_wallpaper = 0,    -- the wallpaper is drawn by Quickshell
        disable_hyprland_logo   = true,
        disable_splash_rendering = true,
        background_color        = rgba(palette.bg),
    },

    ecosystem = {
        no_update_news    = true, -- release notes are read before each upgrade instead (plan D8)
        no_donation_nag   = true,
    },
})

-- Short animations, no spring overshoot
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear",       { type = "bezier", points = { { 0, 0 },    { 1, 1 } } })

hl.animation({ leaf = "global",     enabled = true, speed = 4, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "easeOutQuint", style = "popin 90%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "linear",       style = "popin 90%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 2, bezier = "easeOutQuint" })
hl.animation({ leaf = "layers",     enabled = true, speed = 2, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "easeOutQuint", style = "fade" })

return { palette = palette, rgba = rgba }
