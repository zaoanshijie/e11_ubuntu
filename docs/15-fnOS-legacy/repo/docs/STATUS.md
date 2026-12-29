# 项目状态与交接

最后更新于 2026-12-29（北京时间）。这里记录最近已知状态，实时运行情况需要重新查询；历史细节归档在 `docs/STATUS-archive.md`（不公开导出）。

## 当前阶段

### 1. E11 Studio / 小飞（本仓库主线，fnOS 平台）

- **第二台 E11** 已运行 [2.3.0](DEPLOY.md)。千问安欢云端音色已启用，原对话设置保留，表情与字幕已恢复，麦克风监听关闭。下一步现场核对真人对话的听感、字幕方向和播放同步。
- **首台样机** 上次确认运行 [E11 Studio 2.0.1](STUDIO.md)，本次未重新确认在线状态。两台机器重启后均需从桌面手动开启小飞，禁止沿用旧 resume.sh。

#### 首台样机的验证记录

沿用第 07、09、10 阶段连续对话、离线音乐控制、只读状态查询和云端技能。第 06 阶段提速暂缓。第 08 阶段的播报打断与 AEC 未完成。

| 模块 | 已有证据 | 待验证或限制 |
| --- | --- | --- |
| 板级系统 | RK3566，2 GB，运行内核 6.18.18.c1202-trim | 暂缓 1276，缺配套模块验证及整机恢复演练 |
| 摄像头与 EasyNVR | GC2083 出图、RTSP、ONVIF 水平转动已实测 | 没有垂直控制，RTSP 流无音轨 |
| 按键 | 接听键拍照，电源键双击逻辑已配置 | 未完成真实关机再上电闭环 |
| 控制面板 | 1.2.0 窗口、原生选目录、本机音乐、拍照、含麦克风的录像 | 2.0.1 已实装，桌面目录选择器需真人复核 |
| Type-C 与 USB-A | U 盘可识别，指定 SSD 兼容模式带双盘自动重启通过两轮 | 机械盘故障未归因，未测电压 |
| 本地唤醒 | 约 1 米最初 1/2，调参后 3/3 | 小样本，电视干扰、长时误唤醒待测 |
| 本地识别与合成、云端文本问答 | 3 段合成问题识别正确，真人单轮通过 1 次；已切换云端对话模型并通过多轮追问/退出/超时清上下文（`M1`/`M2`），以及断网本地音乐控制（`N9A`～`N9F`）与只读 NAS 状态查询（`N0`）验收 | 现场真人多轮及播歌唤醒实测、音乐与录像各 10 分钟共存、无回声消除、无自启、未验证干净安装 |

### 2. e11_ubuntu（主线 Linux 6.18 + Ubuntu 24.04 移植，独立公开仓库）

> 完整交接文档（总任务 / 设计框架 / 进度 / 已完成 / 未完成 / 操作要点）：
> <https://github.com/zaoanshijie/e11_ubuntu/blob/main/docs/14-交接总览.md>（本地工作副本见 `LOCAL_HANDOFF.md`）。

- **当前已发布**：`v0.1.7`（预发布，2026-12-28 发布，2026-12-29 实机复测通过按键下载模式）。相对 v0.1.4 的实机验证内容：GPU panfrost、`eth0` 1Gbps/Full + NetworkManager DHCP、GPT 备份修复、U-Boot 告警清理、常见文件系统（exFAT/NTFS3/FAT/Btrfs/XFS/F2FS/ISO9660/UDF；物理 exFAT U 盘与 loop 实测通过）、`chrony` 网络校时（v0.1.6 rootfs 已核对含包与配置，**实机 NTP 尚未验证**）、按键进 Loader/Maskrom（v0.1.7 按实机 ADC 值修正阈值并实机通过）。
- **当前 `origin/main`**：含交接文档提交（`310dd7f`，以 `git log -1` 为准；含 NPU v0.1.8 代码/文档；`v0.1.8` **尚未 CI、未打 tag、未发布、未实机验证**）。
- **v0.1.8 NPU（待办重点）**：`rknpu 0.9.8` 树外模块 + `librknnrt 2.5.0` + `rknn_bench` 已入仓库；构建机 `build-kernel.sh full`、DTB 校验通过（`rknpu.ko` 509,848 B、`vermagic 6.18.70`、Image 46,762,496 B、DTB 133,429 B）；下一步需触发 CI（kernel/rootfs/image/uboot/dtb/release，资产 30→31 含 `rknpu.ko`）、回填 `docs/release-notes/v0.1.8.md`、确认 `librknnrt` 再分发许可，并按 `docs/13` §6 实机验收（SCMI 时钟 / IOMMU / devfreq 200–800 MHz / `rknn_bench`）。
- **设备现状（试验机）**：引导区为 v0.1.7 U-Boot（已实机验证按键下载模式与正常启动）；rootfs 仍为旧 `a0b5e8f` 构建（未刷 v0.1.6+，故 chrony 未实机；未刷 v0.1.7 DTB/内核）；`/data` 内有刷机前引导区备份。具体地址/口令/串口桥状态见本地 `LOCAL_HANDOFF.md`。
- **其他未完成（P1/P2）**：chrony 实机验证；整盘 rootfs 升级与回归（LXQt 桌面、U 盘整盘启动、ISO/UDF）；U-Boot 对部分 U 盘枚举失败；摄像头/媒体栈迁移（`docs/12`）；面板/背光/触摸、WiFi 88x2es、音频 ACM8623、Type-C host、USB3.0 quirk。

