#!/bin/bash
set -euo pipefail
cd /boot
test "$(uname -r)" = 6.18.18.c1202-trim
echo '382ba83c22b8a49512fcc1f1692a16df6a56f00d8f15abf5bd16ada66f0fb3e3  fnEnv.txt.preusbc57' | sha256sum -c -
echo 'b8c707f68bfb2108acef1b2fb92b6791612c1ef94ee260977f003f2fb3fd2c34  dtb/rockchip/rk3566-e11-io57.dtb' | sha256sum -c -
grep -qx fdtfile=rockchip/rk3566-e11-usbc57.dtb fnEnv.txt
cmp <(sed 's/rk3566-e11-usbc57.dtb/rk3566-e11-io57.dtb/' fnEnv.txt) fnEnv.txt.preusbc57
install -m644 fnEnv.txt.preusbc57 fnEnv.txt.restore57
mv -T fnEnv.txt.restore57 fnEnv.txt
sync
echo "Original io57 configuration restored for next boot."
