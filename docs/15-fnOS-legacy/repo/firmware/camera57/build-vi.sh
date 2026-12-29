#!/bin/sh
set -eu
echo "01f1fa5df8edeb0523c8a68ad5d7799cf9b5a7e3eb4c5f9a065a18fdda864a4e  base.dtb" | sha256sum -c -
dtc -q -I dtb -O dts base.dtb >base.dts
cat base.dts vi.dtsi > vi.dts
dtc -q -I dts -O dtb vi.dts -o vi.dtb
fdtget -tx vi.dtb /i2c@fe5b0000 pinctrl-0
fdtget -ts vi.dtb /i2c@fe5b0000 status
sha256sum vi.dtb

