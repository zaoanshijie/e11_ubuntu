# AIUniBOX E11 在 fnOS 下的 USB 3.0 硬盘适配与复现指南

2026-12-14 · RK3566 · 蓝色 USB-A 口 · HIKSEMI `0bda:9220`

**如果硬盘盒已经以 5000M 连接，却偶尔显示 0 B、接入后等待几十秒或带盘开机很慢，先看第 1～5 节。** 对这款硬盘盒，最终有效的改动是让 Linux 使用 `usb-storage` 的 Bulk-Only Transport（BOT）代替 UAS。USB 链路仍为 5 Gbps。第 6 节单独记录 E11 板级供电和控制器适配，只供需要移植设备树的人使用。

| 你的现象 | 建议先做什么 |
| --- | --- |
| `0bda:9220`、`Driver=uas, 5000M`，容量异常或反复复位 | 保留当前设备树，先对这个 ID 做兼容模式对照 |
| 设备正常、容量稳定、没有复位 | 保留原有配置，记录基线即可 |
| 只能协商到 480M，或者连 VID:PID 都读不出 | 先确认插口、USB 3.x 数据线、接触和供电。没有枚举成功时，存储驱动还没接管 |
| 其他硬盘盒或机械盘出现异常 | 记录自己的 VID:PID 和健康信息，换线、换主机或用独立供电的集线器对照。不要直接套用本案例的 ID |
| 自行移植 E11，原镜像缺少 USB-A 供电或控制器配置 | 先读第 2、6、7 节，每次只改一层并重启验收 |

## 1. 测试环境与判断依据

| 项目 | 实测环境 |
| --- | --- |
| 主机 | AIUniBOX E11，Rockchip RK3566，独立电源供电 |
| 系统 | fnOS 1.2.1202，Linux `6.18.18.c1202-trim`，arm64 |
| 启动方式 | U-Boot 从启动分区读取 `fnEnv.txt`，加载 `dtb/` 下的设备树 |
| 蓝色 USB-A | `fd000000.usb`，HIKSEMI `0bda:9220`，bcdDevice `f1.00`，USB 总线供电 |
| SSD | Samsung MZNTY128HDHP-00000，128 GB，250069680 个 512 字节逻辑扇区，约 119.2 GiB |
| 并发对照 | Type-C 已单独适配为 Host，`fcc00000.usb`，Fanxiang F376，480M，约 58.6 GiB |
| 适用边界 | 一台样机、一种盒盘组合。四轮重启都在第 6 节的板级配置上完成，未单独验证其他镜像、板号或硬盘盒固件 |

USB 设备先完成枚举，随后存储驱动读取盘的容量。故障时系统能看到桥接芯片和 5 Gbps 链路，但读取容量的两种 SCSI 命令都失败了。下列日志摘自同一次异常启动，方括号为内核启动后的秒数，设备名只在该轮有效。

```text
[    2.760846] usb 3-1: new SuperSpeed USB device number 2 using xhci-hcd
[   45.064041] sd 0:0:0:0: [sda] Read Capacity(16) failed: Result: hostbyte=0x07 driverbyte=DRIVER_OK
[   93.263658] sd 0:0:0:0: [sda] Read Capacity(10) failed: Result: hostbyte=0x07 driverbyte=DRIVER_OK
[  124.041486] usb 3-1: reset SuperSpeed USB device number 2 using xhci-hcd
[  124.275875] sd 0:0:0:0: [sda] 0 512-byte logical blocks: (0 B/0 B)
```

**遇到 0 B 时别点初始化、建池或格式化。** 先确认驱动能否恢复正确容量。这个案例中切换协议后，原分区和阵列重新出现。没有重建分区表。

## 2. 识别设备、核对启动链并备份

以下命令在 NAS 的 Bash 中运行。先备份重要数据，确认有办法离线访问启动分区。建议用可替换的测试盘，暂停下载、录像、同步和其他写入，避开阵列重建或校验。不要对在用存储池、系统盘或已挂载的卷做拔插、强制解绑或 USB 复位。fnOS 可能自动组装阵列并更新元数据，即使测试命令只读。

