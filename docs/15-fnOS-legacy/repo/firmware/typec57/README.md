# AIUniBOX E11 · fnOS Type-C 主机模式修复与验收

2026-12-13｜试验机 `<E11-LAB-IP>`｜RK3566｜fnOS 1.2.1202｜内核 `6.18.18.c1202-trim`

**已通过 U 盘接入和读取测试，已设为默认启动配置。** 本次只更改试验机的 Type-C 适配，
保留原设备树和启动配置。

> ⚠️ **与另外两种 Type-C 用法的关系（必读）**
>
> | 用法 | 改成 host 后 |
> |---|---|
> | Type-C 当 **USB 网卡**（RNDIS gadget） | ❌ **失效**。`dr_mode=host` 后不再是设备，插电脑不会被认成网卡。要这个功能就得恢复 `peripheral`（见 `restore-io57.sh`） |
> | Type-C 进 **Loader 刷机 / 救砖** | ✅ **不受影响**。Loader 走 BootROM 的 USB 设备模式，读不到 Linux 的 DTB，改动在它之后才生效 |
> | Type-C 接 **U 盘 / OTG 外设** | ✅ 本次新增能力 |
>
> 也就是说：**`docs/02-硬件与外设/Type-C当USB网卡.md` 那套做法与本文互斥**，同一时间只能选一个。

## 日常使用

Type-C 现在作为 USB 2.0 主机口工作，支持连接 Type-C 外设或通过 OTG 转接头接 USB-A 外设。原来的 USB 网卡外设模式不再启用。请勿接电脑、充电器或会反向供电的集线器。蓝色 USB-A 口配置未改动。

**当前梵想 U 盘已作为飞牛存储空间挂载到 `/vol2`，请勿直接拔出。** 移除前先停止相关应用和文件传输，在飞牛存储管理中确认该存储空间已安全卸载。若没有安全卸载入口，请正常关闭 NAS 再取盘。不要为拔盘而删除存储空间或格式化。该卷只有一个成员，没有冗余，重要文件请另做备份。

## 实机验收

| 项目 | 结果 |
| --- | --- |
| 端口归属 | `fcc00000.usb → xHCI → usb1 → 1-1 → usb-storage → sda`，确认来自 Type-C |
| 设备 | Fanxiang USB Disk，识别码 `058f:6387`，容量 62.9 GB（58.6 GiB） |
| 协商状态 | 数据角色 host，电源角色 source，插头方向 reverse，USB 2.0 High-Speed 480 Mbps |
| 供电和中断 | 空口时 VBUS 使能计数 0，插入后为 1。对应 IRQ 计数从 0 增至 2，复查保持 2。未实测电压或最大电流 |
| 存储链路 | `sda1 → md1 → LVM → ext4 → /vol2`，单成员阵列 `[1/1] [U]`，降级计数 0 |
| 只读验证 | 从 /vol2 对应逻辑块设备用直接 I/O 读取 128 MiB 到 /dev/null，128 个块全部成功，4.508 秒，约 29.8 MB/s。未写测试文件，未测试写速或全盘完整性 |
| 运行情况 | 检查时未见该盘的 USB 重置、断开、过流或 I/O 错误。千兆网口载波变化计数为 1，收发错误为 0。控制面板、摄像头、RTSP、ONVIF、电源键服务正常运行 |

首次试启动后曾失联，日志没有留下能确认根因的证据。再次上电后，同一主机设备树成功启动，空口时 [121 次 ping](ping-test.log) 全部成功，RTSP 解码 120 帧通过。随后用户插入 U 盘，完成上述实测。未单独验证鼠标、键盘、高功耗硬盘、带盘冷启动或长期满载稳定性。

## 修复方法

