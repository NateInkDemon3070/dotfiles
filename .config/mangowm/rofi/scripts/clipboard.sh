#!/usr/bin/env bash
set -uo pipefail

THEME="/home/jpablo/.config/rofi.jpablo/themes/style-2.rasi"

# Toggle: si rofi ya está abierto, cerrarlo
if pgrep -x rofi >/dev/null; then
  pkill -x rofi
  exit 0
fi

selected=$(cliphist list | rofi -dmenu \
  -theme "$THEME" \
  -p "Portapapeles" \
  -theme-str 'window {width: 480px;} mainbox {children: [ "inputbar", "listview" ]; padding: 8px 4px;} inputbar {children: [ "prompt" ]; padding: 4px 0px;} prompt {enabled: true; text: "Portapapeles";} entry {enabled: false;} listview {lines: 8; columns: 1; padding: 0px; margin: 0px; spacing: 2px; fixed-height: true;} element {padding: 2px 0px; spacing: 0px; margin: 0px;} element-icon {enabled: false; size: 0px; padding: 0px; margin: 0px;} element-text {horizontal-align: 0.0; margin: 0px; padding: 0px;}') || exit 0

[ -n "$selected" ] || exit 0

printf '%s' "$selected" | cliphist decode | wl-copy
