# E11 U-Boot RC5｜从本机备份合成，刷后逐字节核对

适用：E11 RK3566，512 字节扇区，已验证布局。版本 `integration-v0.1.8-rc5` 是引导固件预发布，不是 Ubuntu 整盘镜像、Android 升级包或自动安装器。旧机有实机记录；另一台原厂机仅做备份离线验证。没有可用的本机备份、兼容启动介质和外部救援能力，请勿刷写。

## 先认清文件与偏移

下载 `E11-UBoot-0.1.8-rc5.zip` 和同名 `.sha256`；不要用 GitHub 自动生成的 Source code 包替代。Linux 用 `sha256sum -c E11-UBoot-0.1.8-rc5.zip.sha256`；Windows 用 `Get-FileHash .\E11-UBoot-0.1.8-rc5.zip -Algorithm SHA256` 对照网页附件摘要。解压后在含 `e11_merge.py` 的目录运行 Python 3.9+，Windows 可用 `py -3` 替换 `python3`。无需 pip、管理员权限或联网。

| eMMC 绝对 LBA（含首尾） | 字节数 | 来源 |
|---|---:|---|
| 0–0x3F | 32,768 | 不输出，不覆盖主 GPT |
| 0x40–0x143F | 2,621,440 | front-idb.bin，五个 512 KiB 槽 |
| 0x1440–0x3FFF | 5,734,400 | 原机逐字节保留，含 Vendor Storage、security 等 |
| 0x4000–0x5FFF | 4,194,304 | rear-fit.bin，Linux06 + Linux05 |
| 0x6000–0xFFFF | 20,971,520 | 原机逐字节保留，包括原厂 B、trust、misc 等 |

两个分段不能直接拼接。中间区包含 0x380000–0x3BFFFF 的厂商存储，但**仅有这 256 KiB、背标、SN、MAC 或 JSON 不能恢复其余区域**。脚本不生成、不修订身份记录，也不会填零补缺。所有输入、数据文件、合成结果及回读文件均为本机私有，不要上传或交叉使用。摘要能检出内容变化，不能证明文件来自哪台机器。

## 1. 提取两份备份

一次只接一台设备。在 Linux 主机通过已验证的 RockUSB Loader 读取用户区，不能选 boot0、boot1、SD 或 U 盘。下列命令仅适用于帮助明确为 `read start-sector num-bytes filename` 的版本；其他工具请按各自单位换算。处于纯 Maskrom 时需先运行匹配的 RAM Loader，不能直接读盘。Windows RKDevTool 的导出若用扇区计数，起始 0、数量 0x10000。备份完成后将一份放到离线介质。

```sh
rkdeveloptool list
rkdeveloptool read 0 33554432 local.img
rkdeveloptool read 0 33554432 second.img
cmp local.img second.img
sha256sum local.img second.img
python3 e11_merge.py --backup local.img --check
```

已有文件也可直接指定：支持 LBA 0 起 33,554,432 字节，或 LBA 0x40 起 33,521,664 字节。短格式没有 GPT，必须另行确认分区布局；优先使用完整格式。仅接受已登记的原厂五 IDB/四 FIT 样本版本、ONCE02 五副本、Linux06 配旧备用或本 RC5 组合，不识别的版本会拒绝。若校验失败，停止，不要裁剪、补零或跳过校验。

## 2. 任选一种输入

以下 `H` 代表两份备份独立比对一致的 64 位 SHA256；`D` 代表提取后私有数据文件的 SHA256。请用真实值替换。所有输出均须使用新文件名。

**直接合成（推荐）**：

```sh
python3 e11_merge.py --backup local.img --sha256 H --out my-e11-lba40.bin
```

**指定本机数据文件**：在备份可信时提取一次，保留两段原机数据和校验头，后续可离线合成。它不是原厂回滚备份。

```sh
python3 e11_merge.py --backup local.img --sha256 H --extract private.e11data
python3 e11_merge.py --data private.e11data --check
python3 e11_merge.py --data private.e11data --sha256 D --out my-e11-from-data.bin
```

