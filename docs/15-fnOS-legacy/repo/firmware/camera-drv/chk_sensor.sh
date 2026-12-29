#!/bin/sh
echo "=== 1. 有没有 i2c 工具"
for t in i2cdetect i2cget i2cset; do
  command -v $t >/dev/null && echo "  有 $t" || echo "  无 $t"
done

echo
echo "=== 2. I2C 总线列表"
ls -l /dev/i2c-* 2>/dev/null | sed 's/^/  /' || echo "  (没有 /dev/i2c-*)"
for b in /sys/bus/i2c/devices/i2c-*; do
  [ -d "$b" ] || continue
  n=$(basename $b)
  name=$(cat $b/name 2>/dev/null)
  echo "  $n : $name"
done

echo
echo "=== 3. i2c-2 上的设备"
ls /sys/bus/i2c/devices/ | grep '^2-' | sed 's/^/  /'
echo "  --- 2-0030 的 driver:"
readlink -f /sys/bus/i2c/devices/2-0030/driver 2>/dev/null | sed 's/^/    /'
echo "  --- 2-0030 的 modalias:"
cat /sys/bus/i2c/devices/2-0030/modalias 2>/dev/null | sed 's/^/    /'

echo
echo "=== 4. 用 i2cdetect 扫 i2c-2（看哪些地址应答）"
if command -v i2cdetect >/dev/null 2>&1; then
  i2cdetect -y 2 2>&1 | sed 's/^/  /'
else
  echo "  (没装 i2c-tools)"
  echo "  --- 试试装:"
  if command -v apt-get >/dev/null 2>&1; then
    echo "    apt-get install -y i2c-tools"
  fi
fi

echo
echo "=== 5. 传感器相关的 GPIO 状态"
for g in /sys/class/gpio/gpio*; do
  [ -d "$g" ] || continue
  lbl=$(cat $g/label 2>/dev/null)
  case "$lbl" in
    *pwdn*|*avdd*|*iren*|*irpwr*|*cam*|*sensor*)
      echo "  $(basename $g) label=$lbl dir=$(cat $g/direction 2>/dev/null) value=$(cat $g/value 2>/dev/null)"
      ;;
  esac
done
echo "  (gpiod 管理的脚不会出现在 /sys/class/gpio)"

echo
echo "=== 6. sc2336 驱动的完整 probe 日志"
dmesg | grep -i 'sc2336' | sed 's/^/  /'

echo
echo "=== 7. 传感器节点 DT 属性（live）"
D=/sys/firmware/devicetree/base/i2c@fe5b0000/sc2336@30
if [ -d "$D" ]; then
  for f in "$D"/*; do
    [ -f "$f" ] || continue
    b=$(basename $f)
    case "$b" in
      compatible|status|reg|clock-names|rockchip,camera-module-*)
        printf "  %-34s = %s\n" "$b" "$(tr '\0' ' ' < $f 2>/dev/null)"
        ;;
      pwdn-gpios|avdd-gpios|irpwr-gpios|iren-gpios|clocks|power-domains|pinctrl-0)
        printf "  %-34s = %s\n" "$b" "$(od -An -tx4 $f 2>/dev/null | tr -s ' ')"
        ;;
    esac
  done
fi

echo
echo "=== 8. cam-clkout0 有没有被应用（xvclk）"
ls /sys/kernel/debug/pinctrl/ 2>/dev/null | sed 's/^/  /' || echo "  (debugfs pinctrl 没有)"
