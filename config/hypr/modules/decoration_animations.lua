-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Defensive loading: falls back to classic Lunar Orbit defaults if colors.lua is missing
local ok, colors = pcall(require, "colors")
if not ok then
    colors = {
        accent      = "0xffffffff", -- Sunlit lunar crust
        accentDim   = "0xff888888", -- Deep crater grey
        accentGlow  = "0xffffffff", -- High reflectivity highlight
        pillBg      = "0xff1a1a1a", -- Void basalt background
        textPrimary = "0xffe1e4e8"
    }
    end

    -- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
    hl.config({
        general = {
            gaps_in  = 8,
            gaps_out = 16,      -- Balanced framing to let the space and craters breathe

            border_size = 2,

            col = {
                -- A dynamic gradient shifting smoothly across your wallpaper's accent spectrum
                active_border   = { colors = { colors.accent, colors.accentDim, colors.accentGlow }, angle = 45 },
                inactive_border = colors.pillBg, -- Blends seamlessly into the background void
            },

            -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
            resize_on_border = true, -- Precision adjustment for an orbital command workflow

            -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
            allow_tearing = false,

            layout = "dwindle",
        },

        decoration = {
            rounding       = 8,  -- Subtly rounded, clean mechanical edges matching camera housing and lunar modules
            rounding_power = 2,  -- Standard crisp geometric curve

            -- High-contrast layering (simulates crisp optics looking through a vacuum)
    active_opacity   = 0.98, -- Near opaque to maintain stark, crisp readability
    inactive_opacity = 0.85,

    shadow = {
        enabled      = true,
        range        = 40,   -- Deep, wide void shadow to give a floating-in-orbit feeling
        render_power = 4,
        color        = "rgba(000000fc)", -- Absolute pitch-black shadow (no atmospheric diffusion)
    },

    blur = {
        enabled   = true,
        size      = 8,       -- Clean frosted glass blur
        passes    = 3,
        vibrancy  = 0.0,     -- Stripped of all color; pure monochrome light filtering
    },
        },

        animations = {
            enabled = true,
        },
    })

    -- Cold, precise curves for mechanical, low-gravity velocity
    hl.curve("orbitGlide",    { type = "bezier", points = { {0.25, 1},     {0.5, 1}     } })
    hl.curve("inertialDrift", { type = "bezier", points = { {0.33, 1},     {0.68, 1}    } })
    hl.curve("voidSnap",      { type = "bezier", points = { {0.19, 1},     {0.22, 1}    } })

    -- THE ORBITAL DOCKING SYSTEM: Snappy and highly dampened to simulate rigid machinery aligning in zero-G
    hl.curve("lunarDock",     { type = "spring", mass = 1.0, stiffness = 90.0, dampening = 18.0 })

    -- Animation Maps (Orchestrated for instantaneous, cold mechanical response)
    hl.animation({ leaf = "global",        enabled = true,  speed = 8,   bezier = "default" })
    hl.animation({ leaf = "border",        enabled = true,  speed = 6.0,  bezier = "orbitGlide" })

    -- Rigid, clean window deployment
    hl.animation({ leaf = "windowsIn",     enabled = true,  speed = 5.0,  spring = "lunarDock",   style = "popin 50%" })

    -- Windows collapsing cleanly into the void
    hl.animation({ leaf = "windowsOut",    enabled = true,  speed = 4.0,  bezier = "voidSnap",    style = "popin 90%" })
    hl.animation({ leaf = "windowsMove",    enabled = true,  speed = 4.5,  spring = "lunarDock" }) -- Zero-G inertia trail

    hl.animation({ leaf = "fadeIn",        enabled = true,  speed = 3.5,  bezier = "orbitGlide" })
    hl.animation({ leaf = "fadeOut",       enabled = true,  speed = 3.0,  bezier = "voidSnap" })
    hl.animation({ leaf = "fade",          enabled = true,  speed = 3.5,  bezier = "orbitGlide" })

    hl.animation({ leaf = "layers",        enabled = true,  speed = 4.5,  bezier = "orbitGlide" })
    hl.animation({ leaf = "layersIn",      enabled = true,  speed = 4.0,  spring = "lunarDock",   style = "popin 60%" })
    hl.animation({ leaf = "layersOut",     enabled = true,  speed = 3.0,  bezier = "voidSnap",    style = "fade" })

    hl.animation({ leaf = "fadeLayersIn",  enabled = true,  speed = 3.0,  bezier = "orbitGlide" })
    hl.animation({ leaf = "fadeLayersOut", enabled = true,  speed = 2.5,  bezier = "voidSnap" })

    -- Clean, rapid horizontal sweeping workspace transitions
    hl.animation({ leaf = "workspaces",    enabled = true,  speed = 5.5,  bezier = "inertialDrift", style = "slide" })
    hl.animation({ leaf = "workspacesIn",  enabled = true,  speed = 5.5,  bezier = "inertialDrift", style = "slide" })
    hl.animation({ leaf = "workspacesOut", enabled = true,  speed = 5.5,  bezier = "inertialDrift", style = "slide" })