1. 旧版 `usb@fcc00000` 固定为 peripheral。将其改为 host，保留已适配的 PHY、时钟、复位和高速上限。系统内核已包含 xHCI、usb-storage 和 usbhid。
2. I²C0 地址 0x4e 上的 HUSB311 实测标识为 `2e99:0311`。保留芯片原始名称，增加内核现有 `richtek,rt1711h` 兼容匹配。实机已绑定 rt1711h 驱动。
3. 按原厂设备树设置 GPIO0_C5 上拉中断、GPIO4_C5 高有效 VBUS 开关。由 TCPM 管理供电，固定 source，使用默认电流，禁用 PD，不在启动时强制送电。
4. 试运行期间曾将下次启动临时指回 io57。U 盘通过只读测试后，已将 `/boot/fnEnv.txt` 的 `fdtfile` 固定为 `rockchip/rk3566-e11-usbc57.dtb`。比对确认只有该行改动，已同步到磁盘并回读校验。当前系统已运行同一设备树，固定后未再重启。

## 备份、检查与回滚

NAS 工作目录为 `/home/admin/e11-typec57/`。本地 [最终启动配置备份](usbc57-final.tgz) 和 NAS 同名备份的 SHA256 一致，均为 `7610194426277322b25a63150a03b8b90063d9ac6db268e856d34f1bc8a6810e`。包内包含新旧启动文件和两份设备树，不包含 U 盘或 NAS 用户数据。[初始备份](before-usb.tgz) 也已保留。

| 文件 | 用途 |
| --- | --- |
| [check-host.sh](check-host.sh) | 只读检查控制器、供电、设备和存储状态 |
| [build-host.sh](build-host.sh) | 由指定版本 io57.dtb 生成 [主机设备树](rk3566-e11-usbc57.dtb) |
| [enable-host57.sh](enable-host57.sh) | 仅在 .57 上校验内核和文件后设置默认主机模式，已执行 |
| [restore-io57.sh](restore-io57.sh) | 校验新旧文件差异后恢复原启动指向，不主动重启 |

在 NAS 上检查时运行以下命令。

```bash
cd /home/admin/e11-typec57
sudo bash check-host.sh
findmnt /vol2
cat /proc/mdstat
grep '^fdtfile=' /boot/fnEnv.txt
```

只有需要退回旧模式时才运行 `sudo bash restore-io57.sh`。应先妥善停止使用 `/vol2` 的业务并备份重要数据，
正常关机、安全取盘后再开机。回滚后 Type-C 不再以主机模式挂载该盘。
升级内核或更换硬件后应重新核对设备树和启动文件，不要直接套用。

---

## 在另一台机器上复现（改动清单）

`rk3566-e11-usbc57.dtb` 是在 `io57.dtb` 基础上只改了 15 处（已逐项核对）：

```
/usb@fcc00000                    dr_mode         peripheral → host        ← 核心
/i2c/fdd40000/husb311@4e         compatible      + richtek,rt1711h        ← 加兼容匹配
                                 pinctrl-0/names + vbus-supply           ← 新增
   ↑/connector                   data-role        dual → host
                                 power-role        dual → source
                                 try-power-role    sink → 删除
                                 op-sink-microwatt → 删除
                                 sink-pdos / source-pdos → 删除
                                 pd-disable / typec-power-opmode → 新增
/pinctrl/usb/vcc5v0_usb2_otg_en  rockchip,pins   0 22 → 4 21              ← GPIO0_C6 → GPIO4_C5
/regulator-vcc5v0-usb2-otg       gpio            0x5a/0x16 → 0x4b/0x15
+ 新增 /pinctrl/husb311/husb311-int（GPIO0_C5 上拉）
```

**迁移到其它机器**：确认目标机的 `io57.dtb` SHA256 也是
`b8c707f68bfb2108acef1b2fb92b6791612c1ef94ee260977f003f2fb3fd2c34`，
那就可以直接用这份 `rk3566-e11-usbc57.dtb`；不一致则用 `build-host.sh` 重新生成
（脚本内部会先校验 SHA256 和五个 phandle，不对就中止）。