### 2.1 记录原始状态

```bash
uname -r
tr '\0' '\n' < /proc/device-tree/compatible
lsusb
lsusb -t
lsblk -o NAME,MODEL,SIZE,TRAN,FSTYPE,MOUNTPOINTS
cat /proc/mdstat
cat /proc/sys/kernel/random/boot_id
sudo journalctl -k -b -o short-monotonic --no-pager |
  grep -Ei 'SuperSpeed|Read Capacity|logical blocks|uas_eh|USB disconnect|I/O error|error -71'
```

没有 journal 日志时改用 `sudo dmesg`。通过 `lsusb` 左侧的 Bus / Device 编号与 `lsusb -t` 的 Bus / Dev 对应，确认目标的驱动和速率。硬盘盒的 USB ID 与盒内 SSD 型号是两件事。重启后总线号、盘符和阵列编号都可能变化。

下面的脚本直接从 sysfs 关联 USB ID、端口、驱动和磁盘，可在每轮重启后重复执行。若同 ID 有多个设备，会全部列出。

```bash
for u in /sys/bus/usb/devices/*-*; do
  [ -f "$u/idVendor" ] && [ -f "$u/idProduct" ] || continue
  [ "$(cat "$u/idVendor"):$(cat "$u/idProduct")" = 0bda:9220 ] || continue
  echo "USB $(basename "$u")  $(cat "$u/speed") Mbit/s"
  for intf in "$u"/*:*; do
    [ -L "$intf/driver" ] && readlink -f "$intf/driver"
  done
  for disk in "$u"/*:*/host*/target*/*/block/sd*; do
    [ -d "$disk" ] || continue
    lsblk -o NAME,MODEL,SIZE,FSTYPE,MOUNTPOINTS "/dev/$(basename "$disk")"
  done
done
```

### 2.2 确认自己的引导脚本支持此写法

```bash
findmnt -M /boot
sudo grep -nE 'env import|fnEnv.txt|usb-storage.quirks|dtb/.*fdtfile' /boot/boot.cmd
sudo grep -E '^(fdtfile|usbstoragequirks|extraargs)=' /boot/fnEnv.txt
tr ' ' '\n' < /proc/cmdline | grep '^usb-storage.quirks='
cat /sys/module/usb_storage/parameters/quirks
```

样机的 `boot.cmd` 导入 `fnEnv.txt`，并在内核命令行中包含 `usb-storage.quirks=${usbstoragequirks}`。原系统的运行参数为 `usb-storage.quirks=`，值为空。若源码和实际启动脚本不一致，以重启后的 `/proc/cmdline` 为准。

若使用 GRUB、extlinux 或其他引导链，先查明该镜像如何设置内核参数。应传给 Linux 的参数是 `usb-storage.quirks=0bda:9220:u`。不要在不支持上述变量的机器上照搬 `fnEnv.txt` 操作，也不要直接编辑二进制 `boot.scr`。

### 2.3 备份当前可启动版本

下面假设 `/boot` 是单独挂载的启动分区，且 `fdtfile` 指向 `/boot/dtb/rockchip/` 下的文件。先核对命令输出。备份目录固定为 `/root/e11-usb-original`，若已存在，脚本停止以保留原件。

```bash
sudo bash <<'BACKUP'
set -eu
mountpoint -q /boot
cd /boot
test "$(grep -c '^fdtfile=' fnEnv.txt)" = 1
f=$(sed -n 's/^fdtfile=//p' fnEnv.txt)
[[ "$f" =~ ^rockchip/[a-zA-Z0-9_.+-]+\.dtb$ ]]
test -s "dtb/$f"
b=/root/e11-usb-original
mkdir -m 700 "$b"
cp -p fnEnv.txt boot.cmd boot.scr "$b/"
cp -p "dtb/$f" "$b/original.dtb"
cd "$b"
sha256sum fnEnv.txt boot.cmd boot.scr original.dtb > SHA256SUMS
sha256sum -c SHA256SUMS
BACKUP
```

