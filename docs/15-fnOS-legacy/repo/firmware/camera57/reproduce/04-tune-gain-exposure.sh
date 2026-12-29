#!/bin/sh
# 调 exposure/gain 抓对比图
D=/usr/local/lib/e11-gc2083
G=/sys/module/e11gc/parameters

try() {
  Gv=$1; Ev=$2; Tag=$3
  echo "$Gv" > $G/gain 2>/dev/null
  echo "$Ev" > $G/exposure 2>/dev/null
  sleep 1
  timeout 30 /usr/local/sbin/e11-camera jpg > /tmp/try_$Tag.jpg 2>/tmp/try_$Tag.err
  Sz=$(stat -c%s /tmp/try_$Tag.jpg 2>/dev/null)
  # 统计亮度：用 python 读 jpeg 均值
  Mean=$(python3 -c "
from PIL import Image
im=Image.open('/tmp/try_$Tag.jpg').convert('L')
import statistics
px=list(im.resize((160,90)).getdata())
print('%.1f' % (sum(px)/len(px)))
" 2>/dev/null)
  echo "  gain=$Gv exposure=$Ev -> ${Sz} B  平均亮度=$Mean"
}

echo "=== 当前参数"
echo "  gain=$(cat $G/gain 2>/dev/null) exposure=$(cat $G/exposure 2>/dev/null)"
echo
echo "=== 逐档对比（亮度 0-255，目标 60~110 比较合适）"
try 2 675    g2e675
try 2 2000   g2e2000
try 4 2000   g4e2000
try 4 5000   g4e5000
try 8 5000   g8e5000
try 8 10000  g8e10000

echo
echo "=== 文件清单"
ls -la /tmp/try_*.jpg 2>/dev/null | awk '{print "  "$5" B  "$9}'
