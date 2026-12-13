# Hyprland / Niri / Quickshell dotfiles

A self-contained dotfiles bundle for an Arch Linux Wayland desktop. The same
Quickshell dynamic island works on both Hyprland and Niri, with each compositor
autostarted and wired up by the installer.

## Contents

```
config/
  quickshell/   dynamic island, panels, OSD, power/clipboard/connectivity UI
  hypr/         Hyprland config (Lua modules, keybinds, autostart, window rules)
  niri/         Niri include for Quickshell, keybinds and layer rules
  fish/         shell configuration and material colors
  kitty/        terminal config
  rofi/         launcher config
  matugen/      theme templates
  starship.toml prompt config
  swayidle/     idle/lock setup
wallpapers/     wallpaper images copied to ~/Pictures
install.sh      installer
```

## Install

```sh
./install.sh
```

The installer copies `config/` into `~/.config`, copies wallpapers into
`~/Pictures`, adds the Quickshell include to `~/.config/niri/config.kdl`, and
installs the required packages with `pacman` (via `sudo` when needed).
Existing files are backed up to `~/.config-backup-<timestamp>` first.

Options:

| Option | Effect |
| --- | --- |
| `--compositor hyprland\|niri\|both` | Choose which compositor to install for (default: `both`) |
| `--no-deps` | Skip package installation |
| `--no-wallpapers` | Skip copying wallpapers |
| `--theme-gen` | Generate an initial theme with `matugen` after install |
| `--dry-run` | Print actions without changing anything |
| `--version` | Print the bundle version |
| `-h`, `--help` | Show usage |

Examples:

```sh
./install.sh --compositor niri --no-deps --dry-run
./install.sh --compositor hyprland --theme-gen
```

Requirements: Arch Linux / pacman (or install the listed packages manually),
fish, and Niri 26.04+ for the island's glass blur (`background-effect`). Older
Niri versions simply ignore those rules.

## After installing

In a Hyprland session:

```sh
hyprctl reload
pidof quickshell >/dev/null || setsid -f quickshell
pidof hypridle  >/dev/null || setsid -f hypridle
```

In a Niri session:

```sh
niri validate
```

Quickshell and swayidle are started by `config/niri/quickshell.kdl`. If an
existing Niri config already spawns Quickshell, the installer leaves it alone.

## Keybinds

| Bind | Action |
| --- | --- |
| `Alt+W` | Wallpapers |
| `Alt+V` | Clipboard |
| `Alt+C` | Control center |
| `Alt+T` | Themes |
| `Alt+M` | Media |
| `Alt+P` | Power menu |

Both compositor configs use the same binds, calling the island through
`qs ipc call shell <mode>`.

## Quickshell notes

The island animates 85%-scaled content inside a fixed layer surface, so there
are no per-frame surface resizes. The workspace indicator shows a single
number for the focused workspace: Niri uses its workspace `idx`, Hyprland uses
`Hyprland.focusedWorkspace.id`. On Niri, workspace changes are read from
`niri msg --json event-stream`; on Hyprland they come from the `Hyprland` IPC
singleton. The `isNiri` detection uses `XDG_CURRENT_DESKTOP`, `DESKTOP_SESSION`
or `NIRI_SOCKET`, so no manual toggling is needed.

After editing `config/quickshell/shell.qml`, restart Quickshell:

```sh
pkill quickshell && setsid -f quickshell
```

Fish users need to source the new colors in an existing session:

```sh
source ~/.config/fish/conf.d/colors.fish
```
