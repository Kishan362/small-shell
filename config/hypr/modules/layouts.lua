-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
    general = {
        layout = "scrolling", -- You probably want this
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
    master = {
        new_status = "master",
    },
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})

--------------------------------------------------------------------------------
-- DEEP FROSTED GLASS EFFECT
--------------------------------------------------------------------------------

hl.config({
    decoration = {
        rounding = 12,          -- Slightly smoother corners for that glass panel aesthetic

        blur = {
            enabled = true,
            size = 12,          -- Increased size for a much thicker, cloudier glass diffusion
            passes = 4,         -- Extra passes to smooth out the heavy blur perfectly
            new_optimizations = true,
            ignore_opacity = true, -- Stops the blur from fading out when windows get very transparent
        },
    },
})

hl.config({
    layerrule = {
        -- Real frosted-glass blur behind the pill, OSD and tray notch
        "blur, dynamic-island",
        "blur, quickshell-osd",
        "blur, quickshell-tray",
    },
    windowrulev2 = {
        -- Drops window visibility down to 60% active / 50% backgrounded for a pure glass sheet feel
        "opacity 0.60 0.50, class:^(.*)$",

          -- Keeps critical readability apps completely solid if you ever need a break from the transparency
          "opacity 1.0 override 1.0 override, class:^(google-chrome)$",
          "opacity 1.0 override 1.0 override, class:^(firefox)$",
    },
})
