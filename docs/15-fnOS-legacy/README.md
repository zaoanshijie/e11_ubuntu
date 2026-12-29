# fnOS / E11 Studio 旧工程归档（已停止维护）

> 源工程：`AIUniBOX-E11-fnos`（E11 Studio 小飞 + 飞牛 fnOS 改造，公开仓库 `yuanyiHY/AIUniBOX-E11-fnos`）。
> 归档日期：2026-12-29。**原工程已停止维护**，文档、工具说明与工具/源码统一迁入本仓库保存。
> 归档位置：`docs/15-fnOS-legacy/repo/`（按原仓库目录结构原样镜像，文件名与相对链接保持可点）；工具操作说明见 [`../16-工具使用手册.md`](../16-工具使用手册.md)。

## 1. 这是什么、和 e11_ubuntu 什么关系

旧工程把 E11 刷成 **飞牛 fnOS 1.2.1011（内核 `6.18.18.c1202-trim`，vendor 6.18 派生）**，并做了内屏/背光、WiFi、音频功放、摄像头云台、USB 3.0 兼容、NPU、实体按键适配，上面跑飞牛应用 **E11 Studio 2.3.0**（含离线语音助手「小飞」）。

`e11_ubuntu` 是主线 **Linux 6.18.70 + Ubuntu Base 24.04** 移植。两套系统**内核基线、DTB、rootfs、镜像、刷机分区都不同，不能混用**，但旧工程已实机验证的硬件结论、驱动源码、DTB 合并脚本与踩坑记录可直接作为 `e11_ubuntu` 的 P2 外设迁移参考（见 §4）。

## 2. 快速入口（`repo/` 内路径）

| 想找什么 | 看哪里 |
|---|---|
| 旧工程总览（功能表、安装、版本、验证边界） | [`repo/README.md`](repo/README.md) |
| 成果索引与验证边界 | [`repo/INDEX.md`](repo/INDEX.md) |
| 当前状态、已集成功能、待验证项 | [`repo/docs/STATUS.md`](repo/docs/STATUS.md) |
| 13 阶段语音路线图与测速方案 | [`repo/docs/ROADMAP.md`](repo/docs/ROADMAP.md) |
| E11 Studio 2.3.0 安装/设置/排障/构建 | [`repo/docs/DEPLOY.md`](repo/docs/DEPLOY.md) |
| 1.2.0 → 2.0.1 升级交接、旧控制面板 | [`repo/docs/STUDIO.md`](repo/docs/STUDIO.md) |
| 离线唤醒 / 识别 / 合成 / 云端问答复现 | [`repo/docs/VOICE.md`](repo/docs/VOICE.md) |
| 硬件基线与逐条验收命令 | [`repo/docs/BASELINE.md`](repo/docs/BASELINE.md) |
| 12 月 16 日图文实测 | [`repo/docs/2026-12-16-e11-studio.md`](repo/docs/2026-12-16-e11-studio.md) |
| 摄像头 GC2083 点亮全过程 | [`repo/CAMERA.md`](repo/CAMERA.md) |
| USB 3.0 硬盘 0 B / 自动重启复现与 `0bda:9220` 兼容 quirk | [`repo/E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md`](repo/E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md) |
| 刷机、重装、eMMC 分区重划 | [`repo/docs/01-刷机与系统/`](repo/docs/01-刷机与系统/) |
| 音频 / WiFi / 摄像头 / 音量键调查报告 | [`repo/docs/02-硬件与外设/音频WiFi摄像头调查报告-2026-12-05.md`](repo/docs/02-硬件与外设/音频WiFi摄像头调查报告-2026-12-05.md) |
| 内屏点亮四个根因、补丁包方案、接线反推 | [`repo/docs/03-内屏显示/`](repo/docs/03-内屏显示/) |
| 旧版 E11 控制面板（1.0.0–1.2.0） | [`repo/docs/04-应用与面板/`](repo/docs/04-应用与面板/) |
| `/var/log/auth.log` 坏块导致系统假死排查 | [`repo/docs/05-排障记录/45系统假死排查-一个坏日志引发的雪崩.md`](repo/docs/05-排障记录/45系统假死排查-一个坏日志引发的雪崩.md) |
| NPU 点亮的 DTB 四层节点推导 | [`repo/docs/NPU打通记录.md`](repo/docs/NPU打通记录.md) |
| 早期硬件适配文档总索引 | [`repo/docs/00-总索引.md`](repo/docs/00-总索引.md) |
| 过程记录（结论可能已被推翻） | [`repo/docs/archive/`](repo/docs/archive/) |
| 界面截图与动图 | [`repo/docs/preview/`](repo/docs/preview/) |
| 旧工程论坛宣传稿草稿 | [`repo/恩山论坛帖子.md`](repo/恩山论坛帖子.md) · [`repo/恩山论坛帖子-2026-12-13.md`](repo/恩山论坛帖子-2026-12-13.md) |

