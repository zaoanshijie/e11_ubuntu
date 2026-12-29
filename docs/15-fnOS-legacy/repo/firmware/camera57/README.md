# 摄像头完整实现（GC2083 / 2026-12-13）

> 这是让 E11 内置摄像头在 fnOS 6.18.18 上出画面的**完整实现**，
> 从另一个会话的工作目录整理进来，供复现。
>
> 结论、实测数据、我之前的错误判断 → [../../CAMERA.md](../../CAMERA.md)
>
> **实测画面**（本机 RTSP 拉帧，960×540）：
>
> ![RTSP 实拍帧](preview-rtsp-frame.jpg)

---

## 链路

```
GC2083 (I2C2 M1 / 0x37, AVDD=GPIO3_D1, PWDN=GPIO3_D0, camclock 24MHz)
   → CSI2 D-PHY → dw-mipi-csi2rx (fdfb0000.csi)
   → rkcif / VICAP (fdfe0000.video-capture)  → /dev/video0 (rkcif-mipi0-id0)
   → develop   输出 P6 1920 1080（真 1080P，含 AWB）
   → ffmpeg    -s 960x540（在这里才缩）+ libx264
   → mediamtx RTSP 960×540@15
```

格式 `SRGGB10_1X10` / 1920×1080，采集实测 **30.01 fps**。

> ⚠️ **`develop` 输出的是 1920×1080，不是 960×540**。
> 缩到 540p 是 ffmpeg 干的。采集和色彩处理全程 1080P。

---

## ⚠️ 先说三个最容易踩的点

1. **不是 rkisp 路线。** 我一开始按原厂 DTB 的 `rkisp`/`csi2-dphy1` 移植了整套
   `video_rkisp.ko` + `phy_rockchip_csi2_dphy*.ko` + `sc2336.ko`，
   **全部 probe 成功但拿不到画面**。真正能出图的是
   `rkcif`/VICAP + `dw-mipi-csi2rx`，而且用 **Linux master 的 V4L2 新 API**，
   不是 Rockchip BSP 那套旧框架。
2. **sensor 不应答 I2C ≠ 硬件坏。** `i2cdetect -y 2` 扫不到 `0x37` 时我以为是硬件问题
   （两台机器表现一致，更强化了这个误判）。实际是 **I2C2 的时钟/GPIO 使能顺序**：
   得先把 camclock 24 MHz 拉起来、把 GPIO 复用配对，I2C2 才通到 sensor。
   **一定要先只做 bus 阶段验证 `0x37` 应答，再叠视频链路。**
3. **DTB 要分三阶段叠**。一次性全打开会撞引脚。

---

## 文件索引

### 驱动源码

| 文件 | 说明 |
|---|---|
| `e11gc.c` | **实际使用的 GC2083 驱动**（小幅、聚焦） |
| `gc2083.c` | GC2083 驱动参考实现（参考 OpenIPC/OpenGenic） |
| `dw-mipi-csi2rx.c` | MIPI CSI2 接收（Linux master `drivers/media/i2c/synopsys/`） |
| `mipi.c` | 上述文件的参考/备份版本 |
| `rkcif-*.c` / `rkcif-*.h` | VICAP 控制器（`rkcif-capture-mipi/dvp`、`rkcif-stream`、`rkcif-dev`、`rkcif-interface`、`rkcif-regs.h`） |
| `camclock.c` | 摄像头时钟（24 MHz）驱动，写 GRF `0x64 = 0x1000` |
| `vipower.c` | 摄像头供电（AVDD/PWDN GPIO）驱动 |
| `sc2336.c` | 副摄 SC2336 驱动参考（**未点亮**，主摄是 GC2083） |
| `regs.h` / `grab.h` | 寄存器定义 / 采集结构 |
| `live.c` | ⭐ **实际部署的就是这份**（编译后叫 `develop`）。输出 1920×1080，灰世界 AWB + 中值/过曝统计，Reinhard 色调曲线 |
| `develop.c` | 早期版：输出 **960×540**（2×2 采样），纯 sqrt 曲线，stderr 打 `white=...`。**未部署** |
| `develop1080.c` | 中间版：输出 1920×1080，**梯度自适应去马赛克**（比 live.c 精细）+ LUT 加速。**未部署** |
| `i2s-ref.c` / `pinref.c` | 音频 / 引脚参考（体积大，属参考资料） |

### 逐步定位用的探测工具

摄像头这块最费时间的不是写驱动，是**确认硬件到底接在哪、怎么上电**。
这些是按顺序写的小工具，留着可以复现定位过程：

| 文件 | 用途 |
|---|---|
| `id.c` / `id2.c` / `id3.c` | 逐步扫 GPIO / 试不同 AVDD/PWDN 组合，读 sensor ID |
| `hardware-id.c` | 读硬件标识 |
| `pan57.c` / `live.c` / `render.c` / `m0.c` / `seq.c` / `seq2.c` | 各种单点验证 |

### DTB（三阶段）

