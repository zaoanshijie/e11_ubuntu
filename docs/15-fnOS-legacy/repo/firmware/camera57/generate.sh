#!/bin/sh
set -eu
echo "01f1fa5df8edeb0523c8a68ad5d7799cf9b5a7e3eb4c5f9a065a18fdda864a4e  base.dtb" | sha256sum -c -
dtc -q -I dtb -O dts base.dtb >base.dts
cat base.dts camera.dtsi > test.dts
dtc -q -I dts -O dtb test.dts -o test.dtb
fdtget -tx test.dtb /i2c@fe5b0000 pinctrl-0
fdtget -ts test.dtb /i2c@fe5b0000 status
sha256sum test.dtb