同一备份两条路径必须生成完全相同的文件。脚本不会访问设备。合成镜像固定 **33,521,664 字节，起始 LBA 0x40，长度 0xFFC0 扇区**。不是 LBA 0 镜像，不包含系统分区。刷写整个输出虽保留原内容，但会物理重写中间区；断电、备份过期或选错设备仍会造成损失。

## 3. 先准备兼容介质，再决定是否刷写

- 原厂 Android 分区不会自动变成 Ubuntu。必须先备好独立、匹配的 E11 Ubuntu USB 系统；本包不创建分区，不含内核、rootfs、RAM Loader。原厂机不要按旧教程改 GPT 或格式化。
- 在已核对设备的 USB 启动分区根目录备份原 `boot.scr` 和 `dtb/rockchip/rk3566-e11.dtb`，分别换成 `boot/usb-boot.scr`（改名 `boot.scr`）和 `boot/rk3566-e11.dtb`。USB 根 UUID 必须为 `e11b00a0-0000-4000-8000-000000000002`。检查 `fnEnv.txt` 的 rootpart/extraargs 不得误指向其他介质。旧脚本地址与 BL32 冲突，不能混用。
- 仅已装匹配 Ubuntu 的 eMMC 才能使用 `boot/emmc-boot.scr` 作为 p1 的 `boot.scr`，p1 起点 65536，p2 PARTUUID `0e110002-0000-4000-8000-e11b00700002`。该脚本屏蔽数据初始化和 /data 自动挂载，不对已有数据做迁移。不要将它写入原厂 Android 分区。`.cmd` 是 U-Boot 源码，不是 Windows 批处理，勿双击。
- 确认电源稳定、OTG 仅一台、目标为原机 eMMC 用户区。进入 Loader 后再次读同一范围，与原备份比较；有任何变化先停止。把 `my-e11-lba40.bin` 作为**原始扇区文件**写到 **LBA 0x40（十进制 64）**，严禁从 0 写入、擦除全盘或刷入其他设备。不要用分区升级模式。若工具要求字节偏移则为 32768。脚本不代为执行写入。旧机验证的是分槽更新与救援，不是整段连续写入。
- **复位之前**按相同用户区读回，第二个参数为字节数：

```sh
rkdeveloptool read 64 33521664 readback.bin
python3 e11_merge.py --backup local.img --sha256 H --verify readback.bin
```

仅 `Readback OK` 后再复位。否则保持救援连接，核查设备和偏移，恢复原机备份的相同范围并回读；完整备份须跳过开头 32768 字节，绝不能把完整 32 MiB 从 LBA 64 写入。若无法进入 U-Boot，使用已验证的本机 Maskrom 与兼容 RAM Loader 救援。不要拿他人镜像补救。

## 4. 可选：U 盘插着，一次性启动 eMMC

只适用于本版主 FIT、上述双 Ubuntu 介质、USB 根 `/dev/sda2`、内核 6.18.70 arm64，且 eMMC 没有挂载。以下在旧版文件已另行备份、确认是目标机后于 USB Ubuntu 执行。首次本机绑定只做一次，已存在时不得覆盖；绑定不符要查明原因。

```sh
sudo install -D -m 0644 once/e11_once_early.ko /usr/local/lib/e11-once/e11_once_early.ko
sudo install -D -m 0755 once/e11-reboot-emmc /usr/local/sbin/e11-reboot-emmc
sudo bash -euo pipefail -c 'umask 077; set -C; sha256sum /sys/block/mmcblk0/device/cid | cut -c1-64 > /etc/e11-once.cid.sha256'
sudo e11-reboot-emmc --check
```

通过后执行 `sudo e11-reboot-emmc`，启动后以 `findmnt -no SOURCE /` 确认 `/dev/mmcblk0p2`。保持 U 盘插入，执行 `sudo reboot` 应回到 `/dev/sda2`。若内核不匹配或模块签名策略拒绝加载，请停用该工具，不要关闭安全策略。配套测试和限制见 `uboot-rc5-tests.md`。
