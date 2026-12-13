hl.config({
    misc = {
        force_default_wallpaper = 0,
            disable_hyprland_logo = false,
    },
})

hl.on("hyprland.start", function()
hl.exec_cmd("wl-paste --type text --watch cliphist store")
hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