## 下一位接手时

### 先读什么

1. 本页 → [e11_ubuntu 交接总览](https://github.com/zaoanshijie/e11_ubuntu/blob/main/docs/14-交接总览.md) → `docs/02-工程状态.md` →（NPU）`docs/13-NPU移植实施.md` →（刷机）`docs/08-分区与刷机流程.md`。
2. 本仓库 E11 Studio：[README.md](../README.md)、[ROADMAP.md](ROADMAP.md)、[DEPLOY.md](DEPLOY.md)、`LOCAL_HANDOFF.md`。
3. 工程约定：根目录 `AGENTS.md`（先读状态、区分本地源码/已部署/现场确认、每次写入前备份并记录恢复方法、公开文档脱敏、交付前跑 `python tools/export_public.py`）。

### e11_ubuntu 下一步（按优先级）

1. **P0 v0.1.8 NPU**：确认 `origin/main` 含 `f6e3c1e` 后触发 CI（打 tag `v0.1.8` 或推送非 `[skip ci]` 提交）→ 核对 kernel/rootfs/image/uboot/dtb/release 六 job → 回填 `docs/release-notes/v0.1.8.md` 哈希并 `gh release edit` → 刷入设备实机验收（见 `docs/13` §6；回退 `rm /etc/modules-load.d/rknpu.conf && modprobe -r rknpu`）→ 确认 `librknnrt`/`rknn_api.h` 许可。
2. **P1 系统闭环**：给设备刷入 v0.1.6+ rootfs（或整盘 v0.1.7/v0.1.8 镜像）后验证 chrony（`systemctl is-active chrony`、`timedatectl`、`chronyc tracking`、`apt-get update`）；回归 LXQt、U 盘整盘启动、ISO9660/UDF、`/data` 初始化与引导区/分区健康（`sgdisk -v`）。
3. **P2 外设补齐**：摄像头（`docs/12`：GC2083 + 主线 rkcif/dw-mipi-csi2rx/CSIDPHY + PDM + SPI3 云台，软件编码）、面板/背光/触摸、WiFi 88x2es、音频 ACM8623、Type-C host、USB3.0 quirk；U-Boot 对部分 U 盘枚举失败需排查。
4. **文档维护**：每次变更/测试/回滚追加 `e11_ubuntu/docs/02-工程状态.md` 文末记录；涉及发布更新 `release-notes/vX.Y.Z.md`、`docs/00-索引.md`；保留失败结论并注明替代项。

### 本仓库（E11 Studio / 小飞）下一步

- 第二台 E11：现场核对真人对话听感、字幕方向、播放同步。
- 首台样机：重新确认在线版本（上次 2.0.1），按需升级到 2.3.0；两机重启后均需从桌面手动开启小飞，禁止沿用旧 `resume.sh`。
- 路线图未完成项：阶段 06 提速（已建分段基线，暂缓）、阶段 08 播报打断与回声消除（AEC）、阶段 13 摄像头视觉识别（待评估）。

### 本地运行环境（只写在本工作区本地文件）

- 设备 DHCP 地址、登录口令、串口桥地址/当前状态、U-Boot 引导区备份路径、本地临时工作副本与工具路径、git 代理等见 **`LOCAL_HANDOFF.md`**（根目录，本地交接用，不进入公开导出）。
- 高危提醒：写引导区前先备份前 32 MiB 并回读校验；RKDevTool 地址是 512 字节扇区号（`0x40` = 字节 `0x8000`），Linux `dd` 必须换算字节偏移；具体见 `e11_ubuntu/docs/08`。

## 公开里程碑

详见[成果索引](../INDEX.md)。本份公开摘要省略内部现场日志。