确认四项均为 `OK`，在管理电脑上另存一份并核对校验值。可用 fnOS 文件管理器通过自己的私有目录中转。备份包含启动文件与当前 DTB，用户数据和系统镜像需另备。不可把含个人启动参数的备份直接提交到公共仓库。

## 3. 仅为目标硬盘盒启用兼容模式

适用于第 2 节已确认的启动链。用 `sudoedit /boot/fnEnv.txt` 编辑，或使用系统已有的文本编辑器。保留原来的内核、设备树及其他行，使用纯文本和 LF 换行。

如果没有 `usbstoragequirks`，新增一行。如果已有空值，在原行填入值。

```ini
usbstoragequirks=0bda:9220:u
```

- `0bda` 是 VID，`9220` 是 PID，`u` 表示忽略 UAS。它会影响所有匹配这个 ID 的设备，无法区分同 ID 下的单个序列号。
- 如果已有其他条目，在同一行用英文逗号追加。例如 `usbstoragequirks=1234:5678:s,0bda:9220:u`。前一项仅演示语法，不要照抄。
- 若已有同一 VID:PID，保留已有标志并在该项末尾补一个 `u`，例如 `0bda:9220:s` 改为 `0bda:9220:su`。已有 `u` 不重复加。不要同时在 `extraargs` 中写第二份内核参数，也不用全局禁用 UAS。

检查差异。仅修改硬盘盒时，预期只有上面这一项变化。若同时有其他更改，先核对再继续。这里 `diff` 返回 1 表示存在差异。

```bash
sudo diff -u /root/e11-usb-original/fnEnv.txt /boot/fnEnv.txt
sudo grep -n '^usbstoragequirks=' /boot/fnEnv.txt
```

确认没有业务写入和阵列后台任务后，保留硬盘连接，从 fnOS 正常重启，或单独执行下面的命令。SSH 会断开。

```bash
sudo sync
sudo systemctl reboot
```

## 4. 怎样验证修复是否生效

### 4.1 先看配置，再看设备

重连 SSH 后重复第 2.1 节，比较启动编号并执行以下命令。

```bash
cat /proc/sys/kernel/random/boot_id
tr ' ' '\n' < /proc/cmdline | grep '^usb-storage.quirks='
cat /sys/module/usb_storage/parameters/quirks
lsusb -t
lsblk -o NAME,MODEL,SIZE,FSTYPE,MOUNTPOINTS
cat /proc/mdstat
sudo journalctl -k -b -o short-monotonic --no-pager |
  grep -Ei 'UAS is ignored|SuperSpeed|Read Capacity|logical blocks|reset .*USB|USB disconnect|I/O error|error -71'
```

对照以下四项验收。

1. 启动编号变化，命令行和模块参数均含 `0bda:9220:u`。若命令行缺值，回查引导脚本和实际启动分区。
2. 目标盒显示 `Driver=usb-storage, 5000M`。常见日志为 `UAS is ignored for this device, using usb-storage instead`。若仍为 `uas`，检查 VID:PID 和重复参数。若显示 480M，另查高速链路。
3. 容量与自己的磁盘相符，原分区存在，预期的阵列、卷和挂载点恢复。兼容模式下型号可能仅显示硬盘盒名称。新盘不一定有分区；本例 SSD 没有挂载文件系统，也没有新建存储池。
4. 同时观察该端口是否出现意外复位、掉盘、容量失败或 I/O 错误。核对事件对应的物理设备，避免把 Type-C U 盘的错误算到 USB-A SSD 上。

### 4.2 可选的只读负载测试

