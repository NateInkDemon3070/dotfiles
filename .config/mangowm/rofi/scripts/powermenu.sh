#!/usr/bin/env bash

## Author : Aditya Shakya (adi1090x)
## Github : @adi1090x
#
## Rofi   : Power Menu
#
## Available Styles
#
## style-1   style-2   style-3   style-4   style-5
## style-6   style-7   style-8   style-9   style-10

# Toggle: si rofi ya está abierto, cerrarlo (mismo keybind para abrir/cerrar)
if pgrep -x rofi >/dev/null; then
    pkill -x rofi
    exit 0
fi

# Current Theme
dir="$HOME/.config/rofi/powermenu/type-2"
theme='style-1'

# CMDs
uptime="$(uptime -p | sed -e 's/up //g' -e 's/hours/horas/g' -e 's/hour/hora/g' -e 's/minutes/minutos/g' -e 's/minute/minuto/g' -e 's/days/días/g' -e 's/day/día/g')"
host=$(hostname)

# Options
shutdown=''
reboot=''
lock=''
suspend=''
logout=''
yes=''
no=''

# Rofi CMD
rofi_cmd() {
	rofi -dmenu \
		-p "Menú de energía" \
		-mesg "Tiempo activo: $uptime" \
		-theme ${dir}/${theme}.rasi
}

# Confirmation CMD
confirm_cmd() {
	rofi -theme-str 'window {location: center; anchor: center; fullscreen: false; width: 250px;}' \
		-theme-str 'mainbox {children: [ "message", "listview" ];}' \
		-theme-str 'listview {columns: 2; lines: 1;}' \
		-theme-str 'element-text {horizontal-align: 0.5;}' \
		-theme-str 'textbox {horizontal-align: 0.5;}' \
		-dmenu \
		-p 'Confirmación' \
		-mesg '¿Estás seguro?' \
		-theme ${dir}/${theme}.rasi
}

# Ask for confirmation
confirm_exit() {
	echo -e "$yes\n$no" | confirm_cmd
}

# Pass variables to rofi dmenu
run_rofi() {
	echo -e "$lock\n$suspend\n$logout\n$reboot\n$shutdown" | rofi_cmd
}

# Execute Command
run_cmd() {
	selected="$(confirm_exit)"
	if [[ "$selected" == "$yes" ]]; then
		if [[ $1 == '--shutdown' ]]; then
			loginctl poweroff
		elif [[ $1 == '--reboot' ]]; then
			loginctl reboot
		elif [[ $1 == '--suspend' ]]; then
			mpc -q pause 2>/dev/null
			amixer set Master mute >/dev/null 2>&1
			loginctl suspend
		elif [[ $1 == '--logout' ]]; then
			# Cierre ordenado para sesión mango (runit user services)
			old=$(pgrep -f '^runsvdir /home/jpablo/.config/runit/sv')
			[ -n "$old" ] && kill $old 2>/dev/null
			for _ in $(seq 1 15); do
				pgrep -f '^runsvdir /home/jpablo/.config/runit/sv' >/dev/null || break
				sleep 1
			done
			pkill mango
		fi
	else
		exit 0
	fi
}

# Actions
chosen="$(run_rofi)"
case ${chosen} in
    $shutdown)
		run_cmd --shutdown
        ;;
    $reboot)
		run_cmd --reboot
        ;;
    $lock)
		if command -v hyprlock >/dev/null 2>&1; then
			hyprlock
		elif [[ -x '/usr/bin/betterlockscreen' ]]; then
			betterlockscreen -l
		elif [[ -x '/usr/bin/i3lock' ]]; then
			i3lock
		fi
        ;;
    $suspend)
		run_cmd --suspend
        ;;
    $logout)
		run_cmd --logout
        ;;
esac
