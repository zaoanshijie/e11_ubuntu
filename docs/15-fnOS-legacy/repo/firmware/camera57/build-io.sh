#!/bin/sh
set -eu
echo '3808f2d8a2e6e233f14bcee8afeec8804da9733c5bf6952267a777f2641ad60d  vi.dtb'|sha256sum -c -
dtc -q -I dtb -O dts vi.dtb > io.dts
cat peripherals.dtsi >> io.dts
dtc -I dts -O dtb io.dts -o io.dtb 2>io.warn
sed 's/e11-vi57/e11-io57/' env.vi >env.io
fdtget -tx io.dtb /spi@fe640000 pinctrl-0
grep -Ei 'pdm|dmic|e11-mic|fe640|phandle.*duplicate' io.warn || true
sha256sum io.dtb
