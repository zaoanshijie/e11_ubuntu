# 驱动源码（出树模块）

本目录归档旧 E11 项目在 fnOS `6.18.18.c1202-trim` 上实测通过的专有驱动源码，供主线 `6.18.70` 下重编/适配使用。
**注意**：版本号从 6.18.18 变为 6.18.70 后 vermagic 不匹配，旧 `.ko` 不可复用，必须用本工程编出的内核树重编。

| 目录 | 文件 | 作用 | 主线 6.18.70 状态 |
|---|---|---|---|
| `panel/` | `e11_panel.c`、`e11_backlight.c` | 720×1280 MIPI DSI 面板（375 B 初始化序列、delayed attach）+ PWM 背光（时钟/IOMUX/PWM4） | ⚠️ 需适配主线 DSI bridge 模型（见 `docs/04-工程移植指南.md` §5.2） |
| `audio/` | `acm8623.c` | ACM8623 I2S Class-D 功放 ASoC codec 驱动（自写） | 待重编上机 |
| `camera/` | `e11gc.c`、`rkcif-*.c/h`、`dw-mipi-csi2rx.c`、`camclock.c`、`vipower.c`、`grab.h`、`*.dtsi` | GC2083 摄像头 sensor / RKCIF / MIPI CSI-2 RX / 时钟与电源 | 仅参考：主线已内置 rkcif 与 dw-mipi-csi2rx，需按主线 V4L2 模型重构（§5.4） |
| `wifi/` | 仅 `README.md` | RTL8822ES 官方 88x2es 驱动获取与 6.18 补丁清单 | 源码不随仓库分发；按文档外部获取（§5.1） |
| `npu/` | `rknpu/`（rknpu 0.9.8 树外模块）、`rknn/`（`librknnrt 2.5.0`、`rknn_api.h`、`rknn_bench.c`） | RK3566 NPU 驱动与用户态推理运行时 | ✅ **已接入正式构建**：`build-kernel.sh` 编译 `rknpu.ko` 并装入 `extra/`，`build-rootfs.sh` 安装运行库与 `rknn_bench`；构建机编译通过、**待实机验证**（见 `docs/13-NPU移植实施.md`） |

编译前提：已有本工程编出的内核源码树（`out/e11-kernel-*.tar.zst` 不含完整源码，需要保留 `KERNEL_SRC` 或重新解压上游源码），并安装 `gcc-aarch64-linux-gnu`。

```bash
KSRC=/path/to/linux-6.18.y
make -C "$KSRC" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- M=$PWD/panel modules
make -C "$KSRC" ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- M=$PWD/audio modules
```

> 除 `npu/` 已在 `build-kernel.sh` / `build-rootfs.sh` 中自动编译/安装外，面板/音频/摄像头/88x2es 尚未接入正式构建；待实机基础系统稳定后，再把通过验证的模块接入构建与 systemd 服务。`npu/rknpu/` 用 `MO=` 输出到 `.work/`，不会在仓库内留下 `.o/.ko`。
