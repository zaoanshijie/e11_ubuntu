#!/bin/sh
# 声卡探测：按名字找 card 号（HDMI 可能占着 card 0）
CARD_NAME="rockchip,i2s1-sound"

detect_card() {
  [ -r /proc/asound/cards ] || return 1
  # 格式: " 0 [HDMI           ]: simple-card - HDMI"
  awk -v want="$CARD_NAME" '
    index($0, want) > 0 {
      head = $0
      sub(/\[.*/, "", head)
      gsub(/[ \t]/, "", head)
      if (head ~ /^[0-9]+$/) { print head; exit }
    }' /proc/asound/cards
}

CARD=$(detect_card)
if [ -z "$CARD" ]; then
  echo "  ✗ 找不到声卡 '$CARD_NAME'"
  echo "  /proc/asound/cards:"
  cat /proc/asound/cards 2>/dev/null | sed 's/^/      /'
  exit 1
fi

echo "  ✓ 声卡 '$CARD_NAME' = card $CARD"
echo
echo "  --- 全部声卡:"
cat /proc/asound/cards 2>/dev/null | sed 's/^/    /'
echo
echo "  --- 音量控件:"
amixer -c "$CARD" scontrols 2>&1 | sed 's/^/    /'
for c in "Playback Volume Left" "Playback Volume Right"; do
  printf "    %-24s " "$c"
  amixer -c "$CARD" cget name="$c" 2>/dev/null | grep ': values=' | sed 's/.*: values=//'
done
echo
echo "  --- 播放设备:"
aplay -l 2>/dev/null | sed 's/^/    /' || echo "    (没有 aplay)"