| 文件 | 阶段 | 内容 |
|---|---|---|
| `base.dtb` | base | 原始 `rk3566-box-demo.dtb`（SHA256 可校验） |
| `bus.dtb` + `bus.dtsi` | bus | I2C2 M1 @100 kHz + GPIO4_B5/B4 + GPIO4_A7 |
| `test.dtb` / `vi.dtb` + `vi.dtsi` + `camera.dtsi` | vi | CSI + VICAP + IOMMU + `e11-camera-test` 节点 |
| `pins.dtsi` / `rk.dtsi` / `peripherals.dtsi` / `io-local.dts` | 片段 | dtsi 源片段 |
| `env.vi` | boot | 生效时的 `fnEnv.txt` 内容 |
| `backup-prebus/` | 备份 | bus 修改前的 `fnEnv.txt` + `boot.scr` + `boot.cmd` + `rk3566-box-demo.dtb` |

**最终生效**：`/boot/dtb/rockchip/rk3566-e11-io57.dtb`，`fnEnv.txt` 里
`fdtfile=rockchip/rk3566-e11-io57.dtb`。

### 构建脚本

```sh
build-bus.sh    # → bus.dtb
build-vi.sh     # → vi.dtb / test.dtb
build-io.sh     # → io 相关 DTB
generate.sh     # 生成 test.dtb
Makefile        # 驱动编译（内核头文件路径按需改）
```

### 部署与运行

| 文件 | 说明 |
|---|---|
| `deploy.sh` | 部署驱动 + 工具到 `/usr/local/lib/e11-gc2083/` |
| `setup2.sh` | 装模块 + 配 media-ctl 拓扑 |
| `e11-camera` | **采集工具**：`setup` / `test` / `jpg > frame.jpg` |
| `io-start` | 扬声器顺序 + 云台 SPI 初始化 |
| `publish` / `publish2` | RTSP 推流脚本（develop → ffmpeg x264 → mediamtx） |
| `e11-gc2083.service` | 采集管线服务（开机装模块 + 配拓扑 + 设 gain/exposure） |
| `e11-io.service` | io 服务（`ConditionPathExists=/proc/device-tree/e11-microphones`） |
| `e11-rtsp.service` | mediamtx RTSP 服务（`runOnDemand`，本机 EasyNVR 用） |
| `mediamtx.yml` / `local.yml` | mediamtx 配置（`127.0.0.1:8554`，path `e11`） |
| `restore57.sh` | **还原**：校验现场 → disable 服务 → 换回 `fnEnv.txt` → 重启。⚠️ **旧版，不适用于当前设备树** |
| `capture.sh` / `tune.sh` / `stability.sh` | 抓图 / 调参 / 稳定性测试 |
| `audio2.sh` | 音频相关（顺序调整） |

### 云台 / 按键 / 拍照（2026-12-13 晚新增）

这组把摄像头从“能看”做成了“能用”：网页云台、实体按键拍照、双击关机。
完整验收记录见 [摄像头与外设适配总结](../../docs/02-硬件与外设/摄像头与外设适配总结-2026-12-13.md)。

| 文件 | 说明 |
|---|---|
| `onvif57.py` | **ONVIF 适配程序**，监听 `127.0.0.1:18089/onvif/device_service`，把水平指令交给 `e11-pan` |
| `pan57.c` | 云台电机程序（编译为 `/usr/local/sbin/e11-pan`），经 **SPI3** 驱动 TMI8150B |
| `e11-onvif.service` | ONVIF 服务 |
| `power57.py` | **电源键双击关机**，读 RK809 按键事件 → `systemctl poweroff` |
| `e11-power.service` | 电源键服务 |
| `e11-snap` | **接听键拍照**脚本，存到 `/vol1/1000/Photos/E11/`；设备忙时从视频流截 960×540 |
| `e11-snap.service` | 拍照服务（按需启动，不常驻） |
| `e11-volkeys.py` | 音量键 + 接听键分发（20:57 版，接听键从静音改为拍照） |
| `e11-volkeys.service` | 音量 / 接听键服务 |
| `keys-install.sh` / `backup-installed57.sh` | 按键安装脚本 / 已装内容备份脚本 |
| `ptzcheck.py` / `onvif-test.py` / `pancheck.sh` / `mic-proof.py` | 云台 / ONVIF / 麦克风测试工具 |
| `keys2.log` | 按键实测日志 |

**云台几个坑**（验收时踩过的）：

- `/etc/e11-pan-reverse` 用于校正画面方向，所以**网页方向与底层命令名是相反的**
- 相对步数存 `/var/lib/e11-pan/offset`，范围 **−24 ~ +24**，**这个数不是角度**
- **直接调命令行会绕过计数和软件限位**，调云台只能通过 ONVIF
- 每次只走一小步，间隔 < 0.9 秒或电机忙时新动作会被忽略

### 辅助

