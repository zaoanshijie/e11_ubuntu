# Windows U 盘烧录工具（E11 Ubuntu）

用于在 Windows 10/11（64 位）上把 **自包含的 E11 Ubuntu U 盘整盘镜像** 写入 U 盘：

1. 选择镜像（`.img.zst` 或已解压的 `.img`，Release 资产为 `e11-ubuntu-usb.img.zst`）；
2. 在列表中选择**目标 USB 磁盘**（只列出 USB 且非系统盘）；
3. 勾选确认 → 点击「开始格式化并写入 U 盘」。

工具会执行：校验镜像 `.sha256`（存在旁文件时）→ 清空所选 U 盘的分区表/卷（相当于格式化，清空后由镜像内的 GPT + ext4 分区取代）→ 以流式方式把 `.zst` 解压并写入 `\\.\PhysicalDriveN`（不落地 10.7 GiB 临时文件）→ 可选回读 SHA256 校验 → 将 U 盘在 Windows 中设为脱机（避免资源管理器弹出“需要格式化”提示）。

> 镜像内容为 **GPT + p1 `e11boot`（380 MiB，ext4：Image/uInitrd/dtb/boot.scr/fnEnv.txt）+ p2 `e11root`（10,304 MiB，ext4：Ubuntu 24.04 + LXQt + 诊断工具）**，解压后 **10,686 MiB（11,205,083,136 B）**；U 盘容量至少 12 GiB，建议 16 GB 及以上。
> 它与 eMMC 用的 `e11-ubuntu-from32mb.img.zst` **不是同一个文件**：后者是写到 eMMC 32 MiB 偏移的合并镜像，不能写到 U 盘盘首。

## 1. 需要的文件

从 GitHub Release 下载：

| 文件 | 说明 |
|---|---|
| `e11-usb-flasher-v0.1.2.zip` | 本工具包：`flash-usb.cmd`、`e11-usb-flasher.ps1`、`README.md`、`zstd.exe`（v1.5.6 win64，用于流式解压 `.zst`） |
| `e11-ubuntu-usb.img.zst` | U 盘整盘镜像（压缩） |
| `e11-ubuntu-usb.img.zst.sha256` | 镜像 SHA256 旁文件（工具自动读取校验） |
| `e11-ubuntu-v0.1.2-sha256sums.txt` | Release 全量校验和（可选手动核对） |

也可以使用仓库源码中的 `tools/windows/`，但需要自行把 `zstd.exe` 放到脚本同目录（或先用 7-Zip 把 `.img.zst` 解压为 `.img`）。

## 2. 使用步骤

1. 解压 `e11-usb-flasher-v0.1.2.zip` 到任意本地目录（不要在压缩包内直接运行）。
2. 插入目标 U 盘（**里面不要放需要保留的数据**）。
3. 双击 `flash-usb.cmd`；如弹出 UAC 提示，选择「是」（需要管理员权限写物理磁盘）。
4. 「镜像文件」点「浏览...」，选择 `e11-ubuntu-usb.img.zst`。
5. 「目标 U 盘」下拉框核对磁盘编号/品牌/容量（只列出 USB 磁盘，系统盘不会出现）；如刚插入请点「刷新磁盘」。
6. 勾选「我已确认……」，可选勾选「写入后回读校验」，点击「开始格式化并写入 U 盘」，在最后确认框点「是」。
7. 等待写入完成（16 GB 普通 U 盘约 5–15 分钟；回读校验会让耗时再增加约一倍）。完成后 U 盘在 Windows 中为脱机状态，直接拔出即可。

写入前请关闭资源管理器窗口中打开该 U 盘的窗口、DiskGenius、分区助手等占用程序，否则清盘可能报占用错误。

## 3. 在 E11 上从 U 盘启动

