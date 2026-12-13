#!/usr/bin/env bash
set -euo pipefail

# Hyprland / Niri / Quickshell dotfiles installer
# Copies the bundled config tree into $HOME/.config and optionally installs
# the required Arch packages and wallpapers.

VERSION="2026-12-11.2"

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SRC="$ROOT/config"
WALL_SRC="$ROOT/wallpapers"
HOME_DIR="${HOME:-/home/$(id -un)}"
CONFIG_DIR="$HOME_DIR/.config"
PICTURES_DIR="$HOME_DIR/Pictures"
BACKUP_DIR="$HOME_DIR/.config-backup-$(date +%Y%m%d-%H%M%S)"

DO_DEPS=1
DO_WALL=1
DO_THEME=0
DRY_RUN=0
COMPOSITOR=both

COMMON_PACKAGES=(
  quickshell kitty rofi matugen awww cliphist wl-clipboard playerctl
  pipewire wireplumber pipewire-pulse libpulse
  networkmanager network-manager-applet bluez bluez-utils
  brightnessctl gammastep grim slurp fish starship
  noto-fonts-emoji ttf-jetbrains-mono-nerd xdg-desktop-portal
)
HYPRLAND_PACKAGES=(
  hyprland hypridle hyprlock hyprpolkitagent hyprtoolkit
  xdg-desktop-portal-hyprland
)
NIRI_PACKAGES=(niri swayidle swaylock)

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

Installs the bundled Hyprland/Niri/Quickshell dotfiles into \$HOME/.config.
Existing files are backed up to \$HOME/.config-backup-<timestamp>.

Options:
  --compositor NAME  hyprland | niri | both (default: both)
  --no-deps          Skip pacman package installation
  --no-wallpapers    Skip copying wallpapers into \$HOME/Pictures
  --theme-gen        Generate initial theme via matugen after install
  --dry-run          Print actions without changing anything
  --version          Print the dotfiles bundle version
  -h, --help         Show this help
EOF
}

while (( $# > 0 )); do
  case "$1" in
    --compositor) COMPOSITOR="${2:-}"; shift ;;
    --no-deps) DO_DEPS=0 ;;
    --no-wallpapers) DO_WALL=0 ;;
    --theme-gen) DO_THEME=1 ;;
    --dry-run) DRY_RUN=1 ;;
    --version) echo "$VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

case "$COMPOSITOR" in
  hyprland|niri|both) ;;
  *) echo "Invalid compositor: $COMPOSITOR (expected hyprland, niri or both)" >&2; exit 1 ;;
esac

PACKAGES=("${COMMON_PACKAGES[@]}")
if [[ "$COMPOSITOR" == "hyprland" || "$COMPOSITOR" == "both" ]]; then
  PACKAGES+=("${HYPRLAND_PACKAGES[@]}")
fi
if [[ "$COMPOSITOR" == "niri" || "$COMPOSITOR" == "both" ]]; then
  PACKAGES+=("${NIRI_PACKAGES[@]}")
fi

if [[ ! -d "$SRC" ]]; then
  echo "Error: missing bundled config directory: $SRC" >&2
  exit 1
fi
if [[ ! -d "$WALL_SRC" ]]; then
  DO_WALL=0
fi

run() {
  if (( DRY_RUN )); then
    printf '[dry-run]'
    printf ' %q' "$@"
    printf '\n'
  else
    "$@"
  fi
}

install_file() {
  local src="$1" dst="$2" backup_rel="$3"
  if [[ -e "$dst" || -L "$dst" ]]; then
    run mkdir -p "$BACKUP_DIR/$(dirname "$backup_rel")"
    run cp -a "$dst" "$BACKUP_DIR/$backup_rel"
  fi
  if [[ -d "$src" ]]; then
    run mkdir -p "$dst"
    run cp -a "$src/." "$dst/"
  else
    run mkdir -p "$(dirname "$dst")"
    run cp -a "$src" "$dst"
  fi
}

