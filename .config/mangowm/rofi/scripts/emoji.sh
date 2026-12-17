#!/usr/bin/env bash
set -euo pipefail

THEME="/home/jpablo/.config/rofi.jpablo/themes/style-2.rasi"

# Toggle: si rofi ya está abierto, cerrarlo
if pgrep -x rofi >/dev/null; then
  pkill -x rofi
  exit 0
fi

rofimoji --action copy --selector rofi \
  --prompt "Emoji" \
  --files ~/.local/share/rofimoji/data/emojis_smileys_emotion.csv ~/.local/share/rofimoji/data/emojis_people_body.csv ~/.local/share/rofimoji/data/emojis_animals_nature.csv ~/.local/share/rofimoji/data/emojis_food_drink.csv ~/.local/share/rofimoji/data/emojis_activities.csv ~/.local/share/rofimoji/data/emojis_travel_places.csv ~/.local/share/rofimoji/data/emojis_objects.csv ~/.local/share/rofimoji/data/emojis_symbols.csv ~/.local/share/rofimoji/data/emojis_flags.csv \
  --selector-args "-theme ${THEME} -theme-str 'window {width: 420px;} mainbox {padding: 8px 4px;} inputbar {padding: 4px 0px;} entry {placeholder: \"Buscar emoji...\"; padding: 0px; margin: 0px;} listview {lines: 8; padding: 0px; margin: 0px; spacing: 2px;} element {padding: 2px 0px; spacing: 0px; margin: 0px;} element-icon {enabled: false; size: 0px; padding: 0px; margin: 0px;} element-text {horizontal-align: 0.0; margin: 0px; padding: 0px;}'"
