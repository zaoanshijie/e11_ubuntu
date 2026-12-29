#!/bin/sh
echo "=== 1. 现在有几条 I2C 总线"
for b in /sys/bus/i2c/devices/i2c-*; do
  [ -d "$b" ] || continue
  echo "  $(basename $b) : $(cat $b/name 2>/dev/null)"
done

echo
echo "=== 2. 逐条扫描（找任何有应答的地址）"
for b in 0 1 2 3 4 5; do
  if [ -e /dev/i2c-$b ]; then
    echo "  --- i2c-$b:"
    i2cdetect -y $b 2>&1 | sed 's/^/      /'
  fi
done

echo
echo "=== 3. 有应答的地址汇总"
for b in 0 1 2 3 4 5; do
  [ -e /dev/i2c-$b ] || continue
  hits=$(i2cdetect -y $b 2>/dev/null | tr -s ' ' '\n' | grep -E '^[0-9a-f]{2}$' | tr '\n' ' ')
  [ -n "$hits" ] && echo "  i2c-$b: $hits"
done

echo
echo "=== 4. 各条总线上的已注册设备"
ls /sys/bus/i2c/devices/ | grep -E '^[0-9]+-' | sed 's/^/  /'

echo
echo "=== 5. pinctrl 现状"
D=/sys/kernel/debug/pinctrl/pinctrl-rockchip-pinctrl
grep -iE 'gpio0-3\b|gpio0-4\b|gpio0-13|gpio0-14|gpio4-12|gpio4-13' "$D/pinmux-pins" 2>/dev/null | sed 's/^/  /'