以下脚本只对唯一匹配的 `0bda:9220` 设备执行直接读取，要求仅有一块盘、容量至少 12 GiB、使用兼容驱动。先用第 2.1 节核对设备。仅使用健康的测试盘，出现错误或异常声音就停止，不对已报健康故障的盘反复施压。输出目标固定为 `/dev/null`。

```bash
sudo bash <<'READTEST'
set -euo pipefail
shopt -s nullglob
boxes=()
for u in /sys/bus/usb/devices/*-*; do
  [[ -f "$u/idVendor" && -f "$u/idProduct" ]] || continue
  if [[ "$(cat "$u/idVendor"):$(cat "$u/idProduct")" == 0bda:9220 ]]; then
    boxes+=("$u")
  fi
done
(( ${#boxes[@]} == 1 )) || { echo "需要且只能接一个匹配的硬盘盒"; exit 1; }
u=${boxes[0]}
disks=("$u"/*:*/host*/target*/*/block/sd*)
(( ${#disks[@]} == 1 )) || { echo "未找到唯一磁盘"; exit 1; }
disk=${disks[0]}
iface=${disk%%/host*}
[[ "$(basename "$(readlink -f "$iface/driver")")" == usb-storage ]]
dev=/dev/$(basename "$disk")
[[ -b "$dev" && "$(cat "$disk/size")" -ge 25165824 ]]
lsblk -o NAME,MODEL,SIZE,MOUNTPOINTS "$dev"
timeout 120 dd if="$dev" of=/dev/null bs=1M skip=8192 count=4096 iflag=direct
READTEST
```

预期读完 4096 个块，共 4 GiB。结束后复查内核日志。直接读取绕过页缓存，但无法阻止 NAS 服务写入元数据。若设备已在内核中等待 I/O，`timeout` 也可能无法立即结束任务，不要直接断电。

### 4.3 复现带盘重启与热接入

- **带盘重启**。同一块盘、同一根线、同一个口，保留连接，连续做两轮完整重启。每轮等系统服务就绪，记录启动编号、容量出现时间、驱动、阵列状态与读测试结果。用另一台电脑持续 ping，记录首次无响应至恢复的间隔。网络恢复后还需验证容量。
- **热接入**。普通用户可用未加入存储池的备用盘。确认系统安全弹出完成后再拔出，先在 SSH 执行 `sudo dmesg -w`，插回同一端口，记录首次出现 SuperSpeed 到识别容量的时间，按 Ctrl+C 结束。没有安全弹出选项或仍被阵列占用时跳过拔插。仅卸载文件系统不能保证磁盘已释放。
- **本次对照方法**。为避免手动拔线，实测先停用测试盘对应的逻辑卷和阵列，再通过软件重新授权 USB 设备及重启目标端口。端口测试先注销 SCSI 设备。它能验证重新枚举，不能模拟接触抖动、启动浪涌或真实物理插拔。首次直接撤销授权曾记录缓存同步失败，因此请勿对正在使用的磁盘照搬底层操作。

## 5. 样机实测结果

| 自动重启 | 重启前 → 启动后 | 网络不可达约 | SSD 结果 |
| --- | --- | ---: | --- |
| 1 | 临时 BOT → UAS | 45 秒 | 8.88 秒识别容量 |
| 2 | UAS → UAS | 153 秒 | 容量读取失败，复位后仍为 0 B |
| 3 | UAS → BOT | 41 秒 | 3.99 秒识别容量，阵列恢复 |
| 4 | BOT → BOT | 38 秒 | 3.95 秒识别容量，阵列恢复 |

时间分别来自管理端 ping 采样和内核启动时间戳，不能相互代替。四轮均无人工断电。第 2 轮以太网约在启动后 131 秒才建立链路，期间 Type-C U 盘也出现过复位和读取错误。第 3、4 轮未记录 USB 复位、`-71` 或块设备 I/O 错误。

