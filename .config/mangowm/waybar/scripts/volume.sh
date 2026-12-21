#!/usr/bin/env bash
set -euo pipefail

# Prints volume for Waybar and updates instantly on Pulse/PipeWire sink changes.

resolve_sink() {
	if pactl list short sinks 2>/dev/null | awk '{print $2}' | grep -qx 'easyeffects_sink'; then
		echo "easyeffects_sink"
		return
	fi
	pactl get-default-sink 2>/dev/null || true
}

print_volume() {
	local sink vol mute
	sink="$(resolve_sink)"
	if [ -z "${sink:-}" ]; then
		echo "muted"
		return
	fi

	vol="$(pactl get-sink-volume "$sink" 2>/dev/null | awk 'NR==1{for(i=1;i<=NF;i++) if($i ~ /%$/){print $i; exit}}')"
	mute="$(pactl get-sink-mute "$sink" 2>/dev/null | awk '{print $2}')"

	if [ "$mute" = "yes" ] || [ -z "${vol:-}" ] || [ "$vol" = "0%" ]; then
		echo "muted"
	else
		echo "$vol"
	fi
}

print_volume

# Listen for sink/sink-input/server changes and refresh.
pactl subscribe 2>/dev/null | while IFS= read -r line; do
	case "$line" in
		*"'change' on sink "*|*" 'change' on sink "*|*on\ sink*|*on\ server*)
			print_volume
			;;
	esac
done
