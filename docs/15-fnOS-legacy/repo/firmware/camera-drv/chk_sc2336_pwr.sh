#!/bin/bash
SRC="/mnt/e/Users/YUAN_YI/Documents/hana agent/e11-fnnas/firmware/split/rk-media-src"
cd "$SRC"
F=drivers/media/i2c/sc2336.c

echo "=== 1. probe 函数顺序（看读 ID 前有没有上电）"
grep -n -A70 'static int sc2336_probe' "$F" | head -90 | sed 's/^/  /'

echo
echo "=== 2. GPIO 相关：pwdn / avdd / iren / irpwr / reset 怎么拿、怎么设"
grep -n 'gpiod\|gpio\|pwdn\|avdd\|iren\|irpwr\|reset' "$F" | head -50 | sed 's/^/  /'

echo
echo "=== 3. 上电函数（sc2336_power_on / __power_on 之类）"
grep -n -A40 'static int sc2336_power_on\|static int __sc2336_power_on\|sc2336_sensor_power_on' "$F" | head -60 | sed 's/^/  /'

echo
echo "=== 4. 读 ID 的函数"
grep -n -B4 -A25 'Unexpected sensor id' "$F" | sed 's/^/  /'
echo
echo "  --- 读 ID 前面的准备:"
grep -n -B30 'Unexpected sensor id' "$F" | head -45 | sed 's/^/  /'

echo
echo "=== 5. 驱动期望的 pinctrl 状态名（default / sleep）"
grep -n 'pinctrl\|pinstate\|PINCTRL' "$F" | sed 's/^/  /'
