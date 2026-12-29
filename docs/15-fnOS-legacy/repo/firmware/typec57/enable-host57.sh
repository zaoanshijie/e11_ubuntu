#!/bin/bash
# Pin the tested E11 DTB on .57 only, without rebooting.
set -euo pipefail
cd /boot
test "$(uname -r)" = "6.18.18.c1202-trim"
ip -4 -o addr show dev eth0 | grep -q 'inet 192\.168\.5\.57/'
echo '382ba83c22b8a49512fcc1f1692a16df6a56f00d8f15abf5bd16ada66f0fb3e3  fnEnv.txt.preusbc57' | sha256sum -c -
echo 'b8c707f68bfb2108acef1b2fb92b6791612c1ef94ee260977f003f2fb3fd2c34  dtb/rockchip/rk3566-e11-io57.dtb' | sha256sum -c -
echo '20b02553a23474125390989066f9e22656570eea92ac7e63b5e25dba31c437c5  dtb/rockchip/rk3566-e11-usbc57.dtb' | sha256sum -c -
host=f35e53e4d3dd190496749de3b9fa53c61e827ebbacd04133cefb2836f8a2d283
if [ "$(sha256sum fnEnv.txt | cut -d' ' -f1)" != "$host" ]; then
 cmp fnEnv.txt fnEnv.txt.preusbc57
 tmp=$(mktemp /boot/.fnEnv.usbc57.XXXXXX)
 trap 'rm -f -- "$tmp"' EXIT
 sed 's|^fdtfile=rockchip/rk3566-e11-io57.dtb$|fdtfile=rockchip/rk3566-e11-usbc57.dtb|' fnEnv.txt >"$tmp"
 echo "$host  $tmp" | sha256sum -c -
 chmod --reference=fnEnv.txt "$tmp"
 sync -f "$tmp"
 mv -T "$tmp" fnEnv.txt
 sync -f /boot
fi
echo "$host  fnEnv.txt" | sha256sum -c -
grep '^fdtfile=' fnEnv.txt
