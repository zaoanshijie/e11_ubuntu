# RKNN 用户态运行时与测试工具

供 `librknnrt` 2.5.0 在 E11 Ubuntu rootfs 中运行的最小集合：

| 文件 | 仓库内路径 | rootfs 安装路径 | 说明 |
|---|---|---|---|
| `librknnrt-2.5.0-aarch64.so` | `drivers/npu/rknn/` | `/usr/lib/librknnrt.so` | Rockchip 预编译 RKNN 运行时（aarch64，8,189,368 B，sha256 `4b6cc575bedf8952b13db4b1190fa3b3d2ac213f00be774ff6ccd19d651970c0`，SONAME `librknnrt.so`） |
| `include/rknn_api.h` | `drivers/npu/rknn/include/` | `/usr/include/rknn_api.h` | RKNN C API 头（来自 `airockchip/rknn-toolkit2` `rknpu2/runtime/Linux/librknn_api/include/`，master 分支，2026-12-29 拉取） |
| `rknn_bench.c` | `drivers/npu/rknn/` | `/usr/local/bin/rknn_bench`（交叉编译） | 最小推理冒烟：加载 `.rknn`、查询输入输出、warm-up + N 次 `rknn_run`，打印 `librknnrt`/driver 版本与每帧耗时 |

## 来源与许可

- `librknnrt-2.5.0-aarch64.so`：取自 `asovetov/rk3566-rknpu-mainline` 仓库 `artifacts/librknnrt-2.5.0-aarch64.so`（commit `0673621`），原始来源为 Rockchip RKNN Toolkit2 的 Linux aarch64 runtime。Rockchip 预编译二进制，版权归 Rockchip Electronics Co., Ltd.；本仓库仅原样附带以便离线构建，未修改。
- `rknn_api.h`：`https://github.com/airockchip/rknn-toolkit2`（`master`，`rknpu2/runtime/Linux/librknn_api/include/rknn_api.h`，36,524 B），版权头为 Rockchip Electronics Co., Ltd.，未修改。
- `rknn_bench.c`：`asovetov/rk3566-rknpu-mainline` `scripts/rknn_bench.c`（MIT，Copyright (c) 2026 Anton Sovetov），仅添加来源头注释。

> 若公开仓库/Release 需要避免再分发 Rockchip 预编译二进制，删除 `librknnrt-2.5.0-aarch64.so` 并调整 `scripts/build-rootfs.sh`（会因 SHA256/缺失检查失败）即可；其余源码与补丁不受影响。详见 `THIRD-PARTY-NOTICES.md`。

## 使用（设备上）

```bash
# 将一个 .rknn 模型拷到设备后（模型不入库，用户自备/自行转换）：
rknn_bench /path/to/model.rknn 30
# 预期（配合 rknpu 0.9.8）：
#   librknnrt: 2.5.0 / driver: 0.9.8
#   输出张量形状、iters / per-frame / fps
```

交叉编译命令（`scripts/build-rootfs.sh` 自动执行）：

```bash
aarch64-linux-gnu-gcc -O2 -Wall -Wextra -I drivers/npu/rknn/include \
    drivers/npu/rknn/rknn_bench.c \
    -L drivers/npu/rknn -l:librknnrt-2.5.0-aarch64.so \
    -o rknn_bench
```