| 对照项目 | UAS | 兼容模式 BOT |
| --- | --- | --- |
| USB-A 端口重新枚举 | 两次复现读取容量失败，主动复位后恢复 | 约 1.2 秒读到完整容量 |
| 重新授权设备 | 一次最终显示 0 B | 两次均在约 1.2 秒读到容量 |
| 单盘直接读取 | 恢复后 1 GiB 约 281 MB/s | 初测 2 GiB 约 216 MB/s |
| 兼容模式重启后双盘并发 | 未在本组做同条件对照 | SSD 每轮 4 GiB，299、293 MB/s；U 盘每轮 384 MiB，33.6、34.6 MB/s |

**结论与限制**。同一盒盘组合在 UAS 下反复卡在容量读取，改用 BOT 后更稳定。两次主动复位都在约 0.23 秒后恢复容量，早期自动复位的具体发起方没有捕获。第三轮并发读取时 SSD 的 SCSI `ioerr_cnt` 从 `0x8` 增至 `0xa`，第四轮保持 `0xb`；该计数不能直接当作坏扇区数。样本量有限，未验证断电冷启动、长期写入或其他固件。速度受工作负载影响，表中数值不能当成性能保证。

没有实测盘端电压或瞬时电流。过流计数为零无法排除压降。另一块 Samsung M3 机械盘的 USB ID 是 `04e8:61b6`，有独立的 SMART 起转属性和自检异常，本参数不覆盖它。

## 6. 复现 E11 USB-A 设备树改动（可选）

**仅为硬盘盒切换协议时跳过本节。** 如果你从未适配的 E11 镜像开始，先单独完成并验证本节，再按第 3 节切换协议，分别保留改动前后的记录。不要把其他机器整份 DTB 覆盖到自己的系统上。

板级配置参考了本机原厂 Android 设备树。fnOS 和 Android 的节点布局、时钟与 phandle 编号不同。两边 USB-A 都使用 GPIO4_C4 高有效开关，固定 5 V。保留 fnOS 现有供电父节点、GPIO、时钟和 PHY 引用，只补齐以下属性。

| fnOS 节点 | 修改目的 |
| --- | --- |
| `/regulator-vcc5v0-usb-host` | 加入启动开启及持续使能两个标记，不改变 5 V 标称值或硬件电流上限 |
| `/usb@fd000000` | 保留原有 `snps,dis_u2_susphy_quirk`，补复位名称和 5 项驱动兼容参数 |
| Type-C 的 `/usb@fcc00000` 和 `/regulator-vcc5v0-usb2-otg` | 两者均不改动，不要强制打开 Type-C 供电 |

原厂另有 `snps,xhci-trb-ent-quirk`，在样机内核中未找到对应支持，因此未加入。其他内核需对照该版本的驱动和绑定。核对板号、原厂 GPIO、设备树路径和启动分区，准备离线恢复手段。以下示例要求 Bash、`dtc`、`fdtget`、`fdtput`、`diff` 和第 2.3 节原始备份。适用于与样机节点一致、尚未添加这些属性的 DTB。

### 6.1 在备份目录旁构建候选 DTB，不写启动分区

