#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="/home/jpablo/.config/mango/scripts"
THEME="/home/jpablo/.config/rofi.jpablo/themes/style-2.rasi"

maximo="󰈐 Ahorro Máximo"
medio=" Ahorro Medio"
avion=" Modo Avión"
normal=" Estado Normal"

selected=$(echo -e "$maximo\n$medio\n$avion\n$normal" | rofi -dmenu \
  -theme "$THEME" \
  -p "Perfil de Energía" \
  -theme-str 'entry { placeholder: "Buscar perfil..."; } listview { lines: 4; }') || exit 0

case "$selected" in
"$maximo")
  bash "$SCRIPT_DIR/ahorro-maximo.sh"
  ;;
"$medio")
  bash "$SCRIPT_DIR/ahorro-medio.sh"
  ;;
"$avion")
  bash "$SCRIPT_DIR/avion.sh" off
  ;;
"$normal")
  bash "$SCRIPT_DIR/normal.sh"
  ;;
esac
