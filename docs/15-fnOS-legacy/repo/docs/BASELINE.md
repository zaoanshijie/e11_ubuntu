# E11 硬件基线与验收

适用于已经能启动 fnOS 的 E11 样机。首次接手先运行下面的只读检查，输出只留在自己的设备上。服务不存在时先查对应模块的安装情况。

```bash
uname -m
uname -r
grep -E '^(kernelfile|fdtfile|usbstoragequirks)=' /boot/fnEnv.txt
lsusb -t
cat /proc/asound/cards
systemctl is-active e11-gc2083 e11-rtsp e11-onvif e11-io e11-power e11-volkeys e11-snap e11panel-runtime
systemctl show -p User -p MainPID e11panel-runtime
sha256sum /vol1/@appcenter/e11panel/server/panel.py
```

## 启动和存储

样机为 aarch64。下列内容仅用于比对，文件名取决于实际安装情况。不要把样机启动配置整份写入其他机器。

```ini
kernelfile=vmlinuz-6.18.18.c1202-trim
fdtfile=rockchip/rk3566-e11-usb3-57.dtb
usbstoragequirks=0bda:9220:u
```

- 当前组合 DTB 的 SHA-256 为 `ba45a9b0a4a487e06dbf7483a9a1390ffddb4ed02ed4ba0b1a3221724ade11e8`。单独的 Type-C 设备树属于历史阶段，切回会丢失后续改动。
- Type-C 走 `fcc00000.usb`，USB 2.0 Host，U 盘已验证。HUSB311 中断 GPIO0.21，VBUS GPIO4.21 由 TCPM 管理。保留独立供电，不强制拉高该路 VBUS。鼠标键盘仍需单独验证。
- 蓝色 USB-A 走 `fd000000.usb`。仅 Realtek `0bda:9220` 采用 usb-storage，`lsusb -t` 应同时看到 5000M。查容量和挂载，再查内核日志。两轮自动重启通过只证明该样本表现。三星 M3 自检失败且曾整盘掉线，电脑能识别仍不足以确定故障原因。详见 [USB 复现与回滚](../E11-fnOS-USB3.0硬盘兼容与自动重启复现指南.md)。
- 更换内核前需为目标版本验证 e11_panel、e11_backlight、acm8623、e11gc、dw-mipi-csi2rx 和 rockchip-cif。软件包状态不能证明引导镜像和模块齐全，以实际启动文件、模块及 `uname -r` 为准。

## 摄像头、实体键和面板

| 项目 | 如何检查 | 预期与边界 |
| --- | --- | --- |
| GC2083 | 先查摄像头服务，再在面板拍照，检查选定目录的新文件 | CIF 输入为 1080p30 RAW，输出分辨率按具体功能判断 |
| EasyNVR | 在同机网络命名空间核对 `rtsp://127.0.0.1:8554/e11` 和 ONVIF 端口 18089 | RTSP 为 960×540、15 fps、H.264、无声。用 ONVIF 通道测水平转动和停止，旧 PULL 可作拉流备用。容器内回环地址指向容器本身 |
| 接听键 | 选择可写目录，按一次再检查新照片 | 拍照。若仍切换静音，检查按键服务版本 |
| 电源键 | 先检查 e11-power 服务和按键日志 | 单击不关机，3 秒内两次短按会请求正常关机。仅在可以停机且有现场恢复手段时实测 |
| 面板 1.2.0 | 从 fnOS 桌面打开，原生选择音乐和保存目录，先试听再关窗口 | 机身继续播放，网页监听结束。重新打开面板停止播放 |
| 麦克风 | 录制一段有说话声的 MP4，回放并核实音轨 | 默认 AAC 单声道。若有 ffprobe 可用下面命令核对，仍需听辨是否有声 |

```bash
ffprobe -v error -select_streams a -show_entries stream=codec_name,channels -of default=nw=1 "测试录像.mp4"
```

### 同一台 NAS 上的 EasyNVR

在设备管理中手动添加 ONVIF 设备，名称可填「E11 水平云台」。地址填 `127.0.0.1`，端口填 `18089`，使用 HTTP，设备服务路径为 `/onvif/device_service`。本机适配器未启用认证，账号密码留空。媒体传输选 TCP，保存后在视频调阅里选择新设备下的 E11 子通道。用左右箭头单步测试，间隔至少一秒。原 PULL 不会响应云台命令。只需要预览时，PULL 指向 `rtsp://127.0.0.1:8554/e11`。不要将两个回环端口直接暴露到局域网。

若应用中心显示已启动但没有网页监听，先看实际进程、日志和端口。在系统迁移过的设备上，还应核对应用配置声明的运行账号、应用目录的数字属主及 ACL。用该账号检查其配置库和日志能否写入。确认失配时，先备份应用目录、数字属主、ACL 和数据库，停止应用后仅修正有问题的应用目录，再通过应用中心启动。不要跨机器套用 UID 或递归修改整个存储卷。

完成这些检查后再接入[小飞](DEPLOY.md)。尚缺的完整复现材料包括从原厂系统到当前基线的构建链、各板级模块源码与安装顺序、面板构建及卸载验证。请在复现反馈中说明板型、版本、测试步骤和现象，删去机器地址、磁盘标识、媒体及访问凭据。
