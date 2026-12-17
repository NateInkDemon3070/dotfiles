#!/usr/bin/env bash

## Applets : Screenshot (adaptado a Wayland/flameshot + estilo rofi)

# Toggle: si rofi ya está abierto, cerrarlo (mismo keybind para abrir/cerrar)
if pgrep -x rofi >/dev/null; then
    pkill -x rofi
    exit 0
fi

# Tema fijo solicitado
theme="$HOME/.config/rofi/applets/type-1/style-1.rasi"

# Directorio de capturas
dir="$HOME/Imagenes/Capturas"
mkdir -p "$dir"

# Elementos del tema
prompt='Captura'
mesg="DIR: $dir"

list_col='1'
list_row='5'
win_width='320px'

# Opciones (usa iconos si el tema lo pide)
layout=$(grep 'USE_ICON' "${theme}" | cut -d'=' -f2)
if [[ "$layout" == 'NO' ]]; then
	option_1=" Capturar pantalla"
	option_2=" Capturar área"
	option_3=" Capturar ventana"
	option_4=" Capturar en 5s"
	option_5=" Capturar en 10s"
else
	option_1=""
	option_2=""
	option_3=""
	option_4=""
	option_5=""
fi

# Rofi CMD
rofi_cmd() {
	rofi -theme-str "window {width: $win_width;}" \
		-theme-str "listview {columns: $list_col; lines: $list_row;}" \
		-theme-str 'textbox-prompt-colon {str: "";}' \
		-dmenu \
		-p "$prompt" \
		-mesg "$mesg" \
		-markup-rows \
		-theme ${theme}
}

run_rofi() {
	echo -e "$option_1\n$option_2\n$option_3\n$option_4\n$option_5" | rofi_cmd
}

# Notificación
notify_shot() {
	if command -v notify-send >/dev/null 2>&1; then
		notify-send -u low -t 2000 "Captura" "$1"
	fi
}

countdown() {
	for sec in $(seq "$1" -1 1); do
		if command -v notify-send >/dev/null 2>&1; then
			notify-send -t 1000 -h string:x-canonical-private-synchronous:screenshot "Captura" "Capturando en: $sec"
		fi
		sleep 1
	done
}

# Comandos (flameshot, Wayland)
shotnow() {
	sleep 0.3
	flameshot full -p "$dir"
	notify_shot "Captura de pantalla guardada."
}

shotarea() {
	sleep 0.2
	flameshot gui -p "$dir"
}

shotwin() {
	# flameshot no tiene modo "ventana activa" directo fiable en todas las builds; usar gui
	sleep 0.2
	flameshot gui -p "$dir"
}

shot5() {
	countdown 5
	flameshot full -p "$dir"
	notify_shot "Captura de pantalla guardada."
}

shot10() {
	countdown 10
	flameshot full -p "$dir"
	notify_shot "Captura de pantalla guardada."
}

run_cmd() {
	if [[ "$1" == '--opt1' ]]; then
		shotnow
	elif [[ "$1" == '--opt2' ]]; then
		shotarea
	elif [[ "$1" == '--opt3' ]]; then
		shotwin
	elif [[ "$1" == '--opt4' ]]; then
		shot5
	elif [[ "$1" == '--opt5' ]]; then
		shot10
	fi
}

chosen="$(run_rofi)"
case ${chosen} in
    $option_1) run_cmd --opt1 ;;
    $option_2) run_cmd --opt2 ;;
    $option_3) run_cmd --opt3 ;;
    $option_4) run_cmd --opt4 ;;
    $option_5) run_cmd --opt5 ;;
esac
