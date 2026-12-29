# 自带摄像头：已点亮 ✅（GC2083 / 2026-12-13）

> **结论先说：内置 GC2083 摄像头在 fnOS 6.18.18 上跑通了，实测 1920×1080 RAW10 采集、30 fps 稳定、画面正常。**
>
> 我之前的判断错了两次：以为走 `rkisp`（实际是 `rkcif`/VICAP），
> 以为 sensor 不应答是硬件问题（实际是 I2C2 的时钟/GPIO 使能顺序）。
> 下面保留整个过程，因为这个「错」本身对别人有用。

---

## 一句话说清现在的链路

```
GC2083 sensor → CSI2 D-PHY → dw-mipi-csi2rx → rkcif (VICAP) → /dev/video0 → RGB24 → x264 → RTSP
    ✓              ✓                ✓                ✓              ✓           ✓        ✓
```

**全链路通，出画面。**

---

## 实测数据

```
[   10.839777] e11-gc2083 e11-camera-test: GC2083 ID 2083 verified
[   11.119723] rockchip-cif fdfe0000.video-capture: registered rkcif-mipi0-id0 as /dev/video0
[   11.120992] rockchip-cif fdfe0000.video-capture: registered rkcif-mipi0-id1 as /dev/video1
[   11.129346] rockchip-cif fdfe0000.video-capture: registered rkcif-mipi0-id2 as /dev/video2
[   11.131452] rockchip-cif fdfe0000.video-capture: registered rkcif-mipi0-id3 as /dev/video3
```

```
媒体拓扑（media-ctl -p）：
  dw-mipi-csi2rx fdfb0000.csi:1  →  rkcif-mipi0:0  →  rkcif-mipi0-id0 (/dev/video0)
  格式：SRGGB10_1X10 / 1920x1080，field: none    [全部 ENABLED]

采集：v4l2-ctl --stream-mmap=4 --stream-count=120  →  30.01 fps 稳定
RTSP：h264 960×540 15fps，rtsp://<IP>:8554/e11（仅 TCP）
```

**两台机器都验证过**（原有 NPU / 内屏 / 背光 / 音频 / 音量键均未受影响）。
第二台的完整复现流程、两台对比数据、EasyNVR 接入见
[`firmware/camera57/reproduce/`](firmware/camera57/reproduce/)。

**画面实测**：拉一帧 960×540 JPEG（48 KB），窗户/窗帘/空调/床铺色彩正常，
Bayer 去马赛克干净，无偏色、无撕裂。

---

## 硬件真相（跟原厂 DTB 对完才明白）

| sensor | 型号 | I2C 总线 / 地址 | ID 寄存器 |
|---|---|---|---|
| 主摄（内置） | **GalaxyCore GC2083** | `i2c@fe5b0000` (I2C2) M1 / **`0x37`** | `0x03f0`/`0x03f1` → `20`/`83` |
| 副摄 | SmartSens SC2336 | I2C2 / `0x30` | `0x3107`/`0x3108` → `cb3a` |

**主摄是 GC2083，不是 SC2336。** 两颗的 ID 寄存器都能读，用 ID 判定型号不会错。

关键硬件细节：

```
AVDD   → GPIO3_D1
PWDN   → GPIO3_D0
camclock → 24 MHz（GRF 0x64 写 0x1000）
```

---

## 我之前错在哪（两个都值得记）

### 错 1：以为是 `rkisp`，实际是 `rkcif`（VICAP）

原厂 DTB 里 `rkisp` 和 `csi2-dphy1` 看起来像主线，我据此移植了整套 `video_rkisp.ko` +
`phy_rockchip_csi2_dphy*.ko` + `sc2336.ko`——**全部 probe 成功，但拿不到画面**。

真相是走 **`rkcif`（VICAP，`fdfe0000.video-capture`）+ `dw-mipi-csi2rx`（`fdfb0000.csi`）**
这条 newer 链路。而且它用的是 **Linux master 的 V4L2 新 API**
（`drivers/media/platform/rockchip/rkcif` + `drivers/media/i2c/synopsys/dw-mipi-csi2rx.c`），
不是 Rockchip BSP 那套旧的。

### 错 2：以为 sensor 不应答 = 硬件问题

`i2cdetect -y 2` 扫不到 `0x30`/`0x37`，两台机器（含未拆机那台）表现一致，
我判断「大概率不是软件问题」并去发帖求助。

