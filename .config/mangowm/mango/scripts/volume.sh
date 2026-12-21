#!/usr/bin/env bash
set -euo pipefail

# Control volume for BOTH Easy Effects sink and the internal analog sink.
# Keeps Easy Effects as the default/routed sink, but adjusts volume on both.
# Also shows a SwayOSD indicator.
STEP="${STEP:-5}"
LOG="/tmp/mango-volume.log"

log() { printf '%s %s\n' "$(date '+%F %T')" "$*" >>"$LOG" 2>/dev/null || true; }

resolve_ee_sink() {
	if pactl list short sinks 2>/dev/null | awk '{print $2}' | grep -qx 'easyeffects_sink'; then
		echo "easyeffects_sink"
	fi
}

resolve_hw_sink() {
	# first non-easyeffects sink (usually the real hardware output)
	pactl list short sinks 2>/dev/null | awk '$2 != "easyeffects_sink" {print $2; exit}'
}

EE_SINK="$(resolve_ee_sink || true)"
HW_SINK="$(resolve_hw_sink || true)"
DEFAULT_SINK="$(pactl get-default-sink 2>/dev/null || true)"
export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"

# Targets: both sinks when available (deduped)
targets=()
add_target() {
	local s="$1"
	[ -n "$s" ] || return 0
	local t
	for t in "${targets[@]:-}"; do [ "$t" = "$s" ] && return 0; done
	targets+=("$s")
}
add_target "${EE_SINK:-}"
add_target "${HW_SINK:-}"
# Fallback to default sink if nothing found
if [ ${#targets[@]} -eq 0 ] && [ -n "$DEFAULT_SINK" ]; then
	targets+=("$DEFAULT_SINK")
fi

ensure_routing() {
	# Keep Easy Effects as default output and move existing streams there.
	# (Do NOT force HW volume to 100%; user wants both controlled.)
	if [ -n "${EE_SINK:-}" ]; then
		pactl set-default-sink "$EE_SINK" >/dev/null 2>&1 || true
		for id in $(pactl list short sink-inputs 2>/dev/null | awk '{print $1}'); do
			# only move if not already on EE sink
			cur_sink="$(pactl list short sink-inputs 2>/dev/null | awk -v id="$id" '$1==id{print $2; exit}')"
			[ "$cur_sink" = "$(pactl list short sinks | awk -v n="$EE_SINK" '$2==n{print $1; exit}')" ] && continue
			pactl move-sink-input "$id" "$EE_SINK" >/dev/null 2>&1 || true
		done
	fi
}

get_volume_pct() {
	local sink="$1"
	pactl get-sink-volume "$sink" | awk 'NR==1{for(i=1;i<=NF;i++) if($i ~ /%$/){gsub(/%/,"",$i); print $i; exit}}'
}

get_volume_frac() {
	local sink="$1"
	pactl get-sink-volume "$sink" | awk 'NR==1{for(i=1;i<=NF;i++) if($i ~ /%$/){gsub(/%/,"",$i); printf "%.2f", $i/100; exit}}'
}

is_muted() {
	local sink="$1"
	pactl get-sink-mute "$sink" | grep -qi 'yes'
}

# OSD reflects Easy Effects sink if present, else first target
osd_sink() {
	if [ -n "${EE_SINK:-}" ]; then echo "$EE_SINK"; else echo "${targets[0]:-$DEFAULT_SINK}"; fi
}

show_osd() {
	local sink vol muted icon pct
	sink="$(osd_sink)"
	[ -n "$sink" ] || return 0
	vol="$(get_volume_frac "$sink")"
	[ -n "$vol" ] || vol="0.00"
	pct="$(awk "BEGIN{printf \"%d\", $vol*100}")"
	muted="false"
	if is_muted "$sink"; then muted="true"; fi

	if [ "$muted" = "true" ] || awk "BEGIN{exit !($vol <= 0.0001)}"; then
		icon="audio-volume-muted"
	elif awk "BEGIN{exit !($vol < 0.34)}"; then
		icon="audio-volume-low"
	elif awk "BEGIN{exit !($vol < 0.67)}"; then
		icon="audio-volume-medium"
	else
		icon="audio-volume-high"
	fi

	swayosd-client --custom-icon "$icon" --custom-progress "$vol" --custom-progress-text "${pct}%" >/dev/null 2>&1 || true
}

set_volume_pct() {
	local sink="$1" pct="$2"
	[ "$pct" -lt 0 ] && pct=0
	[ "$pct" -gt 100 ] && pct=100
	pactl set-sink-volume "$sink" "${pct}%"
}

cmd="${1:-}"
log "cmd=$cmd ee=${EE_SINK:-none} hw=${HW_SINK:-none} targets=${targets[*]:-none}"

case "$cmd" in
	up|raise)
		ensure_routing
		for s in "${targets[@]}"; do
			pactl set-sink-mute "$s" 0
			cur="$(get_volume_pct "$s")"
			new=$(( ${cur:-0} + STEP ))
			[ "$new" -gt 100 ] && new=100
			set_volume_pct "$s" "$new"
		done
		show_osd
		;;
	down|lower)
		ensure_routing
		for s in "${targets[@]}"; do
			cur="$(get_volume_pct "$s")"
			new=$(( ${cur:-0} - STEP ))
			[ "$new" -lt 0 ] && new=0
			set_volume_pct "$s" "$new"
		done
		show_osd
		;;
	mute-toggle|mute)
		ensure_routing
		# Toggle based on EE/master state, then apply to all targets
		master="$(osd_sink)"
		if [ -n "$master" ] && is_muted "$master"; then
			action=0
		else
			action=1
		fi
		for s in "${targets[@]}"; do
			pactl set-sink-mute "$s" "$action"
		done
		show_osd
		;;
	mic-mute-toggle)
		pactl set-source-mute @DEFAULT_SOURCE@ toggle
		if pactl get-source-mute @DEFAULT_SOURCE@ | grep -qi 'yes'; then
			swayosd-client --custom-icon "microphone-sensitivity-muted" --custom-message "Mic muted" >/dev/null 2>&1 || true
		else
			vol="$(pactl get-source-volume @DEFAULT_SOURCE@ | awk 'NR==1{for(i=1;i<=NF;i++) if($i ~ /%$/){gsub(/%/,"",$i); printf "%.2f", $i/100; exit}}')"
			pct="$(awk "BEGIN{printf \"%d\", ${vol:-0}*100}")"
			swayosd-client --custom-icon "microphone-sensitivity-high" --custom-progress "${vol:-0}" --custom-progress-text "${pct}%" >/dev/null 2>&1 || true
		fi
		;;
	set)
		val="${2:?Usage: $0 set <0-100>}"
		ensure_routing
		for s in "${targets[@]}"; do
			pactl set-sink-mute "$s" 0
			set_volume_pct "$s" "$val"
		done
		show_osd
		;;
	get)
		get_volume_pct "$(osd_sink)"
		;;
	*)
		echo "Usage: $0 {up|down|mute-toggle|mic-mute-toggle|set <0-100>|get}" >&2
		exit 1
		;;
esac
