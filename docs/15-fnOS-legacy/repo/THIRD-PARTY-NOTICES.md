# 第三方组件与许可说明

本页面汇总仓库内引用或运行时下载的第三方组件。项目整体许可证（`LICENSE`）不覆盖第三方组件，各组件遵循其自身条款。

## E11 Studio / 语音（发布时按需下载，不在仓库内）

| 组件 | 版本 | 来源 | 许可 / 状态 |
| --- | --- | --- | --- |
| `sherpa-onnx` | 2.0.4 | PyPI（k2-fsa/sherpa-onnx） | Apache-2.0 |
| `sherpa-onnx-core` | 2.0.4 | PyPI（含 ONNX Runtime 等原生库） | Apache-2.0；内嵌 ONNX Runtime 为 MIT |
| 唤醒模型 `sherpa-onnx-kws-zipformer-wenetspeech-3.3M-2024-01-01` | — | k2-fsa/sherpa-onnx Releases（kws-models） | 以归档内 LICENSE / 模型说明为准 |
| 识别模型 `sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16` | — | k2-fsa/sherpa-onnx Releases（asr-models） | 以归档内 LICENSE / 模型说明为准 |
| 合成模型 `vits-piper-zh_CN-xiao_ya-medium-int8` | — | k2-fsa/sherpa-onnx Releases（tts-models） | **MODEL_CARD 标注训练数据非商用**；仓库源码树不分发，`offline-arm.fpk`（Releases）内嵌该权重并随原归档附带 MODEL_CARD |

运行时会从 `e11studio/app/server/resources.json` 列出的上游地址下载并校验 SHA-256；仓库不包含上述运行库与模型权重。

## 仓库内包含的第三方代码 / 数据

| 文件 | 来源 | 许可 / 状态 |
| --- | --- | --- |
| `e11studio/app/server/pinyin.json` | pypinyin 拼音数据 | MIT（见 `e11studio/app/server/PYPINYIN-LICENSE.txt`） |
| `e11studio/app/server/trim.js` | fnOS 前端 SDK `@trimjs/web-app`（npm 公开包，由飞牛团队发布） | npm 包**未声明 license 字段**；属 fnOS 平台 SDK，分发条件待项目所有者与飞牛确认 |
| `firmware/camera57/` 中的 Rockchip 驱动移植代码 | Rockchip BSP `develop-6.12` | GPL-2.0（仅收录本项目的移植与改动，未分发原 BSP 源码） |
| `firmware/e11panel/` | 本项目早期版本（1.0.0–1.2.0） | 同 `LICENSE`；其引用的 `trim.js` 同上 |

## 仅在文档中引用、未随仓库分发

| 组件 | 说明 |
| --- | --- |
| Realtek 88x2es 驱动（`Cohen0415/rtl8822cs-driver`） | GPL-2.0，未分发源码与二进制；相关说明在 `docs/` |
| Rockchip BSP 内核源码 | GPL-2.0，未分发；摄像头移植补丁见 `firmware/camera-drv/patch_camera.sh` |
| ACME ACM8625P Datasheet | 仅参考寄存器定义；`firmware/audio-drv/acm8623.c` 为独立编写 |

## 可选外部服务与系统依赖（不随仓库分发）

| 项目 | 说明 |
| --- | --- |
| 云端对话接口（任意 OpenAI Chat Completions 兼容 HTTPS 端点） | 使用者自行填写并自备密钥，不随项目分发 |
| 云端音色（千问 AI / 百炼 Qwen Audio 等 TTS 服务） | 使用者自行配置、自行付费；默认不启用，可由界面退回本地小雅 |
| 屏幕渲染 | 2.3.0 的机身表情与字幕使用设备系统的 Cairo 与中文字体（`screen.py`），仓库不附带字体 |

## 状态

- 项目整体许可证尚未由项目所有者最终确定；`LICENSE` 为仓库既有内容。
- 正式分发前需确认 `trim.js`（fnOS SDK）的再分发条件，以及各模型归档内实际许可条款。
