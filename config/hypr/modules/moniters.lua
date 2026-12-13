-- 1. Your primary source monitor (e.g., your laptop screen)
hl.monitor({
    output   = "eDP-1",  -- Replace with your primary display name
    mode     = "1920x1080@144",
    position = "0x0",    -- Keeps it as the main position origin
    scale    = "1",
})

-- 2. Your secondary monitor configured to mirror the first one
hl.monitor({
    output   = "HDMI-A-1", -- Replace with your second display name
    mode     = "1920x1080@60",
    position = "0x0",      -- Position must be 0x0 when mirroring
    scale    = "1",
    mirror   = "eDP-1",    -- Put the exact name of your primary monitor here
})
