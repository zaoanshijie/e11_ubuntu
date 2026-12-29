# AIUniBOX E11 × fnOS ｜ 成果索引

**整理范围为 2026 年 12 月 13 日至 16 日。** 项目把 E11 的扬声器、麦克风、摄像头、云台和按键接入 fnOS，并通过桌面应用 E11 Studio 提供本地媒体控制、离线语音指令、可选的云端对话与机身屏幕表情。

| 需要判断的事项 | 结论 |
| --- | --- |
| 主线是什么 | E11 Studio **2.3.0** 源码与自动部署文档。应用 ID 沿用 `e11panel`，平台为 ARM |
| 哪一版实际在运行 | 第二台样机由 1.2.0 经 2.1.0、2.2.0 覆盖升级到 **2.3.0**；首台样机上次确认 2.0.1 |
| 2.3.0 更新 | [12 月 16 日图文实测](docs/2026-12-16-e11-studio.md) · [屏幕四种状态](docs/preview/E11-moods.png) · 千问云端音色与语音强度联动嘴型 |
| 2.2.0 验证到哪一步 | 模型连接探测、控制台切换和显示帧核验通过；云端音色完成模拟响应、设备模拟超时回退，并完成千问真实固定句测试 |
| 2.1.0 验证到哪一步 | 已构建联网和离线 FPK，验证联网准备、隔离首启、缓存与修复；第二台首次部署语音，已验证拍照、带声录像和一次机身合成语音问答 |
| 使用条件 | 已完成 E11 板级适配的 fnOS，样机内核 `6.18.18.c1202-trim`。安装包不刷机、不更新内核、不安装板级驱动 |
| 是否需要云端密钥 | 本地音乐、摄像头、按键、离线唤醒和本地指令无需密钥。通用对话与云端音色由使用者自行选择服务商 |
| 是否公开安装包 | Releases v2.3.0 提供未签名的开发测试构建：`online-arm.fpk`（仅部署程序）与 `offline-arm.fpk`（约 111 MB，内嵌固定 SHA-256 的 2 个 wheel + 3 个模型） |

## 1. 按使用目的查找

| 使用目的 | 从这里开始 |
| --- | --- |
| 看 12 月 16 日做了什么 | [图文记录：小飞有了表情，也能换声音了](docs/2026-12-16-e11-studio.md) |
| 首次安装、选择联网或离线版、排查部署失败 | [2.3.0 新手指南](docs/DEPLOY.md) |
| 核对系统、设备树、声卡、摄像头与按键 | [硬件基线与验收](docs/BASELINE.md) |
| 排查 USB 3.0 硬盘掉线、重启后容量为零 | [USB 3.0 适配、验证与回退](E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md) |
| 从老面板和独立小飞服务迁移 | [1.2.0 至 2.0.1 交接与实测](docs/STUDIO.md) |
| 研究早期独立唤醒和多轮问答实现 | [语音原型复现记录](docs/VOICE.md) · 新版用户无需运行旧脚本 |
| 继续开发与查找已知问题 | [当前状态](docs/STATUS.md) · [13 阶段路线图](docs/ROADMAP.md) · [维护约定](AGENTS.md) |
| 早期硬件适配文档（刷机、分区、内屏、NPU） | [早期文档总索引](docs/00-总索引.md) |
| 准备项目展示图片 | [界面首页](docs/preview/Studio-home.png) · [四种机身画面](docs/preview/E11-moods.png) · 均为模拟设备数据 |

## 2. 这几天完成的工作

| 日期 | 主要成果 | 证据与限制 |
| --- | --- | --- |
| 12 月 13 日 | 摄像头、音频、按键及控制面板 | GC2083 拍照、EasyNVR 拉流、ONVIF 水平控制。接听键默认拍照，电源键 3 秒内双短按请求关机。未实测完整关机再上电 |
| 12 月 13 至 14 日 | 面板 1.0.0 → 1.1.x → 1.2.0 | 飞牛桌面窗口、原生目录选择、机身音乐、网页试听、定时停止、照片和带声录像。监控 RTSP 仍为无声，未实现垂直云台 |
| 12 月 14 日 | Type-C Host、USB-A 控制器与硬盘兼容 | Type-C U 盘可用。仅对 `0bda:9220` 使用兼容模式，保留 5000M 链路，双盘自动重启通过两轮。机械盘掉线原因未定，未实测供电电压 |
| 12 月 15 日 | “小飞小飞”离线唤醒、本地 ASR 和 TTS、云端文本问答 | 真人单轮问答通过。后续增加会话内短期记忆、退出清理、断网音乐控制和状态查询。真人长时测试仍需补充 |
| 12 月 15 至 16 日 | 本地与云端技能、E11 Studio 2.0.0 → 2.0.1 | 本地短指令优先，云端可选工具调用。完成旧版覆盖升级、两轮文字问答、合成唤醒、音乐暂挂和续播、约 37 秒带声录像。出现零星缓冲告警 |
| 12 月 16 日 | E11 Studio 2.1.0 自动部署 | 5 份依赖固定 SHA-256，本机生成提示音。隔离离线首启 76.1 秒、缓存复用 5.0 秒、故意损坏词表后修复 73.1 秒。未自动监听，测试不含真人听感 |
| 12 月 16 日 | 第二台实装 2.1.0 → 2.2.0 → 2.3.0 | [图文实测](docs/2026-12-16-e11-studio.md)涵盖 USB 与音视频复核、模型连接、云端音色、控制台切换和动态表情。固定句联动通过，待真人连续问答验收 |