### 源码保存位置（`repo/` 下）

| 路径 | 内容 |
|---|---|
| `repo/e11studio/` | E11 Studio 2.3.0 源码（FPK 清单 `manifest`、`cmd/` 生命周期、`app/server/` Python 服务、`app/ui/`） |
| `repo/firmware/` | 硬件适配源码与脚本：`audio-drv/acm8623.c`、`panel-drv/`（面板+背光）、`camera57/`（GC2083/RTSP/ONVIF/按键/PDM）、`camera-drv/`、`typec57/`、`troubleshoot/`（假死修复）、`e11panel/`（旧面板）、`dtb_merge_*.py`/`dtb_analyze.py`/`dtb_map.py`/`fdt_tool.py` |
| `repo/scripts/` | `ai-runtime/`（NPU 验证/修复/清理/搬运）、`verify_after_update.sh`、`shrink_sfdisk.sh` 等 |
| `repo/talk57/`、`repo/wake57/` | 早期独立语音原型（仅复现研究，**不要与 E11 Studio 同时启动**） |
| `repo/panel-tests/` | 配置自检 `studio-smoke.py`、界面模拟 `setup-ui.cjs`、隔离首启 `fresh-install.py` |
| `repo/tools/` | `build_studio.py`（构建 FPK）、`export_public.py`（旧仓库公开导出校验）、`serial_bridge_console.py` |

## 3. 归档范围与脱敏

- **已收录**：旧仓库根目录全部 Markdown（README/INDEX/CAMERA/RELEASE_NOTES/THIRD-PARTY-NOTICES/AGENTS/USB3.0 指南/恩山帖子）、`docs/` 全部子目录与预览图、以及上述源码目录（共约 290 个文件）。
- **未收录**：`images/`、`patches/`、`dist/`（二进制镜像/补丁包/导出 zip，原仓库经 Releases 分发）；`docs/STATUS-archive.md`（私有阶段日志，含设备地址，且内容已并入本仓库 `docs/02-工程状态.md`）；`LOCAL_HANDOFF.md`（本地运行环境）；根目录 `ser*.log`（实机启动日志）。
- **脱敏替换**（原仓库的主要内网地址、MAC、SSID、设备序列号；其余内容保持原样，包括原文措辞与历史结论）：

| 原值类型 | 归档占位符 |
|---|---|
| 正式机 / 试验机 / 网关 IPv4 | `<正式机IP>` / `<试验机IP>` / `<网关IP>` |
| 无线网卡 MAC / NetworkManager 随机 MAC / AP BSSID | `<wlan0-mac-a>` / `<wlan0-mac-b>` / `<nm-random-mac>` / `<ap-bssid>` |
| 家庭 WiFi SSID | `<家庭WiFi-SSID>` |
| 设备 / Loader 序列号 | `<设备序列号>` / `<Loader序列号>` |

- 第三方源码文件头里的版权邮箱（GPL 内核代码）、`192.168.0.0/16` 网段、出厂默认 MAC `02:00:00:00:00:01` 等非个人信息保留不变。
- 原仓库内相对链接已随目录结构保留；指向未收录二进制（`images/`、`patches/`）的链接会失效，属预期。
- 公开再分发前请遵守原仓库与第三方许可（`repo/THIRD-PARTY-NOTICES.md`、`repo/docs/VOICE.md` 关于小雅模型非商用等说明）。

## 4. 对 `e11_ubuntu` 仍有复用价值的结论（对应待办 P2）

