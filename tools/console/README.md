# tools/console —— 串口桥客户端与按键采样工具

操作机（Windows/Linux）侧使用，配合现场已有的 **BridgeServer 串口桥**（把设备 `ttyS2` 桥接到 TCP，默认端口 5000）使用。仓库内不保存任何设备地址或口令；通过参数或环境变量传入。

| 文件 | 用途 |
|---|---|
| `serial_bridge_console.py` | 交互式 / 单次发送 / 只读监听串口；支持 `--send`、`--send-hex`、`--listen`、`--log`、`--hex`、`--timestamp` |
| `e11_serial.py` | 面向设备 Linux shell 的快捷操作：`cmd`（发一行命令并收输出）、`put`（raw 上传，~100 KiB/s，校验 sha256）、`get`（base64 回传，校验 sha256） |
| `keyraw.py` | 在设备上运行：采样 SARADC `in_voltage0_raw` 与 `adc-keys` EV_KEY 事件到 `/tmp/keyraw.log`（30 分钟），用于标定 U-Boot/内核按键阈值 |

快速用法：

```bash
export E11_BRIDGE_HOST=<串口桥IP>          # 或每次 --host
export E11_SUDO_PASS=<设备sudo口令>        # 可选；不设则用无口令 sudo

python tools/console/serial_bridge_console.py --host "$E11_BRIDGE_HOST" --listen --log boot.log
python tools/console/e11_serial.py cmd "uptime; uname -r"
python tools/console/e11_serial.py put tools/console/keyraw.py /tmp/keyraw.py
python tools/console/e11_serial.py get /var/log/boot.log boot.log
```

注意：

- Git Bash 下把 `/tmp/...` 这类路径传给 Windows Python 时加 `MSYS_NO_PATHCONV=1`，或直接写 `D:/...`。
- 串口 raw 上传只适合小文件（数 MiB 内）；实测 33.5 MiB 会超时并把桥卡到不再转发输出，大文件请改走 SSH/SFTP（见 `docs/16-工具使用手册.md` §1、§2）。
- 只输入输出内容、不采集设备上未经授权的数据。

完整说明见 [`docs/16-工具使用手册.md`](../../docs/16-工具使用手册.md)。