## 3. 源码地图

| 功能 | 文件入口 |
| --- | --- |
| FPK 清单、服务生命周期、飞牛桌面入口 | [manifest](e11studio/manifest) · [cmd/main](e11studio/cmd/main) · [UI 配置](e11studio/app/ui/config) |
| 新版界面与媒体后端 | [index.html](e11studio/app/server/index.html) · [panel.py](e11studio/app/server/panel.py) |
| 模型测试、音色试听与机身动画 | [cloud.py](e11studio/app/server/cloud.py) · [display.py](e11studio/app/server/display.py) · [screen.py](e11studio/app/server/screen.py) |
| 资源清单、自动部署与本地提示音 | [resources.json](e11studio/app/server/resources.json) · [deploy.py](e11studio/app/server/deploy.py) · [make_prompt.py](e11studio/app/server/make_prompt.py) |
| 语音配置、服务管理和音频共享 | [studio.py](e11studio/app/server/studio.py) · [worker.py](e11studio/app/server/worker.py) · [audio.conf](e11studio/app/server/audio.conf) |
| 自定义唤醒词、识别合成、对话流程 | [wakeup.py](e11studio/app/server/wakeup.py) · [voice.py](e11studio/app/server/voice.py) · [talk.py](e11studio/app/server/talk.py) |
| 离线音乐与状态指令、可选模型中转 | [nasctl.py](e11studio/app/server/nasctl.py) · [bridge.py](e11studio/app/server/bridge.py) |
| 构建与测试 | [构建工具](tools/build_studio.py) · [配置自检](panel-tests/studio-smoke.py) · [界面测试](panel-tests/setup-ui.cjs) · [隔离首启测试](panel-tests/fresh-install.py) |
| 旧版独立原型 | [本地唤醒](wake57/wake.py) · [问答](talk57/talk.py) · [本地指令](talk57/nasctl.py) · 仅供历史复现，不与 Studio 同时启动 |

硬件部分收录了基线、实测和 USB 复现步骤（见 `firmware/`、`docs/`）。完整刷机镜像、驱动构建链、原厂固件、板级二进制及第三方参考代码不在本仓库内。**不要**把它当作“任意 NAS 装一个 FPK 就能获得全部硬件支持”。

## 4. 构建与自检

在 Linux、Python 3.11 环境的仓库根目录执行：

```bash
PYTHONPATH=e11studio/app/server python3 -B panel-tests/studio-smoke.py
cd e11studio && fnpack build --nosign   # 需 fnpack 1.3.3，构建见 docs/DEPLOY.md
```

隔离首启测试 `panel-tests/fresh-install.py` 会**故意损坏测试词表**，只能在专用隔离环境执行，不要对正在使用的设备或真实用户目录运行。

公开资料导出：`python3 tools/export_public.py`（文档与语音子集）、`--report`（12 月 16 日图文与配图）、`--review`（完整候选包）。脚本会检查本地文档链接、Python 语法、唤醒源码哈希及部分敏感信息格式，人工复核内容与授权仍是必要的。

## 5. 第三方与发布边界

- 项目整体许可证尚未由项目所有者确定；第三方依赖、模型权重与 SDK 的再分发条件需逐项确认。
- `trim.js` 来自 fnOS Trim 应用运行时，分发条件需核对；拼音映射依赖许可见 [PYPINYIN-LICENSE.txt](e11studio/app/server/PYPINYIN-LICENSE.txt)。
- Sherpa-ONNX、ONNX Runtime 与各模型由上游发布；TTS 模型（小雅）的 MODEL_CARD 标注训练数据非商用。云端音色是使用者自行配置的外部服务，不经本项目分发。
- 仓库**不包含**模型权重、运行库、密钥、设备配置、用户媒体或备份；联网版在安装时从上游下载并校验。
- 正式签名安装包需自行构建与验证，并补做应用中心安装、升级、卸载和实体硬件回归。

## 6. 后续优先事项

真人连续对话（唤醒率、字幕方向、长句分页、嘴型同步）、10 分钟音乐 / 带声录像与语音并发、第二台带外置硬盘的带盘重启与热插拔、无旧面板的干净系统全新安装 / 卸载 / 回退。语音打断、回声消除与摄像头视觉识别仍待开发。
