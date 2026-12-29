#!/bin/bash
set -euo pipefail
cd /home/admin/e11-typec57
echo 'b8c707f68bfb2108acef1b2fb92b6791612c1ef94ee260977f003f2fb3fd2c34  io57.dtb' | sha256sum -c -
f=rk3566-e11-usbc57.dtb
cp io57.dtb "$f"
c=/i2c@fdd40000/husb311@4e
p=$c/connector
r=/regulator-vcc5v0-usb2-otg
test "$(fdtget -tx "$f" /pinctrl/gpio@fe770000 phandle)" = 4b
test "$(fdtget -tx "$f" "$r" phandle)" = b3
test "$(fdtget -tx "$f" "$r" pinctrl-0)" = c9
test "$(fdtget -tx "$f" /pinctrl/pcfg-pull-up phandle)" = b8
test "$(fdtget -tx "$f" /pinctrl/pcfg-pull-none phandle)" = b6
fdtput -ts "$f" /usb@fcc00000 dr_mode host
fdtput -tx "$f" /pinctrl/usb/vcc5v0_usb2_otg_en rockchip,pins 4 15 0 b6
fdtput -tx "$f" "$r" gpio 4b 15 0
fdtput -c "$f" /pinctrl/husb311 /pinctrl/husb311/husb311-int
fdtput -tx "$f" /pinctrl/husb311/husb311-int rockchip,pins 0 15 0 b8
fdtput -tx "$f" /pinctrl/husb311/husb311-int phandle 7f0
fdtput -ts "$f" "$c" compatible hynetek,husb311 richtek,rt1711h
fdtput -ts "$f" "$c" pinctrl-names default
fdtput -tx "$f" "$c" pinctrl-0 7f0
fdtput -tx "$f" "$c" vbus-supply b3
for prop in try-power-role op-sink-microwatt sink-pdos source-pdos;do fdtput -d "$f" "$p" "$prop";done
fdtput -ts "$f" "$p" data-role host
fdtput -ts "$f" "$p" power-role source
fdtput "$f" "$p" pd-disable
fdtput -ts "$f" "$p" typec-power-opmode default
fdtget -p "$f" "$r" | grep -Eq 'regulator-(always|boot)-on' && exit 2
dtc -q -q -I dtb -O dts "$f" >host.dts
dtc -q -q -I dtb -O dts io57.dtb >io.dts
diff -u io.dts host.dts || test $? = 1
sed 's/rk3566-e11-io57.dtb/rk3566-e11-usbc57.dtb/' fnEnv.before >fnEnv.host
sha256sum "$f"
