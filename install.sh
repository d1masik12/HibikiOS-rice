#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config-backup-hibiki-$(date +%Y%m%d-%H%M%S)"

echo "❄️  Установка HibikiOS Rice (Hibiki UI + Niri)"
read -rp "Установить зависимости Arch Linux? [Y/n]: " install_deps
if [[ "${install_deps:-Y}" =~ ^[Yy]$ ]]; then
    PAC_PKGS=(niri fish kitty pipewire pipewire-pulse wireplumber playerctl networkmanager bluez bluez-utils python cava grim slurp satty wl-clipboard hyprpicker)
    AUR_PKGS=(quickshell awww ttf-jetbrains-mono-nerd inter-font)
    sudo pacman -S --needed --noconfirm "${PAC_PKGS[@]}"
    if command -v paru >/dev/null 2>&1; then
        paru -S --needed --noconfirm "${AUR_PKGS[@]}"
    elif command -v yay >/dev/null 2>&1; then
        yay -S --needed --noconfirm "${AUR_PKGS[@]}"
    else
        echo "⚠️  Установите из AUR вручную: ${AUR_PKGS[*]}"
    fi
fi

mkdir -p "$BACKUP_DIR" "$HOME/.config/quickshell" "$HOME/.config/niri" "$HOME/.local/bin" "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots" "$HOME/.cache"
[ -d "$HOME/.config/quickshell" ] && cp -r "$HOME/.config/quickshell" "$BACKUP_DIR/"
[ -d "$HOME/.config/niri" ] && cp -r "$HOME/.config/niri" "$BACKUP_DIR/"

cp -rf "$REPO_DIR/.config/quickshell/." "$HOME/.config/quickshell/"
cp -rf "$REPO_DIR/.config/niri/." "$HOME/.config/niri/"
[ -d "$REPO_DIR/.local/bin" ] && cp -rf "$REPO_DIR/.local/bin/." "$HOME/.local/bin/" && chmod +x "$HOME/.local/bin/"*
[ -d "$REPO_DIR/wallpapers" ] && cp -rn "$REPO_DIR/wallpapers/." "$HOME/Pictures/Wallpapers/"

FIRST_WALL="$(find "$HOME/Pictures/Wallpapers" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.webp" \) | sort | head -n 1)"
if [ -n "$FIRST_WALL" ] && [ ! -f "$HOME/.cache/hibiki-wallpaper" ]; then
    printf "%s" "$FIRST_WALL" > "$HOME/.cache/hibiki-wallpaper"
fi

sudo systemctl enable --now NetworkManager bluetooth >/dev/null 2>&1 || true
echo "✅ Готово! Бэкап старых конфигов сохранён в $BACKUP_DIR"