| 文件 | 说明 |
|---|---|
| `keycheck.py` / `stats.py` / `stockcam.py` / `mic-level.py` | 校验 / 统计 / 原厂对比 / 麦克风电平 |
| `MotorController.kt` | 云台控制（Android/Kotlin，参考原厂实现） |
| `motor.asm` / `motor.ref` / `ipcamera_test.ref` | 云台电机 + 原厂参考 |
| `final-test.log` / `stability.log` / `vi.log` | 实测日志（`final-test.log` 有 30.01 fps 记录） |
| `原版-README-中文已损坏.md` / `原版-使用说明-中文已损坏.md` | 原作者说明的原始文本。**注意：中文部分在源文件里已经是 `?` 占位符**（任何编码都解不出），但**英文/数字部分完好**（SHA256、`I2C2 M1 100 kHz`、`GPIO4_B5/B4`、`GRF 0x64 = 0x1000`、`0x37 → 03f0/03f1 → 2083` 等）。本目录的技术描述以这些完好片段 + 实机验证为准 |

---

## 复现步骤

### 0. 前置

- 内核 `6.18.18.c1202-trim`
- 对应内核头文件（编译驱动用）
- 备份好 `/boot/dtb/rockchip/rk3566-box-demo.dtb` 和 `/boot/fnEnv.txt`

### 1. bus 阶段（**必须先过这关**）

```sh
sudo sh build-bus.sh
# 刷 bus.dtb，改 fnEnv.txt 的 fdtfile 指过去，重启
i2cdetect -y 2      # 必须能看到 0x37
```

**看不到 `0x37` 就别往下走。** 回查 camclock 24 MHz 和 GPIO 复用顺序——
这是整件事最核心的坑。

### 2. vi 阶段

```sh
sudo sh build-vi.sh
# 刷 vi.dtb，重启
dmesg | grep -iE 'gc2083|rkcif|csi2'
# 期望：GC2083 ID 2083 verified / registered rkcif-mipi0-id0 as /dev/video0
```

### 3. 部署驱动与工具

```sh
sudo sh deploy.sh          # → /usr/local/lib/e11-gc2083/
sudo sh setup2.sh          # 装模块 + media-ctl 拓扑
sudo systemctl enable --now e11-gc2083.service
```

### 4. 验证

```sh
sudo e11-camera test       # 期望 30 fps 左右
sudo systemctl stop e11-rtsp  # 抓单帧前先停，否则 Device busy
sudo e11-camera jpg > frame.jpg
```

### 5. RTSP（可选）

```sh
sudo systemctl enable --now e11-rtsp.service
ffprobe -rtsp_transport tcp rtsp://127.0.0.1:8554/e11
```

> ⚠️ 要让**其它机器**（如 EasyNVR）拉流，得把 `local.yml` 的
> `rtspAddress: 127.0.0.1:8554` 改成 `:8554`（否则只听本机）。
> 拉流地址：`rtsp://<设备IP>:8554/e11`，H.264 / 960×540 / 15fps / 仅 TCP。

---

## 在第二台机器复现（2026-12-13 实测通过）

完整流程、两台机器对比数据、EasyNVR 接入和踩坑记录都在
**[`reproduce/`](reproduce/)**：

```sh
sudo sh reproduce/01-deploy.sh          # 部署（不重启）
sudo reboot                             # 让 DTB 生效
sudo sh reproduce/02-verify.sh          # 验证
sudo sh reproduce/03-enable-rtsp.sh     # 接 EasyNVR 才需要
sudo sh reproduce/04-tune-gain-exposure.sh
```

第二台机实测：30.01 fps、RTSP 960×540 15fps、跨机拉流成功，
**NPU / 内屏 / 背光 / 音频 / 音量键全部未受影响**。

---

## 注意

- `e11-camera jpg` 报 **`Device or resource busy` 是正常的**——mediamtx 占着 `/dev/video0`
- RTSP **只监听 `127.0.0.1`**，外部连不上（设计给本机 EasyNVR）
- `e11gc` 有运行时参数：`gain`（1/2/4/8）、`exposure`
- **PDM 麦克风会占 `card1`**，脚本别写死声卡编号
- 还原：`sudo sh restore57.sh` 然后重启（只换 boot 选择，不动 DTB 文件，可反复切）

---

## 未收录（体积原因）

`*.ko`（编译产物，用 `Makefile` + `build-*.sh` 自己编）、`mtx.tgz`（mediamtx 二进制包）、
`working57.tar.gz` / `phase2-backup.tgz`（整机备份）、`.jpg`（调参截图）。
需要原始整包可以问作者。

---

## 关于文档可信度

原作者的两份说明（`原版-*.md`）**中文已经变成 `?`**，是源文件写入时就丢了编码，不是读取问题。
所以本目录的 `README.md` 是根据两件事重建的：

1. 原版里**仍然完好的英文/数字片段**（寄存器值、GPIO 号、路径、SHA256、模块名）
2. **本机实机验证**（dmesg、media-ctl 拓扑、采集帧率、RTSP 拉帧、PDM 录音统计）

凡是本 README 写了「实测」的，都是跑过的；纯推断的地方已避免下结论。
中文叙述的细节如果与原意有出入，以 `原版-*.md` 里的英文/数字为准。