```bash
sudo bash <<'BUILD'
set -euo pipefail
cd /root/e11-usb-original
sha256sum -c SHA256SUMS
out=/root/e11-usb-candidate
mkdir -m 700 "$out"
f="$out/e11-usba.dtb"
cp original.dtb "$f"
r=/regulator-vcc5v0-usb-host
u=/usb@fd000000
controller=$(fdtget -tx "$f" /pinctrl/gpio@fe770000 phandle)
test "$(fdtget -tx "$f" "$r" gpio)" = "$controller 14 0"
test "$(fdtget -ts "$f" "$r" regulator-name)" = vcc5v0_usb_host
test "$(fdtget -tu "$f" "$r" regulator-min-microvolt)" = 5000000
test "$(fdtget -tu "$f" "$r" regulator-max-microvolt)" = 5000000
fdtget -p "$f" "$r" | grep -Fx enable-active-high
test "$(fdtget -ts "$f" "$u" dr_mode)" = host
test "$(fdtget -ts "$f" "$u" status)" = okay
fdtget -p "$f" "$u" | grep -Fx snps,dis_u2_susphy_quirk
fdtget -tx "$f" "$u" resets
for prop in regulator-boot-on regulator-always-on; do
  fdtput "$f" "$r" "$prop"
done
for prop in snps,dis_enblslpm_quirk snps,dis-u2-freeclk-exists-quirk \
            snps,dis-del-phy-power-chg-quirk snps,dis-tx-ipgap-linecheck-quirk \
            snps,dis_rxdet_inp3_quirk; do
  fdtput "$f" "$u" "$prop"
done
fdtput -ts "$f" "$u" reset-names usb3-host
dtc -qq -I dtb -O dts -s original.dtb > "$out/before.dts"
dtc -qq -I dtb -O dts -s "$f" > "$out/after.dts"
cd "$out"
diff -u before.dts after.dts > changes.diff || test $? = 1
cat changes.diff
test "$(grep -c '^+[^+]' changes.diff)" = 8
if grep -q '^-[^-]' changes.diff; then exit 1; fi
sha256sum e11-usba.dtb > candidate.sha256
echo '候选文件已生成，仍需人工核对差异'
BUILD
```

`fdtget -tx` 使用十六进制，`14` 即十进制 20，对应 GPIO4_C4 的组内编号。脚本按本机 GPIO 控制器读取 phandle，避免照抄数字。若缺少成功提示、原镜像已有部分属性、节点不符或差异超出两个节点，停止安装并按实际源树核对。若要重新构建，先将旧候选目录另存，不覆盖原备份。

### 6.2 核对差异后启用候选文件

以下步骤要求原 DTB 仍与备份相同。只新增一个文件，并在当前启动配置里仅替换 `fdtfile`，保留已有硬盘盒参数。执行前确认第 6.1 节的差异符合预期。

```bash
sudo bash <<'INSTALL'
set -eu
mountpoint -q /boot
cd /root/e11-usb-candidate
sha256sum -c candidate.sha256
test "$(grep -c '^fdtfile=' /boot/fnEnv.txt)" = 1
old=$(sed -n 's/^fdtfile=//p' /boot/fnEnv.txt)
[[ "$old" =~ ^rockchip/[a-zA-Z0-9_.+-]+\.dtb$ ]]
cmp /root/e11-usb-original/original.dtb "/boot/dtb/$old"
dest=/boot/dtb/rockchip/e11-usba.dtb
test ! -e "$dest"
cp -p /boot/fnEnv.txt fnEnv.pre-dtb
sed 's|^fdtfile=.*|fdtfile=rockchip/e11-usba.dtb|' fnEnv.pre-dtb > fnEnv.next
install -m 0644 e11-usba.dtb "$dest"
cmp e11-usba.dtb "$dest"
sync
tmp=$(mktemp /boot/fnEnv.XXXXXX)
cp -p fnEnv.pre-dtb "$tmp"
cat fnEnv.next > "$tmp"
cmp /boot/fnEnv.txt fnEnv.pre-dtb
mv "$tmp" /boot/fnEnv.txt
sync
cmp fnEnv.next /boot/fnEnv.txt
INSTALL
```

确认命令无错误，再正常重启。检查运行中的设备树，而不只看磁盘文件。

```bash
ls -1 /proc/device-tree/regulator-vcc5v0-usb-host/ | grep -E 'always-on|boot-on'
ls -1 /proc/device-tree/usb@fd000000/ | grep -E 'snps,|reset'
lsusb -t
```

离线校验使用 DTC 1.7.2 和样机的原始 DTB。在临时目录中完成备份、构建、模拟安装及恢复，生成的 DTB 与样机实测版本逐字节一致。其他起始 DTB 的结果可能不同，应以自己的差异检查为准。