**实际是 I2C2 的引脚/时钟使能顺序问题。** 得先把 camclock 24 MHz 拉起来、
把 GPIO 复用配对，I2C2 才能通到 sensor。顺序错了，sensor 就是不应答——
看起来像硬件死，其实不是。

> 教训：**「两台机器一样失败」不等于软件没问题**。同一个错误的 DTB 会复制出同样的失败。

---

## 实现方式

### 三层驱动（都在 `/usr/local/lib/e11-gc2083/`）

```
e11gc.ko           GC2083 sensor 驱动（自定义，参考 OpenIPC/OpenGenic 的 gc2083.c）
dw-mipi-csi2rx.ko  MIPI CSI2 接收（Linux master 版本）
rockchip-cif.ko    VICAP 控制器（Linux master 版本，注册 4 个 video 节点）
```

配套用户态：`develop`（Bayer→RGB24）、`media-ctl`、`v4l2-ctl`、
`libv4l2.so.0` / `libv4lconvert.so.0`。

### DTB 拆成三份，按需叠加

仓库里 `firmware/camera-drv/` 的思路是**分阶段**，因为一次性全打开会撞引脚：

| 阶段 | 文件 | 内容 | 为什么要分开 |
|---|---|---|---|
| base | `base.dtb` | 原 `rk3566-box-demo.dtb` | 基线，SHA256 可校验 |
| bus | `bus.dtb` | I2C2 M1 @100 kHz + GPIO4_B5/B4 + GPIO4_A7 | **I2C2 会和别的功能抢引脚**，要先单独验证总线能用 |
| vi | `test.dtb` / `vi.dtb` | CSI + VICAP + IOMMU + `e11-camera-test` 节点 | 视频链路，依赖 bus 阶段先通 |

最终生效的是 `/boot/dtb/rockchip/rk3566-e11-io57.dtb`，
`/boot/fnEnv.txt` 里 `fdtfile=rockchip/rk3566-e11-io57.dtb` 指过去。

### systemd 服务

```
e11-gc2083.service     RAW10 采集管线（setup：装模块 + media-ctl 配拓扑）
e11-rtsp.service       mediamtx，按需 RTSP（给 EasyNVR 用）
e11-onvif.service      ONVIF 水平云台（127.0.0.1:18089 → e11-pan → SPI3 TMI8150B）
e11-power.service      电源键双击关机（RK809 按键事件）
e11-snap.service       接听键拍照（按需启动，不常驻）
e11-io.service         扬声器顺序 + 云台 SPI 接口
e11-backlight.service  内屏背光（clk + iomux + pwm4 + rebind）
e11-audio.service      ACM8623 音频
e11-volkeys.service    音量键 + 接听键分发
```

前六项是摄像头与外设那一组（`e11-snap` 按需运行，空闲时不必 active），
全部 `enabled`，开机自动。详细验收见
[摄像头与外设适配总结](docs/02-硬件与外设/摄像头与外设适配总结-2026-12-13.md)。

### 采集与推流

`e11-camera` 工具（`/usr/local/sbin/e11-camera`）：

```sh
sudo e11-camera setup    # 装模块 + 配 media-ctl 拓扑（服务已自动做）
sudo e11-camera test     # 抓 120 帧测帧率
sudo e11-camera jpg > frame.jpg   # 抓一帧
```

> ⚠️ `e11-camera jpg` 在 RTSP 服务运行时**会报 `Device or resource busy`**——
> 这不是故障，mediamtx 正占着 `/dev/video0`。要看单帧就停掉 rtsp：
> `sudo systemctl stop e11-rtsp`，抓完再起。

推流链路（`runOnDemand`，有客户端才真正开拍）：

```
GC2083 采集 1920×1080 RG10
  → develop       输出 P6 1920 1080（真 1080P，含 AWB + Reinhard 曲线）
  → ffmpeg        -s 960x540（在这里才缩成 540p）+ libx264
                  ultrafast / zerolatency / crf22 / 2500k / g15 / bf0
  → mediamtx      127.0.0.1:8554/e11
```

**注意：`develop` 输出的是 1920×1080，缩到 960×540 是 ffmpeg 干的**，不是 develop。
采集和色彩处理全程 1080P。

为什么推 540p：`develop` 单帧实测 **0.10~0.11 秒**（单线程，4 核里跑一个），
也就是**上限只有 ~10fps**，推 15fps 本身就在丢帧；1080p 的 x264 在 RK3566 上更吃力。

