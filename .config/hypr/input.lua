-- Keyboard as in /etc/X11/xorg.conf.d/00-keyboard.conf: gb (extd) and fr (azerty), Alt+Shift
-- switches. terminate:ctrl_alt_bksp is an X server option and is left out.
hl.config({
    input = {
        kb_layout    = "gb,fr",
        kb_model     = "pc105",
        kb_variant   = "extd,azerty",
        kb_options   = "grp:alt_shift_toggle",
        follow_mouse = 1, -- focus follows the pointer, like awesome's sloppy focus
    },

    -- Replaces `unclutter -root`: hide the pointer after 1 s without movement
    cursor = { inactive_timeout = 1 },
})