| 方向 | 旧工程已验证结论 / 可复用资产 | 归档位置 | e11_ubuntu 现状 |
|---|---|---|---|
| WiFi RTL8822ES（SDIO `024C:A822`） | `88x2es` 驱动由 6.1 移植到 6.18（6 处内核 API 改动）；必须 blacklist 认错芯片的 `aic8800_fdrv`；NetworkManager 设 `preserve` 防 MAC 随机化；装完 `depmod -a` | `repo/docs/02-硬件与外设/音频WiFi摄像头调查报告-2026-12-05.md` 第九节；`repo/docs/00-总索引.md` WiFi 速记 | 未迁入（P2-9） |
| 音频 ACM8623（i2c3 `0x0c` + I2S1） | 手写 `acm8623.c`（`SOC_SINGLE_EXT_TLV` 注意 `private_value` 指针）；上电 `0x03`=Play；I2S1 必须 CPU 当主（`bitclock-master`/`frame-master`）；DTB 关 `/spdif@fe460000` 与 `/spdif-sound` 让出 `gpio1-4`；寄存器 `0x0F/0x10`（`0xD0`=0 dB，默认 −40 dB） | `repo/firmware/audio-drv/`、`repo/firmware/dtb_merge_audio.py`、`repo/firmware/dtb_merge_nospdif.py`、`repo/docs/02-硬件与外设/音频WiFi摄像头调查报告-2026-12-05.md` | 未迁入（P2-9） |
| 内屏 720×1280 MIPI-DSI + 背光 | 四个根因：panel probe 同步 attach→DRM bind -22（改 delayed attach）；`rockchip_pwm_apply()` 在开时钟前写寄存器；GPIO0 IOMUX 在 PMU_GRF 且 GRF hiword 写掩码；必须 rebind pwm4。调用 `fbcon=rotate:3` | `repo/docs/03-内屏显示/内屏点亮终局.md`、`repo/firmware/panel-drv/` | 未迁入（P2-8） |
| 摄像头 GC2083 + 云台 + PDM | GC2083 RAW10 1080p 30 fps → rkcif → RTSP 960×540 15 fps（无音轨）；`pdm@fe440000` 节点；SPI3 云台 ONVIF 水平控制；软件编码（主线无 VEPU/rkvenc 硬件编码，需软件 x264） | `repo/CAMERA.md`、`repo/firmware/camera57/`、`repo/docs/02-硬件与外设/摄像头与外设适配总结-2026-12-13.md` | 部分评估（`docs/12`），未迁入（P2-7） |
| USB 3.0 硬盘 `0bda:9220` | 仅对该 VID:PID 使用 `usb-storage` BOT 兼容模式并保留 5000M 链路；USB-A DTB 改动与回滚 | `repo/E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md`、`repo/firmware/typec57/` | 未迁入（P2-9） |
| Type-C host | `husb311`/`rt1711h` 节点 + Type-C U 盘/OTG（480M）；未测供电电压 | `repo/docs/02-硬件与外设/Type-C当USB网卡.md`、`repo/firmware/typec57/` | 未迁入（P2-9） |
| 实体按键 ADC | 旧系统阈值 1750 / 297500 / 980000 µV（Linux `adc-keys` 取最近阈值）；主线实测 raw 为音量+ 31 / 音量- 253，已改 54500 / 445000 µV（见 `docs/05`、`docs/10`） | `repo/docs/00-总索引.md` 音量键速记、`repo/firmware/dtb_merge_keys.py` | 已迁入（v0.1.7） |
| NPU rknpu 0.9.8 | 飞牛 DTB 缺四层节点：NPU 节点 → `power-domain@6` → OPP/leakage → `rknpu-supply`；`dtb_merge_npu.py` 可做 DTB 合并参考 | `repo/docs/NPU打通记录.md`、`repo/firmware/dtb_merge_npu.py`、`repo/scripts/ai-runtime/` | 已迁入（`docs/13`、v0.1.8 待 CI） |
| 系统假死排查法 | btrfs 坏块 → inode 定位坏文件 → rsyslogd 死循环；含 `find -inum` 与 `dmesg \| grep BTRFS` 方法 | `repo/docs/05-排障记录/`、`repo/firmware/troubleshoot/` | 通用排障参考 |
| E11 Studio / 小飞 | FPK 应用架构、离线语音（sherpa-onnx）、云端问答、屏幕表情与字幕、自动部署 | `repo/docs/DEPLOY.md`、`repo/docs/STUDIO.md`、`repo/docs/VOICE.md`、`repo/e11studio/` | 与主线 Ubuntu 无直接依赖，留档 |

## 5. 旧工程的工具与操作说明

旧工程用到的 DTB 合并/分析工具、E11 Studio 构建与测试、公开导出校验等，统一整理在本仓库 [`../16-工具使用手册.md`](../16-工具使用手册.md) 第 8 节；主线 `e11_ubuntu` 自己的串口桥/SSH/刷机/构建/CI 工具见该手册第 1–7 节。
