# 在第二台机器复现（实测通过 2026-12-13）

> 在另一台同型号 E11 上从头走了一遍，**摄像头点亮 + RTSP 出流 + EasyNVR 可接**，
> 原有功能（NPU / 内屏 / 背光 / 音频 / 音量键）全部未受影响。
>
> 本文记的是这条路径**实际跑通**的步骤和数据，脚本都在本目录。

---

## 前置：一个容易被忽略的前提

复现能一次成功的关键是**两台机器的 base DTB 完全一致**：

```
第二台机的 /boot/dtb/rockchip/rk3566-box-demo.dtb
  md5 = 54978691b908cba245f9874f91622608
  = camera57/base.dtb
  = 已打好 NPU 的那版
```

所以 `bus.dtb` / `vi.dtb` / `rk3566-e11-io57.dtb` 都是**在 NPU 版的基础上叠的**，
直接拿来用不会冲掉 NPU。

> **如果你的机器还没打 NPU DTB**，先做 NPU 那步
> （[`firmware/dtb_merge_npu.py`](../../dtb_merge_npu.py) + [NPU 打通记录](../../../docs/NPU打通记录.md)），
> 再回来做摄像头。顺序反了会丢东西。

---

## 步骤

### 1. 部署（不重启）

```sh
# 把部署物传到目标机
scp cam57_deploy.tgz rk3566-e11-io57.dtb root@<IP>:/tmp/

sudo sh 01-deploy.sh
```

它会做：

1. 校验内核（必须是 `6.18.18.c1202-trim`，否则 `.ko` 不匹配）
2. 打印当前 `box-demo.dtb` 的 md5，方便你确认是 NPU 版
3. 备份 `/boot/fnEnv.txt` → `fnEnv.txt.campre45`，备份当前 DTB
4. 解包驱动/工具/服务到 `/`
5. 把 `rk3566-e11-io57.dtb` 刷进 `/boot/dtb/rockchip/`
6. 改 `fnEnv.txt` 的 `fdtfile=rockchip/rk3566-e11-io57.dtb`
7. 生成 `/root/restore45-cam.sh`（还原脚本）
8. **不启用任何服务**（重启后再决定）

### 2. 重启

```sh
sudo reboot
```

### 3. 验证

```sh
sudo sh 02-verify.sh
```

检查项和期望值：

| 项 | 期望 |
|---|---|
| `/proc/device-tree/e11-camera-test` | 存在 |
| `/proc/device-tree/video-capture@fdfe0000` | 存在 |
| `/dev/video0~3` | 4 个节点 |
| 采集 | `30.01 fps` |
| NPU | `Initialized rknpu 0.9.8` |
| 内屏 | `card1-DSI-1: connected` |
| 背光 / 音频 / 音量键 | 全部 active |

### 4. 启用 RTSP（要接 EasyNVR 才做）

```sh
sudo sh 03-enable-rtsp.sh
```

⚠️ **这一步会改 `local.yml`**：原始配置是 `rtspAddress: 127.0.0.1:8554`（只监听本机，
设计给同机 EasyNVR）。脚本把它改成 `:8554` 监听所有接口，否则局域网里的 EasyNVR 连不上。
改之前会自动备份成 `local.yml.bak-<时间戳>`。

---

## 实测数据（两台机器对比）

| 项 | 第一台（试验机） | 第二台（正式机） |
|---|---|---|
| DTB | `rk3566-e11-io57.dtb` (62458 B, `c1e49407…`) | 同 |
| `/dev/video*` | video0~3 | 同 |
| 格式 | `SRGGB10_1X10` 1920×1080 | 同 |
| 采集帧率 | 30.01 fps | **30.01 fps** |
| RTSP 流 | h264 960×540 15fps | **h264 960×540 15fps** |
| 跨机拉流 | — | ✅ 抓到帧（52585 B） |
| NPU | ✅ | ✅ 未受影响 |
| 内屏 / 背光 | ✅ | ✅ |
| 音频 / 音量键 | ✅ | ✅ |
| PDM 麦克风 | ✅ card1 `E11PDM` | ✅ 同样出现（DTB 自带） |

---

## EasyNVR 接入

**拉流地址**：

```
rtsp://<设备IP>:8554/e11
```

例如 `rtsp://<正式机IP>:8554/e11`。

| 参数 | 值 |
|---|---|
| 编码 | H.264 |
| 分辨率 | 960×540 |
| 帧率 | 15 fps |
| 像素格式 | yuv420p |
| 传输 | **只支持 TCP**（`rtspTransports: [tcp]`） |
| 认证 | 无 |

**按需启动**：`local.yml` 是 `runOnDemand` 模式——没客户端时不拍摄，省 CPU。

```yaml
paths:
  e11:
    runOnDemand: /usr/local/lib/e11-gc2083/publish
    runOnDemandStartTimeout: 20s
    runOnDemandCloseAfter: 5s
```

