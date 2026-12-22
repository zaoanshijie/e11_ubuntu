#!/bin/sh
# AIUniBOX E11: rotate the internal 720x1280 portrait MIPI-DSI panel to landscape
# (LXQt/X11). Matches kernel bootargs fbcon=rotate:3. Only touches DSI/LVDS outputs.
[ -n "$DISPLAY" ] || exit 0
OUT=""
i=0
while [ "$i" -lt 30 ]; do
    OUT=$(xrandr --query 2>/dev/null | awk '/ connected/{print $1; exit}')
    [ -n "$OUT" ] && break
    i=$((i + 1))
    sleep 1
done
[ -n "$OUT" ] || exit 0
case "$OUT" in
    DSI*|dsi*|LVDS*|lvds*)
        xrandr --output "$OUT" --rotate left 2>/dev/null || true
        ;;
esac
exit 0