样机还在 `/sys/kernel/debug/usb/fd000000.usb/regdump` 观察到 `GUSB2PHYCFG(0)` 从 `0x00101508` 变为 `0x00101408`，`GUSB3PIPECTL(0)` 从 `0x010e0002` 变为 `0x110a0002`。这些是本机记录，其他驱动版本的数值可以不同，不要手写寄存器。若系统未提供 debugfs，跳过寄存器比对。


## 7. 回滚

| 目标 | 操作 |
| --- | --- |
| 只撤销硬盘盒兼容设置 | 把 `usbstoragequirks` 还原为备份里的原值。若原来无此键且本次仅加了这一项，删除该行。保留设备树和其他设备参数 |
| 只撤销设备树修改 | 将 `fdtfile` 改回 `/root/e11-usb-candidate/fnEnv.pre-dtb` 记录的原值。确认旧 DTB 存在，保留兼容参数 |
| 回到第 2.3 节的完整启动配置 | 如下操作。会同时撤销备份之后所有 `fnEnv.txt` 更改，跨系统升级时不要整份覆盖 |

先检查 `sudo diff -u /root/e11-usb-original/fnEnv.txt /boot/fnEnv.txt`。确认全部差异都要撤销、内核版本仍匹配，再执行。

```bash
sudo bash <<'RESTORE'
set -eu
mountpoint -q /boot
cd /root/e11-usb-original
sha256sum -c SHA256SUMS
old=$(sed -n 's/^fdtfile=//p' fnEnv.txt)
[[ "$old" =~ ^rockchip/[a-zA-Z0-9_.+-]+\.dtb$ ]]
cmp original.dtb "/boot/dtb/$old"
tmp=$(mktemp /boot/fnEnv.XXXXXX)
cp -p fnEnv.txt "$tmp"
cmp fnEnv.txt "$tmp"
mv "$tmp" /boot/fnEnv.txt
sync
cmp fnEnv.txt /boot/fnEnv.txt
RESTORE
```

完成后正常重启，回到第 4 节检查实际驱动和启动参数。如果已无法开机，通过救援系统或读卡器挂载原启动分区，在分区根目录恢复 `fnEnv.txt`。确认 `dtb/` 下原文件存在，若丢失则把备份的 `original.dtb` 复制为原 `fdtfile` 指定的相对路径。同步、正常卸载后再上电。不要拿其他机器的启动分区覆盖本机。

## 8. 提交复现结果

请为每组测试记录以下字段。发到公开仓库前删去 IP、MAC、序列号、UUID、账户、共享路径和个人文件名。只附相关日志片段，无需上传完整启动分区、阵列元数据或原厂固件。

```text
板号 / SoC / fnOS 版本 / uname -r：
镜像来源 / 启动方式 / 是否应用第 6 节：
硬盘盒 VID:PID / bcdDevice / 盘型与容量：
USB 口 / 数据线 / 电源规格 / 是否独立供电：
接入方式（实体热插拔、软件重枚举、重启或断电冷启动）：
修改前后驱动及速率：
每轮启动的容量、阵列状态、挂载结果和网络中断时长：
首次报错前后约 10 行日志：
测试次数 / 成功次数 / 读测试结果 / 是否回滚：
```

## 参考资料

- [Linux 内核启动参数](https://docs.kernel.org/admin-guide/kernel-parameters.html) 中搜索 `usb-storage.quirks` 和 `IGNORE_UAS`，核对匹配语法和标志。
- [Linux USB 错误码](https://docs.kernel.org/driver-api/usb/error-codes.html) 说明了协议错误与设备、固件、线材等因素的关系。
- [Linux v6.18 DWC3 驱动](https://github.com/torvalds/linux/blob/v6.18/drivers/usb/dwc3/core.c) 与 [DWC3 设备树绑定](https://github.com/torvalds/linux/blob/v6.18/Documentation/devicetree/bindings/usb/snps%2Cdwc3.yaml) 可用于核对控制器属性。fnOS 定制内核仍以实际构建版本为准。