所以 **EasyNVR 首次拉流会有 3~5 秒启动延迟**（要等 `publish` 脚本起 develop + ffmpeg）。
持续拉流不受影响；断开后 5 秒停拍，下次再拉又要等几秒。

> 如果你希望常驻推流（零延迟接入），可以把 `runOnDemand` 换成系统服务形式的常驻
> `publish`，代价是 CPU 一直占着。

验证命令：

```sh
ffprobe -rtsp_transport tcp rtsp://<IP>:8554/e11
ffmpeg -rtsp_transport tcp -i rtsp://<IP>:8554/e11 -frames:v 1 out.jpg
```

---

## 画质：这是这套方案的短板

**彩色噪点偏重、暗部压死**，根源是这条链路**不经过 ISP**：

```
GC2083 → rkcif → develop（简易 Bayer→RGB，无降噪）→ ffmpeg 缩 540p → x264
                      ↑ 没有降噪、没有自动曝光，但 **有自动白平衡**
```

### 白平衡是自动的（灰世界 AWB）

白平衡实现就在 `live.c`（实际部署的那个 `develop`）里，**无可调参数，每帧重算**：

```c
gain[] = { G/R, 1, G/B }        // 灰世界，上限 3 倍
调色曲线 = 263*sqrt(v/(1+v))    // Reinhard，高光压得住
黑电平 = 65
```

**实时值直接在 stderr 看得到**：

```
median=401 clipped=4.02% R=1.43 B=2.04
         ↑ 画面中值      ↑ 过曝率   ↑ AWB 增益
```

这三个数就是最实用的调试依据：

| 观察 | 含义 | 怎么办 |
|---|---|---|
| `median` 近 65 | 画面全黑（镜头被挡 / 对着暗处） | 先查镜头，不是参数问题 |
| `median` 偏小（<150） | 暗光欠曝 | 加光，或 `gain`/`exposure` 上调 |
| `clipped` 偏高（>5%） | 过曝 | 降低 `exposure` |
| `R`/`B` 接近 3 | AWB 已经顶到上限，仍有偏色 | 改源码放宽上限或调曲线 |

实测两台机器对比（配置完全一致）：

```
亮房间：median=401 clipped=4.02% R=1.43 B=2.04
暗位置：median=64  clipped=0.00% R=2.49 B=1.51   ← 画面几乎全黑
```

**config 一模一样但 median 差 6 倍，说明是镜头对着的东西不同**，
不是参数没生效。这也能快速判断“画面黑”到底是配置还是环境问题。

### 曝光/增益是固定的

`gain` / `exposure` 是固定模块参数（服务设 `gain=2 exposure=675`），
可以运行时调，但要自己权衡：

```sh
echo 1 > /sys/module/e11gc/parameters/gain       # 1/2/4/8
echo 12000 > /sys/module/e11gc/parameters/exposure
sudo sh 04-tune-gain-exposure.sh                 # 自动跑一组对比图
```

实测结论：

| 参数 | 效果 |
|---|---|
| `gain=1` | 噪点最干净，但暗部几乎全黑 |
| `gain=2` | 默认，平衡但暗光仍有明显噪点 |
| `gain=4`、`8` | 够亮，但彩色噪点被放大得很厉害 |

另外发现 **`gain=1` 时把 `exposure` 从 4000 拉到 30000 几乎没变化**
（输出文件都在 542 KB 左右），曝光参数在低增益下像被夹住了——驱动层限制。

**实用建议**：这个房间如果能开灯，画质会好非常多。当监控看够用，别期待照片级。

---

## 还原

```sh
sudo sh /root/restore45-cam.sh && sudo reboot
```

只切 boot 选择（`fnEnv.txt`），**不动 `/boot/dtb` 里的文件**，所以可以反复来回切：

```sh
# 想再启用摄像头，改回去就行
sed -i 's|^fdtfile=.*|fdtfile=rockchip/rk3566-e11-io57.dtb|' /boot/fnEnv.txt
```

---

## 踩过的坑（复现时会遇到）

1. **重启命令别用 `sudo sh -c '...nohup...reboot...'` 的嵌套引号**——
   在 Windows PowerShell 里会被吃掉，命令根本没执行，白等半天。
   写个 `.sh` 传上去跑最稳。
2. **`.ko` 和内核强绑定**。目标机内核不是 `6.18.18.c1202-trim` 就得重新编，
   脚本第 0 步会警告。
3. **改 `local.yml` 别忘了 `rtspAddress`**。默认只听 `127.0.0.1`，
   外部 EasyNVR 会连不上，而且现象很像"防火墙挡了"。
4. **`e11-camera jpg` 在 RTSP 运行时会报 `Device or resource busy`**——
   正常，mediamtx 占着 `/dev/video0`。抓单帧前 `systemctl stop e11-rtsp`。