**白平衡（无需配置，全自动）**：在 `live.c`（实际部署的那个 develop）里，
灰世界 AWB + 中值/过曝率统计，每帧重算 R/B 增益（上限 3 倍），
色调曲线是 Reinhard `263*sqrt(v/(1+v))`（不是纯 sqrt，高光压得住）。
黑电平减 65。

实时值直接在 stderr 看得到（可视化调试很方便）：

```
median=401 clipped=4.02% R=1.43 B=2.04
         ↑ 画面中值      ↑ 过曝比例  ↑ AWB 增益
```

`median` 近于 65 就是画面全黑（镜头被挡或对着暗处），
`clipped` 高就是曝光过了。调 `gain`/`exposure` 后看这两个数就能判断。

**只监听 `127.0.0.1`**，设计给本机 EasyNVR 拉流，外部设备连不上（要局域网访问得改 `local.yml` 的 `rtspAddress`）。

验证：

```sh
ffprobe -rtsp_transport tcp rtsp://127.0.0.1:8554/e11
ffmpeg -rtsp_transport tcp -i rtsp://127.0.0.1:8554/e11 -frames:v 1 out.jpg
```

---

## 额外收获：PDM 麦克风也通了

之前记录「飞牛 DTB 没有 `pdm-mic-array` 节点」——现在补上了：

```
/proc/device-tree/pdm@fe440000
声卡：card 1: E11PDM [E11PDM]  →  fe440000.pdm-dmic-hifi dmic-hifi-0
      card 0: ACM8623（扬声器）
      card 2: HDMI
```

实测录音正常，有真实环境声：

```sh
arecord -D hw:1,0 -f S16_LE -r 16000 -c 2 -d 2 test.wav
# frames=32000  peak=23786  rms=1412.2
```

注意 **PDM 麦克风会占 `card1`**，脚本里别写死声卡编号（历史上 ACM8623 的编号也变过）。

---

## 云台与按键（2026-12-13 晚补上）

摄像头能出画面之后，后来又把云台和实体按键接了起来（只在试验机上做，第二台未部署）。
完整验收见 [摄像头与外设适配总结](docs/02-硬件与外设/摄像头与外设适配总结-2026-12-13.md)。

### 水平云台（ONVIF / TMI8150B）

```
EasyNVR 网页 → ONVIF 127.0.0.1:18089 → onvif57.py → e11-pan → SPI3 → TMI8150B 电机
```

EasyNVR 里有两个入口共用同一只摄像头：

- **「E11 水平云台 → E11」走 ONVIF** —— 能左右转
- **「E11 内置摄像头」走 PULL** —— 只预览，点云台会提示协议不支持

**三个容易踩的坑**：

1. **网页方向与底层命令名相反** —— 因为 `/etc/e11-pan-reverse` 校正过
2. **相对步数不是角度** —— 存在 `/var/lib/e11-pan/offset`，范围 −24 ~ +24，未校准机械端点
3. **直接调命令行会绕过计数和软件限位** —— 只能通过 ONVIF 操作

每次只走一小步，间隔 < 0.9 秒或电机忙时新动作会被忽略（防止堵转）。

### 实体按键

| 按键 | 行为 |
|---|---|
| 接听键 | 短按拍照 → `/vol1/1000/Photos/E11/`（不再切静音） |
| 音量加减 | 扬声器音量（不变） |
| 电源键单击 | 不动作 |
| 电源键双击 | 3 秒内短按两次 → `systemctl poweroff` |

拍照是 **1920×1080 直接抓拍**；采集设备忙时退而从视频流截 960×540。

---

## 驱动参数（可运行时调）

```sh
echo 1    | sudo tee /sys/module/e11gc/parameters/gain      # 增益 1/2/4/8
echo 300  | sudo tee /sys/module/e11gc/parameters/exposure  # 曝光
```

服务启动后会自动设成 `gain=2 exposure=675`（`light.conf` drop-in）。

---

## 怎么还原 / 怎么复现

### 还原（回到没有摄像头 DTB 的状态）

```sh
sudo sh /home/admin/e11-camera57/restore57.sh
# 它会先 cmp/sha256 校验现场，再 disable e11-gc2083，把 fnEnv.txt 换回 bus 修改前的版本
sudo reboot
```

