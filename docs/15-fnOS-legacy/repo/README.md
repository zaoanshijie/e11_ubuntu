# AIUniBOX E11 × fnOS

把中国联通 AIUniBOX-E11（RK3566 / 2 GB LPDDR4 / 32 GB eMMC）改造成一台完整的 fnOS 小主机：
**内屏、摄像头、麦克风、扬声器、实体按键**全部打通，再装上飞牛原生应用 **E11 Studio** 与离线语音助手 **小飞**。

![Platform](https://img.shields.io/badge/平台-ARM64%20·%20RK3566-4e7ae8)
![Kernel](https://img.shields.io/badge/内核-6.18.18.c1202--trim-007764)
![App](https://img.shields.io/badge/E11%20Studio-2.3.0-554ae4)
![Status](https://img.shields.io/badge/状态-样机验证-%23c47f17)

![E11 Studio · 小飞助手](docs/preview/Studio-home.png)

> 界面截图使用模拟设备数据。小飞的四种机身画面（待机 / 聆听 / 思考 / 回答）与 12 月 16 日图文实测见 [docs/2026-12-16-e11-studio.md](docs/2026-12-16-e11-studio.md)。

---

## 这台机器现在能做什么

| 能力 | 状态 | 说明 |
| --- | --- | --- |
| 内屏 720×1280 | ✅ 已点亮并固化 | 开机自动生效，方向已修正，`fbcon=rotate:3` |
| WiFi RTL8822ES | ✅ 已移植官方驱动 | `88x2es` 驱动，开机自动连接，实测 -28 dBm |
| 音频 ACM8623 | ✅ 手写驱动 | 2×14W 功放，带音量键、麦克风键 |
| 实体按键 | ✅ 已绑定 | 接听键单按拍照；电源键 3 秒内双短按请求关机 |
| USB 3.0 硬盘兼容 | ✅ 已验证 | 仅对 `0bda:9220` 启用 `usb-storage` 兼容模式，保留 5000M 链路 |
| Type-C 主机模式 | ✅ 已验证 | U 盘 / OTG，USB 2.0 480 Mbps |
| 摄像头 GC2083 | ✅ 已点亮 | 1080p RAW10 采集 30 fps，RTSP 960×540 15 fps（无音轨） |
| 云台 | ✅ 水平方向 | ONVIF 水平转动；无垂直控制 |
| PDM 麦克风 | ✅ 已打通 | 补上 `pdm@fe440000` 节点，带音频录像 |
| NPU / AI 引擎 | ✅ 已打通 | rknpu 0.9.8，四档调频，实测 600 MHz 真推理 |
| 触摸 GT1X | ❓ 未验证 | 暂无驱动 |
| AI 引擎应用商店联动 | ⚠️ 待验证 | 手动部署不触发官方联动，建议走应用商店安装 |

---

## E11 Studio 2.3.0

飞牛原生 FPK 应用（应用 ID `e11panel`，ARM），把面板、摄像头、音乐和语音助手收进一个桌面窗口。

| 模块 | 功能 |
| --- | --- |
| **小飞助手** | 本地唤醒（默认「小飞小飞」）、本地中文识别与播报、可选云端多轮问答；首次启动自动下载并校验语音资源（约 117 MB） |
| **对话模型** | 仅本地 / 云端 AI（兼容 Chat Completions）；2.2.0 起可先「测试连接」再保存，不保存草稿、不执行模型返回的指令 |
| **播报音色** | 默认本地小雅；可选云端 TTS（千问 Qwen Audio 实测），可先试听；失败自动回退本地 |
| **屏幕表情与字幕** | 2.3.0：四种显示模式（系统控制台 / 仅表情 / 表情与字幕 / 仅字幕）；待机时钟、聆听 / 思考 / 回答状态，长句字幕分页，嘴型随合成语音强度开合 |
| **本机音箱** | 扫描音乐目录、网页试听、播放控制、定时停止；与语音指令实时同步 |
| **摄像头** | 预览、拍照、带麦克风的录像、水平云台控制 |
| **按键与状态** | 接听键拍照 / 电源键关机开关、容量、温度、负载 |

**首次安装流程**（详见 [docs/DEPLOY.md](docs/DEPLOY.md)）：

1. 从 [Releases v2.3.0](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/releases/tag/v2.3.0) 下载 `E11-Studio-2.3.0-online-arm.fpk`（约 200 KB，**未签名开发测试构建**；SHA-256 `d753be88beb50fac206060e6577d87b9716a4e0b88d772b7fc0628ee55d305cc`）。
2. 在飞牛应用中心「手动安装」选择该 E11 Studio 安装包（ARM）。
3. 从管理员桌面打开 **E11 Studio** → 「小飞助手」，等待自动部署（联网版自动下载约 117 MB 的 2 个 wheel 与 3 个模型，逐个校验 SHA-256）。
4. 看到「本地功能已就绪」后保持「仅本地」，点击「开启小飞」，同意本地麦克风监听。
5. 说「小飞小飞」，听到提示音后问「设备温度是多少」。
6. 想换声音、接云端模型或开屏幕表情：在「播报音色」「对话模型」和页面底部的显示模式里选。

- 默认**仅本地**、默认关闭麦克风监听、不需要任何云端密钥。
- 联网受限或无外网环境，可改用同 Release 的 `E11-Studio-2.3.0-offline-arm.fpk`（约 111 MB，内嵌 5 份固定 SHA-256 的资源，SHA-256 `01239890000d1d435c3a59bddcdddd93f776380757f3530c3d4620d8e0d0cd8a`），首次启动不联网。
- 通用问答需自行在「云端 AI」里填写 HTTPS 端点、模型 ID 与自己的 API Key；可先点「测试连接」。
- 云端音色需要独立的语音服务密钥；即使对话选「仅本地」，开启云端音色后要朗读的文字也会发给语音服务商（麦克风原音不上传）。
- 支持从 1.2.0 / 2.0.x / 2.1.x 升级，沿用原音乐目录、音量步长与按键设置。

---

## 快速开始

| 你的情况 | 从哪里开始 |
| --- | --- |
| 已经刷好 E11 适配版 fnOS | 装应用：[docs/DEPLOY.md](docs/DEPLOY.md) |
| 机器还是原厂系统 | 从零刷机：[刷机过程与结论](docs/01-刷机与系统/刷机过程与结论.md) · [重装操作指南](docs/01-刷机与系统/重装操作指南.md) · [RELEASE_NOTES](RELEASE_NOTES.md) |
| 判断自己的机器是否具备条件 | [docs/BASELINE.md](docs/BASELINE.md) |
| 排查 USB 3.0 硬盘掉线、重启后 0 B | [USB 3.0 复现指南](E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md) |
| 研究离线语音原型（wake57 / talk57） | [docs/VOICE.md](docs/VOICE.md) |
| 从 1.2.0 面板 / 独立原型迁移 | [docs/STUDIO.md](docs/STUDIO.md) |

### 刷机与硬件适配

现有成品镜像与补丁见 [RELEASE_NOTES.md](RELEASE_NOTES.md) 与 [docs/01-刷机与系统](docs/01-刷机与系统)。整体顺序：

1. **刷入基础系统**：原版 fnOS 镜像 + GPT + 引导（RKDevTool 三行，均勾「强制按地址写」）。
2. **首次开机**：走完 fnOS 初始化，启用 SSH。
3. **装内屏补丁**：`sudo ./install.sh --no-boot`，重启。
4. **装 WiFi 补丁**：`88x2es` 驱动与固件，重启后 `nmcli` 连接。
5. **装音频与按键补丁**：`sudo ./install.sh && sudo ./verify.sh`。
6. **（可选）缩 eMMC 分区**：给飞牛存储空间留出 18.7 GiB。

硬件适配的完整背景（NPU、内屏、摄像头、Type-C、USB 3.0）见下方文档索引。

---

## 文档索引

| 文档 | 内容 |
| --- | --- |
| [docs/2026-12-16-e11-studio.md](docs/2026-12-16-e11-studio.md) | 12 月 16 日图文记录：从自动部署到千问云端音色与机身表情 |
| [INDEX.md](INDEX.md) | 成果索引：按使用目的找入口、源码地图、验证边界 |
| [docs/STATUS.md](docs/STATUS.md) | 当前状态、已集成功能、待验证项 |
| [docs/ROADMAP.md](docs/ROADMAP.md) | 13 阶段路线图、阶段 06 测速方案、后续边界 |
| [docs/DEPLOY.md](docs/DEPLOY.md) | E11 Studio 2.3.0 首次使用、对话/音色/屏幕设置、故障排查、构建说明 |
| [docs/BASELINE.md](docs/BASELINE.md) | 硬件基线与逐项验收命令 |
| [docs/STUDIO.md](docs/STUDIO.md) | 1.2.0 → 2.0.1 升级交接与实测记录 |
| [docs/VOICE.md](docs/VOICE.md) | 离线唤醒、本地识别/合成、可选云端问答复现 |
| [docs/00-总索引.md](docs/00-总索引.md) | 早期硬件适配文档总览（刷机、分区、内屏、NPU） |
| [CAMERA.md](CAMERA.md) | GC2083 摄像头点亮全过程 |
| [AGENTS.md](AGENTS.md) | 维护约定（接手前必读） |

---

## 版本与验证边界

| 版本 | 状态 |
| --- | --- |
| **E11 Studio 2.3.0** | 当前版本：[Releases v2.3.0](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/releases/tag/v2.3.0) 提供**未签名**联网版 FPK（`online-arm.fpk`）与源码快照。第二台 E11 由 1.2.0 → 2.1.0 → 2.2.0 → 2.3.0 覆盖升级，机身表情、字幕、语音强度联动、云端音色与连接测试已实机验证；**尚未**在无旧面板的干净系统上验证全新安装 / 卸载 / 回退 |
| E11 Studio 2.2.0 | 对话连接测试、独立音色、四种屏幕模式（模拟响应 + 设备模拟超时回退） |
| E11 Studio 2.1.0 | 语音资源自动部署：隔离首启 76.1 秒、缓存 5.0 秒、损坏修复 73.1 秒 |
| E11 Studio 2.0.1 | 首台样机上次确认运行版本（面板 + 四个语音后台） |
| E11 控制面板 1.2.0 | 旧版（见 `firmware/e11panel/`，仅作历史参考） |
| 独立语音原型 wake57 / talk57 | 1.x 时代的手工脚本，仅供复现研究；**不要与 Studio 同时启动** |

**已验证的数字**（2026-12-16）：隔离环境首次部署 76.1 秒，缓存复用 5.0 秒，损坏词表修复 73.1 秒；模型连接测试 2.16 秒；千问云端音色合成 1.02 秒（24 kHz 单声道 4.32 秒音频）；机身画面缓存后单帧绘制 15.7 毫秒（原 72.3 毫秒）；唤醒调参后 3/3 命中（约 1 米，小样本）。

**尚未验证**：没有旧面板的干净系统上的全新安装 / 卸载 / 回退；真人连续对话（不同音量的唤醒率、字幕方向、长句分页、嘴型同步）；10 分钟音乐 / 带声录像与语音的长时间并发；第二台带外置硬盘的带盘重启与热插拔；语音打断与回声消除；摄像头视觉识别；正式签名安装包（当前 Release 的 FPK 为未签名开发测试构建）。

本仓库源码树**不包含**：刷机镜像、驱动二进制、原厂固件、模型权重、用户照片/录音、API 密钥与设备配置。离线版 FPK（内嵌固定 SHA-256 的 5 份资源）只放在 [Releases v2.3.0](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/releases/tag/v2.3.0)，不在源码树内；正式签名安装包需自行构建并签名。

---

## 路线图

| 阶段 | 内容 | 状态 |
| --- | --- | --- |
| 01–05 | 唤醒、识别、云端问答、播报、真人问答 | ✅ 已完成 |
| 06 | 回答速度优化 | ⏸ 已搁置（已建分段基线） |
| 07 | 连续对话与上下文记忆 | ✅ 已完成（6 轮，退出/超时清空） |
| 08 | 语音打断与回声消除 | ⬜ 待开发 |
| 09 | 本地音乐控制 | ✅ 已完成（本地优先 + 云端技能兜底） |
| 10 | NAS 状态查询 | ✅ 已完成（只读、零数据外发） |
| 11 | 原生 fnOS 智能音箱 FPK | 🟡 2.3.0 已实装（自动部署、云端音色、连接测试） |
| 12 | 屏幕 AI 表情与字幕 | 🟡 2.3.0 已实现动态表情与字幕，待真人验收 |
| 13 | 摄像头视觉识别 | ⬜ 待评估 |

完整说明与阶段 06 的测量方法见 [docs/ROADMAP.md](docs/ROADMAP.md)。

---

## 仓库结构

```text
├── README.md                 本页
├── INDEX.md                  成果索引与验证边界
├── AGENTS.md                 维护约定
├── e11studio/                ⭐ E11 Studio 2.3.0 源码（FPK 清单、服务、前端、语音、屏幕）
│   ├── manifest              应用清单（appname=e11panel, version=2.3.0）
│   ├── cmd/                  FPK 生命周期（start/stop/install/upgrade...）
│   └── app/
│       ├── server/           panel.py · studio.py · talk.py · wakeup.py · cloud.py · display.py · screen.py …
│       ├── ui/               图标与桌面入口配置
│       └── bin/              aplay / arecord 包装脚本（音频共享）
├── panel-tests/              配置自检、隔离首启、界面模拟测试
├── tools/                    build_studio.py（构建 FPK）· export_public.py（导出公开资料）
├── docs/                     2026-12-16-e11-studio.md · BASELINE · DEPLOY · ROADMAP · STATUS · STUDIO · VOICE · preview/
│   ├── 01-刷机与系统/        刷机过程、重装、eMMC 分区
│   ├── 02-硬件与外设/        音频 WiFi 摄像头调查报告
│   ├── 03-内屏显示/          内屏点亮终局、补丁包方案
│   ├── 04-应用与面板/        旧版 E11 控制面板说明
│   ├── 05-排障记录/          假死排查
│   └── archive/              过程记录（结论可能已被推翻）
├── firmware/                 硬件适配源码：声卡驱动、内屏/背光驱动、NPU DTB 合并、摄像头
├── scripts/                  AI 引擎运维脚本、诊断与校验脚本
├── patches/                  内屏 / WiFi / 音频补丁包
├── images/                   GPT 与引导
├── CAMERA.md                 摄像头点亮记录
├── E11-fnOS-USB3.0…复现指南.md
└── RELEASE_NOTES.md          刷机镜像说明
```

---

## 第三方组件与许可

| 组件 | 用途 | 许可 / 分发说明 |
| --- | --- | --- |
| [sherpa-onnx 2.0.4](https://pypi.org/project/sherpa-onnx/) | 唤醒、识别、合成引擎 | Apache-2.0（运行时按需下载，不在仓库内） |
| ONNX Runtime | 推理后端 | MIT |
| k2-fsa 唤醒 / 识别 / 合成模型 | 语音模型 | 来自 sherpa-onnx 官方 Releases，条款以各归档内 LICENSE / MODEL_CARD 为准 |
| piper `zh_CN-xiao_ya-medium` | 中文合成 | **MODEL_CARD 标注训练数据非商用**（原始说明随归档）；`offline-arm.fpk` 内嵌该模型，仅限非商用使用 |
| pypinyin 数据 | 拼音映射 | MIT，见 `e11studio/app/server/PYPINYIN-LICENSE.txt` |
| `trim.js` | fnOS Trim 应用运行时 | 不自选许可；再分发前请核对 fnOS SDK 条件 |
| ACM8623 驱动 | 手写驱动 | 依据 ACM8625P Datasheet 与 / 或公开渠道资料 |

**本仓库源码树不附带任何模型权重、运行库与镜像**。Releases v2.3.0 同时提供：
- `online-arm.fpk`（约 200 KB）：只有自动部署程序，安装时从上游官方地址下载并校验；
- `offline-arm.fpk`（约 111 MB）：内嵌同样 5 份固定 SHA-256 的资源（2 个 wheel + 3 个模型），无网环境也能部署。其中小雅合成模型 MODEL_CARD 标注训练数据非商用，请留意。
仓库未新增项目级开源许可证；`LICENSE` 为仓库此前既有内容，新收录组件的许可仍待项目所有者确认。逐项清单见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。

---

## 隐私与边界

- 默认仅本地模式：唤醒、识别、播报和本地指令都在设备内完成，不发送任何数据。
- 只有显式切换到「云端 AI」才会发送唤醒后的文本与最多 6 轮会话上下文（不发送音频），且使用你自己的密钥。
- 配置与密钥只保存在设备本机（权限 0600），不随仓库或安装包分发。
- 遥控 / 摄像 / 语音能力使用前请确认你已获得所在环境的许可。

---

## 致谢

- 飞牛 fnOS 团队
- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx)（k2-fsa）
- [Cohen0415/rtl8822cs-driver](https://github.com/Cohen0415/rtl8822cs-driver)（Realtek 88x2es 驱动）
- Rockchip BSP 内核源码
- ACME ACM8625P Datasheet
