# Windows U 盘烧录工具（E11 Ubuntu）

用于在 Windows 10/11（64 位）上把 **自包含的 E11 Ubuntu U 盘整盘镜像** 写入 U 盘：

1. 选择镜像（`.img.zst` 或已解压的 `.img`，Release 资产为 `e11-ubuntu-usb.img.zst`）；
2. 在列表中选择**目标 USB 磁盘**（只列出 USB 且非系统盘）；
3. 勾选确认 → 点击「开始格式化并写入 U 盘」。

工具会执行：校验镜像 `.sha256`（压缩镜像必须有旁文件）→ 清空所选 U 盘的分区表/卷（相当于格式化，清空后由镜像内的 GPT + ext4 分区取代）→ 以流式方式把 `.zst` 解压并写入 `\\.\PhysicalDriveN`（不落地 10.7 GiB 临时文件）→ 可选回读 SHA256 校验 → 将 U 盘在 Windows 中设为脱机（避免资源管理器弹出“需要格式化”提示）。

> 镜像内容为 **GPT + p1 `e11boot`（380 MiB，ext4：Image/uInitrd/dtb/boot.scr/fnEnv.txt）+ p2 `e11rootusb`（10,304 MiB，ext4：Ubuntu 24.04 + LXQt + 诊断工具）**，解压后 **10,686 MiB（11,205,083,136 B）**；U 盘容量至少 12 GiB，建议 16 GB 及以上。
> 它与 eMMC 用的 `e11-ubuntu-from32mb.img.zst` **不是同一个文件**：后者是写到 eMMC 32 MiB 偏移的合并镜像，不能写到 U 盘盘首。

## 1. 需要的文件

从 GitHub Release 下载：

| 文件 | 说明 |
|---|---|
| `e11-usb-flasher-0.1.8-rc8.zip` | 本工具包：`flash-usb.cmd`、`e11-usb-flasher.ps1`、`README.md`、`zstd.exe`（v1.5.6 win64，用于流式解压 `.zst`） |
| `e11-ubuntu-usb.img.zst` | U 盘整盘镜像（压缩） |
| `e11-ubuntu-usb.img.zst.sha256` | 镜像 SHA256 旁文件（工具自动读取校验） |
| `SHA256SUMS` | Release 全量校验和（可选手动核对） |

也可以使用仓库源码中的 `tools/windows/`，但需要自行把 `zstd.exe` 放到脚本同目录（或先用 7-Zip 把 `.img.zst` 解压为 `.img`）。

## 2. 使用步骤

1. 解压 `e11-usb-flasher-0.1.8-rc8.zip` 到任意本地目录（不要在压缩包内直接运行）。
2. 插入目标 U 盘（**里面不要放需要保留的数据**）。
3. 双击 `flash-usb.cmd`；如弹出 UAC 提示，选择「是」（需要管理员权限写物理磁盘）。
4. 「镜像文件」点「浏览...」，选择 `e11-ubuntu-usb.img.zst`。
5. 「目标 U 盘」下拉框核对磁盘编号/品牌/容量（只列出 USB 磁盘，系统盘不会出现）；如刚插入请点「刷新磁盘」。
6. 勾选「我已确认……」，请勾选「写入后回读校验」，点击「开始格式化并写入 U 盘」，在最后确认框点「是」。
7. 等待写入完成（16 GB 普通 U 盘约 5–15 分钟；回读校验会让耗时再增加约一倍）。完成后 U 盘在 Windows 中为脱机状态，直接拔出即可。

写入前请关闭资源管理器窗口中打开该 U 盘的窗口、DiskGenius、分区助手等占用程序，否则清盘可能报占用错误。

## 3. 在 E11 上从 U 盘启动

1. 把 U 盘插到 E11 的**蓝色 USB-A（USB 3.0）口**（尽量使用主板直出的 USB 3.0 口）。
2. 断电再上电（或插 12V），串口 `ttyS2 1500000 8N1` 预期出现（须已有兼容 USB 引导）：

   ```
   starting USB...
   Bus usb@fd000000: ... 1 Storage Device(s) found
   Scanning usb 0:1...
   Found U-Boot script /boot.scr
   ...
   ```

3. USB 镜像的 `boot.scr` 使用独立 `root=UUID=e11b00a0-0000-4000-8000-000000000002`，内核与 rootfs 均来自 U 盘；`/etc/fstab` 根分区为 `LABEL=e11rootusb`，与 eMMC 的 `e11root` 不冲突。默认自动登录 LXQt（用户 `e11` / 口令 `e11`，首次登录后请修改），SSH（`ssh e11@e11-ip`）可用。
4. RC8 屏蔽数据初始化，/data 位于 USB 根内。先用 findmnt / 和 lsblk 核验根分区，禁止挂载 eMMC 数据分区。首次在隔离网络通过串口改密码，用 ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub 核对本次指纹。
5. 无 USB 设备时，先检查供电、介质和串口。新机先保留原厂系统和同机备份。只使用与本机匹配的引导方案，见随包 E11-RC8.md。

## 4. 手动/其他方式写入（备选）

### Linux

```bash
zstd -d -f e11-ubuntu-usb.img.zst -o e11-ubuntu-usb.img    # 11,205,083,136 B
sudo dd if=e11-ubuntu-usb.img of=/dev/sdX bs=4M status=progress conv=fsync   # sdX 为整盘，不是 sdX1
sync
```

### Windows 手动

用 7-Zip 24.09+ 解压 `e11-ubuntu-usb.img.zst` 得到 `.img`，再使用 Rufus / Win32DiskImager 等写盘工具写入 U 盘（以管理员身份）。或者仅把 `.img` 交给本工具的「镜像文件」框，工具会跳过 zstd 步骤直接写入。

## 5. 安全与故障排查

- 工具通过 `Get-Disk` 只列出 `BusType = USB` 且非 `IsSystem`、非 `IsBoot` 的磁盘；但多个 U 盘同时插入时仍需人工核对容量/型号，选错同样会清空数据。
- 请下载 `.sha256` 旁文件，镜像压缩包哈希不匹配会直接中止；回读校验通过后才算成功。
- 写入完成后在系统里查看该 U 盘：Windows 无法识别 ext4 是正常的；若资源管理器提示「使用驱动器前需要格式化」，**点取消**（工具已将盘设为脱机，一般不会弹）。
- U 盘在 Linux 下可见 `p1 e11boot` / `p2 e11root`，`sudo sgdisk -v /dev/sdX` 若提示备份表不在盘尾（镜像按 10,686 MiB 固定的备份 GPT，而物理 U 盘更大），首轮验收保持布局，勿修表或扩容。
