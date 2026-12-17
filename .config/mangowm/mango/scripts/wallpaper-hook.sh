#!/usr/bin/env bash
# Post-aplicación de wallpaper (llamado por matuwall como hook)
# Uso: wallpaper-hook.sh <ruta-imagen>
WALLPAPER="$1"
[ -z "$WALLPAPER" ] && exit 0
[ ! -f "$WALLPAPER" ] && exit 0

echo "$WALLPAPER" > "$HOME/.cache/wal/wal"
mkdir -p "$HOME/.cache/wallpaper"
cp "$WALLPAPER" "$HOME/.cache/wallpaper/current"

"$HOME/.config/mango/scripts/sddm-wallpaper.sh" "$WALLPAPER" >/dev/null 2>&1 || true

for f in "$HOME/.config/gtk-4.0/gtk.css" "$HOME/.config/gtk-4.0/gtk-dark.css"; do
  [ -L "$f" ] && rm -f "$f" && touch "$f"
done

SCHEME=$("$HOME/.config/mango/scripts/detect-scheme.sh" "$WALLPAPER")
pkill -f "matugen image" 2>/dev/null
matugen image "$WALLPAPER" -c "$HOME/.config/matugen/config.toml" --type "$SCHEME" -q

for app in thunar nautilus; do pkill -USR1 "$app" 2>/dev/null; done
pkill -USR1 -x kitty 2>/dev/null
