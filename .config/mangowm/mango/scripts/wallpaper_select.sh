#!/usr/bin/env bash
# Selector de wallpapers (carrusel) con matuwall
# Toggle: si ya está abierto, cerrarlo
if pgrep -x matuwall >/dev/null; then
  pkill -x matuwall
  exit 0
fi

exec matuwall --carousel