1. 把 U 盘插到 E11 的**蓝色 USB-A（USB 3.0）口**（尽量使用主板直出的 USB 3.0 口）。
2. 断电再上电（或插 12V），串口 `ttyS2 1500000 8N1` 预期出现（成品/自建 U-Boot 均可，顺序以 `usbboot/README.md` 为准）：

   ```
   starting USB...
   Bus usb@fd000000: ... 1 Storage Device(s) found
   Scanning usb 0:1...
   Found U-Boot script /boot.scr
   ...
   ```

3. USB 镜像的 `boot.scr` 使用独立 `root=PARTUUID=0e110012-0000-4000-8000-e11b00a00002`，内核与 rootfs 均来自 U 盘；`/etc/fstab` 根分区为 `LABEL=e11rootusb`，与 eMMC 的 `e11root` 不冲突。默认自动登录 LXQt（用户 `e11` / 口令 `e11`，首次登录后请修改），SSH（`ssh e11@e11-ip`）可用。
4. U 盘镜像的 GPT 使用独立 Disk GUID `0e110100-0000-4000-8000-e11b00a00000`，p1 PARTUUID `…011`、p2 PARTUUID `…012`。`/data` 仍按 eMMC p3 的 `PARTUUID=0e110003-…` 查找：eMMC 未刷本工程 GPT 时 `e11-data-init` 自动跳过；eMMC 已刷本工程三区表时会把 eMMC p3 挂到 `/data`（不会触碰 fnOS 原有分区）。
5. 若插着 U 盘但串口显示 `0 Storage Device(s) found`：多为 U-Boot 阶段 USB 供电/枚举问题，详见 `uboot/usbboot/README.md`（可能需要刷自建 U-Boot；成品固件不驱动 E11 的 USB 5V 开关，也可能因 U 盘兼容性）。

## 4. 手动/其他方式写入（备选）

### Linux / macOS

```bash
zstd -d -f e11-ubuntu-usb.img.zst -o e11-ubuntu-usb.img    # 11,205,083,136 B
sudo dd if=e11-ubuntu-usb.img of=/dev/sdX bs=4M status=progress conv=fsync   # sdX 为整盘，不是 sdX1
sync
```

### Windows 手动

用 7-Zip 24.09+ 解压 `e11-ubuntu-usb.img.zst` 得到 `.img`，再使用 Rufus / Win32DiskImager 等写盘工具写入 U 盘（以管理员身份）。或者仅把 `.img` 交给本工具的「镜像文件」框，工具会跳过 zstd 步骤直接写入。

### 本工具命令行模式（调试）

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File e11-usb-flasher.ps1 -NoGui -ImagePath e11-ubuntu-usb.img.zst -DiskNumber 2 -Verify -Yes
```

## 5. 安全与故障排查

- 工具通过 `Get-Disk` 只列出 `BusType = USB` 且非 `IsSystem`、非 `IsBoot` 的磁盘；但多个 U 盘同时插入时仍需人工核对容量/型号，选错同样会清空数据。
- 如果下载了 `.sha256` 旁文件，镜像压缩包哈希不匹配会直接中止；回读校验通过后才算成功。
- 写入完成后在系统里查看该 U 盘：Windows 无法识别 ext4 是正常的；若资源管理器提示「使用驱动器前需要格式化」，**点取消**（工具已将盘设为脱机，一般不会弹）。
- U 盘在 Linux 下可见 `p1 e11boot` / `p2 e11root`，`sudo sgdisk -v /dev/sdX` 若提示备份表不在盘尾（镜像按 10,686 MiB 固定的备份 GPT，而物理 U 盘更大），可执行 `sudo sgdisk -e /dev/sdX` 修复，不影响启动。
- 本工具只用 Windows 自带 PowerShell 5.1 + .NET WinForms，不需要安装 Python/驱动；`zstd.exe` 来自 zstd v1.5.6 官方 win64 发布包（BSD-3-Clause，见 `THIRD-PARTY-NOTICES.md`）。
