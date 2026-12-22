#!/bin/sh
# AIUniBOX E11: rotate the internal 720x1280 portrait MIPI-DSI panel to landscape
# (LXQt/X11). Matches kernel bootargs fbcon=rotate:3. Only touches DSI/LVDS outputs,
# even when HDMI is connected and enumerated first.
[ -n "$DISPLAY" ] || exit 0

rotate_outputs() {
    rotated=0
    for out in $(xrandr --query 2>/dev/null | awk '/ connected/{print $1}'); do
        case "$out" in
            DSI*|dsi*|LVDS*|lvds*)
                xrandr --output "$out" --rotate left 2>/dev/null && rotated=1
                ;;
        esac
    done
    [ "$rotated" = 1 ]
}

i=0
while [ "$i" -lt 30 ]; do
    if rotate_outputs; then
        exit 0
    fi
    i=$((i + 1))
    sleep 1
done
exit 0
