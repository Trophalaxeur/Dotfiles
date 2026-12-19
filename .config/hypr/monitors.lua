-- Same arrangement as under X11: laptop panel on the left, ultrawide on its right.

hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = "1" })

-- Dell S3422DWG on the dock DP port (Intel through the dock's MST hub). Matched by description
-- prefix, without the serial, because the connector name changes with the MST port.
-- 120 Hz uses ~90 % of the dock link; the dock HDMI port fails above 60 Hz.
hl.monitor({ output = "desc:Dell Inc. DELL S3422DWG", mode = "3440x1440@120", position = "1920x0", scale = "1" })

-- Any other screen (projector, laptop HDMI wired to NVIDIA): preferred mode, placed automatically.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "1" })