setup_niri_include() {
  local cfg="$CONFIG_DIR/niri/config.kdl"
  local inc='include "quickshell.kdl"'
  mkdir -p "$CONFIG_DIR/niri"
  if [[ ! -f "$cfg" && -f /etc/niri/config.kdl ]]; then
    run cp /etc/niri/config.kdl "$cfg"
  fi
  if [[ ! -f "$cfg" ]]; then
    run bash -c "printf '%s\n' '$inc' > '$cfg'"
  elif grep -qE '^[[:space:]]*spawn-at-startup[[:space:]]+"quickshell"' "$cfg"; then
    echo "Existing niri config already starts quickshell; skipping include."
  elif ! grep -qF "$inc" "$cfg"; then
    run bash -c "printf '\n%s\n' '$inc' >> '$cfg'"
  fi
}

echo "Installing dotfiles bundle $VERSION from: $ROOT"
if (( DRY_RUN )); then
  echo "DRY RUN - no files will be changed"
fi

while IFS= read -r -d '' path; do
  rel="${path#"$SRC"/}"
  install_file "$path" "$CONFIG_DIR/$rel" "config/$rel"
done < <(find "$SRC" -mindepth 1 -print0 | sort -z)

echo "Config installed to: $CONFIG_DIR"

if [[ "$COMPOSITOR" == "niri" || "$COMPOSITOR" == "both" ]]; then
  setup_niri_include
  echo "Niri include added to: $CONFIG_DIR/niri/config.kdl"
fi

if (( DO_WALL )); then
  while IFS= read -r -d '' path; do
    rel="${path#"$WALL_SRC"/}"
    install_file "$path" "$PICTURES_DIR/$rel" "pictures/$rel"
  done < <(find "$WALL_SRC" -mindepth 1 -type f -print0 | sort -z)
  echo "Wallpapers installed to: $PICTURES_DIR"
fi

if (( DO_DEPS )); then
  if command -v pacman >/dev/null 2>&1; then
    echo "Installing packages: ${PACKAGES[*]}"
    if (( EUID == 0 )); then
      run pacman -S --needed --noconfirm "${PACKAGES[@]}"
    elif command -v sudo >/dev/null 2>&1; then
      run sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"
    else
      echo "Run as root or install manually: pacman -S --needed ${PACKAGES[*]}"
    fi
  else
    echo "pacman not found - install these packages with your package manager:"
    echo "  ${PACKAGES[*]}"
  fi
fi

if (( ! DRY_RUN )) && (( DO_THEME )) && (( DO_WALL )) && command -v matugen >/dev/null 2>&1; then
  first_wall="$(find "$PICTURES_DIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) 2>/dev/null | sort | head -1 || true)"
  if [[ -n "$first_wall" ]]; then
    echo "Generating initial theme from: $first_wall"
    matugen image "$first_wall" --source-color-index 0 --mode light --type scheme-vibrant --quiet || true
  fi
fi

echo
echo "Done."
echo "Existing files were backed up to: $BACKUP_DIR"
echo
if [[ "$COMPOSITOR" == "hyprland" || "$COMPOSITOR" == "both" ]]; then
  echo "Next steps in a Hyprland session:"
  echo "  hyprctl reload"
  echo "  pidof quickshell >/dev/null || setsid -f quickshell"
  echo "  pidof hypridle  >/dev/null || setsid -f hypridle"
fi
if [[ "$COMPOSITOR" == "niri" || "$COMPOSITOR" == "both" ]]; then
  echo "Next steps in a Niri session:"
  echo "  niri validate"
  echo "  niri msg -j workspaces"
  echo "  (quickshell and swayidle autostart via quickshell.kdl)"
fi
echo
echo "Keybinds: ALT+W media, ALT+V clipboard, ALT+C control center,"
echo "          ALT+T themes, ALT+M media, ALT+P power."
echo "Note: island animates 85%-scaled content inside a fixed surface (no per-frame resizes)."
echo "Note: Nerd + emoji fonts are included in the package list."
echo "Note: existing fish sessions need: source ~/.config/fish/conf.d/colors.fish"
if [[ "$COMPOSITOR" == "niri" || "$COMPOSITOR" == "both" ]]; then
  echo "Note: Niri glass blur requires Niri 26.04+ (older versions ignore background-effect)."
fi