备份文件：`/boot/fnEnv.txt.prebus57`（SHA256 `a7722942ac69...1fba22`）。
`restore57.sh` 只换 boot 选择，**不动 DTB 文件本身**，所以随时可以再切回来。

### 复现要点

1. 先只做 **bus 阶段**，用 `i2cdetect -y 2` 确认 `0x37` 应答（这一步过不去别往下走）
2. 再叠 **vi 阶段**（CSI + VICAP + IOMMU + `e11-camera-test` 节点）
3. 驱动用 **Linux master** 的 `rkcif` + `dw-mipi-csi2rx`，不要用 BSP 那套
4. `e11-camera setup` 里的模块加载顺序和 `media-ctl` 拓扑配置是关键

---

## 历史记录：我为什么一直点不亮（留作对照）

以下是我当时的排查过程和结论，**结论是错的**，但过程能帮别人少走弯路。

### 当时走的 rkisp 路线

```
sensor(SC2336) → CSI2 D-PHY → MIPI-CSI2 → RKISP → V4L2
    ✗ 不应答 I2C     ✓ probe      ✓ probe    ✓ probe
```

移植了 `video_rkisp.ko`（13 MB）、`phy_rockchip_csi2_dphy.ko`、
`phy_rockchip_csi2_dphy_hw.ko`、`sc2336.ko`，从 Rockchip `develop-6.12` 移植，
改了 5 处 API 差异（`vb2_cma_sg_memops`→`vb2_dma_sg_memops`、
`devm_reset_control_array_get` 签名、`v4l2_async_notifier_clr_unready_dev` 删除、
`MODULE_IMPORT_NS` 字符串化、`CONFIG_CPU_RK3568`）。

**全部 probe 成功，但 i2c-2 上什么都没有。**

### 当时试过、都无效的

| 尝试 | 结果 |
|---|---|
| `i2c2m0` / `i2c2m1` 两组引脚都试 | 都不应答 |
| pwdn / avdd 四种电源极性组合 | 都不应答 |
| 手动拉起电源 | 都不应答 |
| 排线重插 | 不应答 |
| 换另一台**未拆机**的同型号 | 表现完全一致 → 我据此判断是硬件问题 ❌ |

### 当时的 I2C 全扫

```
i2c-0:  0x20 0x40 0x4e   ← PMIC (rk809) + husb311
i2c-1:  (空)
i2c-2:  (空)             ← 摄像头在这条上（当时以为是死路）
i2c-3:  0x0c             ← ACM8623
```

`i2c-0`/`i2c-3` 都能应答，说明控制器本身没问题——**这条推理是对的，
但由此得出「所以是硬件」是错的。中间漏了「引脚复用和时钟没配对」这个可能。**

### 当时的救命线索

[yewenkai/aiunibox-e11-edge-camera](https://github.com/yewenkai/aiunibox-e11-edge-camera)
在原厂安卓下用 Camera2 拿到了画面，证明硬件是好的。
**这条线索是对的**，它把方向从「硬件坏了」拉回「软件漏了东西」。

---

## 相关文件

| 位置 | 内容 |
|---|---|
| **`firmware/camera57/`** | ⭐ **实际跑通的完整实现**（驱动源码 + 三阶段 DTB + 构建/部署脚本 + services） |
| **`firmware/camera57/reproduce/`** | ⭐ **第二台机器复现流程**（部署/验证/RTSP/调参 + 两台对比 + EasyNVR 接入） |
| **[摄像头与外设适配总结](docs/02-硬件与外设/摄像头与外设适配总结-2026-12-13.md)** | ⭐⭐ **试验机的现场验收报告**（云台 / 按键 / EasyNVR / 备份恢复边界 / 待验证项） |
| `firmware/camera-drv/` | 早期 rkisp 路线（历史，未成功） |
| `/boot/dtb/rockchip/rk3566-e11-io57.dtb` | 生效的 DTB |
| `/boot/fnEnv.txt.prebus57` | bus 修改前的 boot 选择备份 |
| `/usr/local/lib/e11-gc2083/` | 驱动 + 用户态工具 |
| `/usr/local/sbin/e11-camera` | 采集工具 |

> 摄像头这套实现是另一次会话做出来的。完整源码已整理进
> **[`firmware/camera57/`](firmware/camera57/)**（含 `README.md` 文件索引与复现步骤），
> 别人可以照着复现。
