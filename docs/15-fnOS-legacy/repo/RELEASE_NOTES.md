AIUniBOX-E11（RK3566 / 2GB / 32GB eMMC）刷飞牛 fnOS 的镜像。

## 文件

| 文件 | 大小 | 用途 | SHA256 |
|---|---|---|---|
| `fnos_from_32mb_e11p16.img.gz` | 1.82 GB | ⭐ **全新机器装系统**（原版 fnOS + p16 boot） | `f356fd485eac41b31638426df677ea45cdb8fb62ed698f4c8d96a6c8ad0563db` |
| `boot_part_e11p16.img` | 380 MB | 已有 fnOS 的机器换 boot（内屏+音频+按键 DTB） | `1f79473bc8abc6f7d904ba78115fdd179fffad0b491b290d11f783d157d74263` |
| `boot_part_e11p15.img` | 380 MB | 只要内屏（无音频/按键 DTB 节点） | `03ee5fdf53c12e25d677a526b21a819251c4c2d97bef27bd03604df9bf2c078d` |
| `boot_part_e11p5.img` | 380 MB | 救砖底板（无面板节点，HDMI 一定正常） | `9142fa683ab43be3e785241fb63c5c700c383a01de04c8de81113819c89cf98d` |
| `fnos_gpt_0_33_p16.bin` | 17 KB | GPT（整盘重装时写 `0x0`） | `0188ebc1a1679263228d1ca1258ab58602b18b90f566f67e023075195ab5ac52` |

## 场景 A：全新机器 / 整盘重装

先解压：`gunzip fnos_from_32mb_e11p16.img.gz` → 3.59 GB

RKDevTool，**三行全勾**，每行勾「强制按地址写」：

| 存储 | 地址 | 文件 |
|---|---|---|
| EMMC | `0x00000000` | `fnos_gpt_0_33_p16.bin` |
| EMMC | `0x00000040` | 仓库 `images/cx3566z_boot_0x40_to_32mb.bin` |
| EMMC | `0x00010000` | `fnos_from_32mb_e11p16.img` |

进 Loader：断电 → 按住「电源 + 音量+」→ 插 Type-C → 插 12V → 5 秒松手。

> 装完开机就是飞牛系统，DTB 里音频/音量键节点已经在了。
> **不含任何用户数据**，主机名 / WiFi / 账号都是首次开机你自己设。
>
> ⚠️ 装完是**旧分区布局**（p2 占满整盘，25G 是 btrfs slack）。
> 想要存储空间给应用/Docker，按
> [`docs/01-刷机与系统/存储空间与eMMC分区.md`](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/blob/master/docs/01-%E5%88%B7%E6%9C%BA%E4%B8%8E%E7%B3%BB%E7%BB%9F/%E5%AD%98%E5%82%A8%E7%A9%BA%E9%97%B4%E4%B8%8EeMMC%E5%88%86%E5%8C%BA.md) 缩分区。

## 场景 B：已有 fnOS，只换 boot

**只勾这一行**：

| 存储 | 地址 | 文件 |
|---|---|---|
| EMMC | `0x00010000` | `boot_part_e11p16.img` |

## 场景 C：砖了 / 黑屏

刷 `boot_part_e11p5.img`（无面板节点，HDMI 一定正常），起来后再刷回 p16。

## 装完还要做的

boot 镜像只管 **DTB / 内核 / fnEnv**，驱动模块和 systemd 服务在 rootfs 里：

```sh
# 内屏（⚠️ 必须 --no-boot，否则会覆盖 DTB）
tar xzf patches/e11-panel-patch.tar.gz && cd e11-panel-patch
sudo ./install.sh --no-boot && sudo reboot

# WiFi
tar xzf patches/e11-wifi-patch.tar.gz && cd e11-wifi-patch
sudo ./install.sh

# 音频 + 音量键（要在 DTB 生效之后装）
tar xzf patches/e11-audio-patch.tar.gz && cd e11-audio-patch
sudo ./install.sh && sudo ./verify.sh
```

## 注意

- 镜像内核是 `6.18.18.c1202-trim`。飞牛升级内核后刷它会把内核也带回去。
- 实测飞牛 1.2.1202 在这台机器上**在线更新会起不来**，重刷 boot 更省事。

---

完整说明：https://github.com/yuanyiHY/AIUniBOX-E11-fnos

**摄像头已点亮（2026-12-13）：GC2083 → rkcif → RTSP，1080p RAW10 30fps。
详见 [CAMERA.md](https://github.com/yuanyiHY/AIUniBOX-E11-fnos/blob/master/CAMERA.md)**
