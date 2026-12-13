---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "dolphin"
local browser     = "firefox"
local menu        = "rofi -show drun -show-icons -icon-theme Papirus-Dark -theme ~/.config/rofi/type-2/style-15.rasi"
local reload      = "/home/k/.config/waybar/scripts/launch.sh"
---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

--------------------------------------------------
-- Applications
--------------------------------------------------

hl.bind(
    mainMod .. " + RETURN",
    hl.dsp.exec_cmd(terminal)
)

hl.bind(
    mainMod .. " + SPACE",
    hl.dsp.exec_cmd(menu)
)

hl.bind(
    mainMod .. " + E",
    hl.dsp.exec_cmd(fileManager)
)

hl.bind(
    mainMod .. " + B",
    hl.dsp.exec_cmd(browser)
)

hl.bind(
    "ALT + W",
    hl.dsp.exec_cmd("qs ipc call shell wallpapers")
)

hl.bind(
    "ALT + V",
    hl.dsp.exec_cmd("qs ipc call shell clipboard")
)

hl.bind(
    "ALT + C",
    hl.dsp.exec_cmd("qs ipc call shell control")
)

hl.bind(
    "ALT + T",
    hl.dsp.exec_cmd("qs ipc call shell themes")
)

hl.bind(
    "ALT + M",
    hl.dsp.exec_cmd("qs ipc call shell media")
)

hl.bind(
    "ALT + P",
    hl.dsp.exec_cmd("qs ipc call shell power")
)

hl.bind(
    mainMod .. " + R",
    hl.dsp.exec_cmd(reload)
)

--------------------------------------------------
-- Window Management
--------------------------------------------------

hl.bind(
    mainMod .. " + Q",
    hl.dsp.window.close()
)

hl.bind(
    mainMod .. " + M",
    hl.dsp.exit()
)

hl.bind(
    mainMod .. " + F",
    hl.dsp.window.fullscreen()
)

hl.bind(
    mainMod .. " + V",
    hl.dsp.window.float({ action = "toggle" })
)

hl.bind(
    mainMod .. " + P",
    hl.dsp.window.pseudo()
)

hl.bind(
    mainMod .. " + J",
    hl.dsp.layout("togglesplit")
)


--------------------------------------------------
-- Focus Movement
--------------------------------------------------

hl.bind(
    mainMod .. " + LEFT",
    hl.dsp.focus({ direction = "left" })
)

hl.bind(
    mainMod .. " + RIGHT",
    hl.dsp.focus({ direction = "right" })
)

hl.bind(
    mainMod .. " + UP",
    hl.dsp.focus({ direction = "up" })
)

hl.bind(
    mainMod .. " + DOWN",
    hl.dsp.focus({ direction = "down" })
)

--------------------------------------------------
-- Workspaces
--------------------------------------------------

for i = 1, 10 do
    local key = (i == 10) and "0" or tostring(i)

    hl.bind(
        mainMod .. " + " .. key,
        hl.dsp.focus({ workspace = i })
    )

    hl.bind(
        mainMod .. " + SHIFT + " .. key,
        hl.dsp.window.move({ workspace = i })
    )
end

--------------------------------------------------
-- Scratchpad
--------------------------------------------------
hl.bind(
    mainMod .. " + S",
    hl.dsp.exec_cmd(
        "grim - | tee ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png | wl-copy"
    )
)

hl.bind(
    mainMod .. " + SHIFT + S",
    hl.dsp.exec_cmd(
        "grim -g \"$(slurp)\" - | tee ~/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png | wl-copy"
    )
)
-----------------------------------------------------
-- Workspace Scrolling
--------------------------------------------------

hl.bind(
    mainMod .. " + mouse_down",
    hl.dsp.focus({ workspace = "e+1" })
)

hl.bind(
    mainMod .. " + mouse_up",
    hl.dsp.focus({ workspace = "e-1" })
)

--------------------------------------------------
-- Mouse Window Actions
--------------------------------------------------

hl.bind(
    mainMod .. " + mouse:272",
    hl.dsp.window.drag(),
    { mouse = true }
)

hl.bind(
    mainMod .. " + mouse:273",
    hl.dsp.window.resize(),
    { mouse = true }
)

--------------------------------------------------
-- Audio Controls (MSI Fn Keys)
--------------------------------------------------

hl.bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"
    ),
    { locked = true, repeating = true }
)

hl.bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
    ),
    { locked = true, repeating = true }
)

hl.bind(
    "XF86AudioMute",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
    ),
    { locked = true }
)

hl.bind(
    "XF86AudioMicMute",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
    ),
    { locked = true }
)

--------------------------------------------------
-- Brightness (MSI Fn+F2/F3)
--------------------------------------------------

hl.bind(
    "XF86MonBrightnessUp",
    hl.dsp.exec_cmd(
        "brightnessctl set +5%"
    ),
    { locked = true, repeating = true }
)

hl.bind(
    "XF86MonBrightnessDown",
    hl.dsp.exec_cmd(
        "brightnessctl set 5%-"
    ),
    { locked = true, repeating = true }
)

--------------------------------------------------
-- Media Controls
--------------------------------------------------

hl.bind(
    "XF86AudioPlay",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked = true }
)

hl.bind(
    "XF86AudioPause",
    hl.dsp.exec_cmd("playerctl play-pause"),
    { locked = true }
)

hl.bind(
    "XF86AudioNext",
    hl.dsp.exec_cmd("playerctl next"),
    { locked = true }
)

hl.bind(
    "XF86AudioPrev",
    hl.dsp.exec_cmd("playerctl previous"),
    { locked = true }
)

hl.bind(
    "XF86AudioStop",
    hl.dsp.exec_cmd("playerctl stop"),
    { locked = true }
)

--------------------------------------------------
-- MSI Display Toggle (Fn+F5/F6)
--------------------------------------------------

hl.bind(
    "XF86Display",
    hl.dsp.exec_cmd("wdisplays")
)

--------------------------------------------------
-- Airplane Mode (Fn+F7)
--------------------------------------------------

hl.bind(
    "XF86RFKill",
    hl.dsp.exec_cmd("rfkill toggle all"),
    { locked = true }
)

--------------------------------------------------
-- Lock Screen
--------------------------------------------------

hl.bind(
    mainMod .. " + L",
    hl.dsp.exec_cmd("hyprlock")
)

--------------------------------------------------
-- Reload Config
--------------------------------------------------

hl.bind(
    mainMod .. " + SHIFT + R",
    hl.dsp.exec_cmd("hyprctl reload")
)
