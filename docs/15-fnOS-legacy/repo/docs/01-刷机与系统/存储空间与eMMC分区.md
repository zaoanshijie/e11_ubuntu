# E11 存储空间与 eMMC 分区

> 完成时间：2026-12-11（试验机 <E11-LAB-IP>）
> 目标：系统分区 10 GiB，剩下约 18.7 GiB 留给 fnOS 建存储空间装应用和 Docker

---

## 一、结论速览

| 项 | 值 |
|---|---|
| 整盘 | mmcblk0，29880 MiB（29.18 GiB，标称 32GB） |
| p1 | 32 → 412 MiB，380 MiB，ext4 `/boot`（**未改动**） |
| p2 | 428 → 10732 MiB，**10304 MiB**，btrfs `/` |
| btrfs 文件系统 | **10.00 GiB**（用 2.5G，剩 7.2G） |
| p3 | 10733 → 29879 MiB，**19146 MiB**，fnOS 建的卷 |
| 卷 | `/vol1`，18.68 GiB，btrfs（用 83M） |
| Docker | ✅ **active**，28.2.2 / overlay2，`data-root=/vol1/docker` |
| 已装应用 | ✅ 相册 `trim.photos` 0.9.14、影视 `trim.media` 0.9.9，均 running |

---

## 二、为什么要动分区

### 原始状态

fnOS 装机时把 p2 建成了 **28.46 GiB**，但里面的 btrfs 只建了 **3.19 GiB**：

```
Device size:         3.19GiB     ← btrfs 实际大小
Device allocated:    3.16GiB
Device unallocated:  37.00MiB
Device slack:       25.26GiB     ← 分区里 btrfs 不知道的空间
Used:                2.18GiB
Free (estimated):    700.30MiB   ← 根分区只剩 700M，77% 已用
```

fnOS 装不了应用、Docker 起不来，就是因为根分区快满了。

### 关键认知：slack ≠ 未分区空间

第一反应是 `btrfs filesystem resize max /` 把 25G 拿回来——**这条命令本身完全正确且零风险**（在线增长，只改超级块里的 device size）。

但做完之后才发现方向错了：

```
fnOS 的存储空间 = LVM(trim_<uuid>) + PostgreSQL mount 表一行 → 挂到 /volN
                ↑
                要的是「未分区空间」，不是 btrfs slack
```

官方安装文档也写明了：

> 系统盘除系统分区以外的空间，可用于创建存储空间安装应用和存储文件
> （但不能组阵列 RAID 或扩容）

所以 `resize max` 虽然安全，但把 fnOS 建卷要的空间吃进了 btrfs——**整盘只剩尾部 312 MiB 未分区**。

`mount` 表当时是 **0 行**（一个卷都没有），`appcenter-cli default-volume` 返回 `0`，
`/usr/local/apps/@*` 全是空目录，`docker.service` 卡在
`dockermgr --prepare-docker-config`（准备存储空间那步）。

**结论：必须缩小 p2，把空间吐出来还给 fnOS。**

---

## 三、执行过程

### 最终方案

```
p2 分区  428 MiB → 10732 MiB   （10304 MiB = 10.06 GiB）
btrfs    缩到 10 GiB            （留 64 MiB 余量，不贴边）
未分区   10732 → 29880 MiB      （19148 MiB ≈ 18.7 GiB）
```

**顺序很重要：先缩 btrfs，再缩分区，最后重启。** 反过来做会丢数据。

### 步骤 1：缩小 btrfs（在线）

```sh
btrfs scrub start -Bd /          # 先查一致性 → no errors found
btrfs filesystem resize 10G /    # 28.46GiB → 10.00GiB
```

btrfs 在线缩小会自己校验用量够不够，不够就拒绝执行。实际用量 2.17 GiB，目标 10 GiB，绰绰有余。

### 步骤 2：缩小分区

**parted 缩不动**——分区在用时它弹确认提示，`-s` 脚本模式和 `echo Yes` 管道都不吃：

```
Warning: Partition /dev/mmcblk0p2 is being used. Are you sure you want to continue?
退出码: 0        ← 什么都没做就返回 0
```

改用 `sfdisk`：

```sh
sfdisk -d /dev/mmcblk0 > /tmp/gpt_orig.txt      # 导出
# 改 p2 的 size（用 python，见下面的坑）
sfdisk --no-reread --force /dev/mmcblk0 < /tmp/gpt_new.txt
```

### 步骤 3：重启验证

内核在 p2 挂载时不会重读分区表（`Re-reading the partition table failed: Device or resource busy`），
**必须重启才生效**。重启后确认：

```
内核眼里 p2: 10304 MiB
Device size:  10.00GiB
Device slack: 64.00MiB      ← 正好是留的余量
uptime: up 1 min，ssh / e11-audio / e11-volkeys 全 active
Web 界面 HTTP 200（trim_nginx.service）
dmesg 无分区/文件系统报错
```

---

## 四、踩过的坑

### 1. `btrfs filesystem resize max` 是陷阱

它安全、立刻见效、零风险——所以很容易以为「问题解决了」。
但它把 fnOS 建存储空间需要的**未分区空间**变成了 btrfs slack，
fnOS 界面里看不到可用空间，卷还是建不出来。

**教训：动手前先搞清楚上层系统要的是什么形态的空间。**

### 2. parted 的确认提示不吃管道

`parted -s`（脚本模式）和 `echo Yes | parted` 都绕不过
`Partition is being used. Are you sure you want to continue?`，
它直接返回 0 但什么都不做。

**必须用 `sfdisk --no-reread --force`。**

### 3. sfdisk 输出是空格对齐的

```
/dev/mmcblk0p2 : start=      876544, size=    59678720, type=...
                                ^^^^^^         ^^^^^^
```

第一版用 `sed "s|...start=${P2_START}, size=${ORIG_SIZE}|...|"` 没匹配上，
脚本自己的复核步骤（`grep -qE "start=\s*...size=\s*..."`）发现后中止了，
**没写坏分区表**。

改成 Python 正则，容忍空白：

```python
pat = re.compile(r'(start=\s*' + re.escape(start) + r',\s*size=\s*)' + re.escape(orig))
if len(pat.findall(txt)) != 1:
    sys.exit(1)     # 必须恰好匹配一处，否则中止
```

### 4. 写入前必须复核的四项

脚本在 `sfdisk` 写入前逐条检查，任何一条不过就中止：

```
✓ p2 size = 21102592
✓ p1 未被改动（start=65536, size=778240）
✓ p2 type GUID 保留（0FC63DAF-8483-4772-8E79-3D69D8477DE4）
✓ p2 PARTUUID 保留（40DA4F94-BAA7-EF43-8A77-E701E5EFDE2F）
```

写完再复核一次分区大小 ≥ btrfs 大小，否则立刻还原。

---

## 五、fnOS 的存储空间机制

查清楚的部分：

| 要素 | 值 |
|---|---|
| 卷的形态 | LVM 逻辑卷，卷组名 `trim_<uuid>`，逻辑卷名 `0` |
| 设备路径 | `/dev/mapper/trim_<uuid>-0` |
| 注册方式 | PostgreSQL `trim` 库 `mount` 表一行 |
| 挂载点 | `/vol00` / `/vol01` / `/vol02` …（`/vol%u`） |
| 配置文件 | `/etc/mountmgr/mount_info.json`（当前**不存在**） |
| 相关服务 | `filestor_service`（有 `list_avail_vol` / `is_vol_path`） |
| CLI | 只有 `appcenter-cli default-volume`（设默认卷），**建卷只能在 Web 界面** |

`mount` 表结构：

```
id                integer      主键
uuid              varchar(128) 主键，对应 LVM 卷组名 trim_<uuid>
comment           varchar(128)
sync_speed_min    integer      默认 -1
sync_speed_max    integer      默认 -1
stripe_cache_size integer      默认 -1
warn_frsize       integer      默认 10
grow              varchar(128)
state             integer      默认 0
pool_type         integer      默认 0
```

**当前 0 行。** 建卷后应该会多一行。

---

## 六、建卷结果（2026-12-12 已完成）

用户在 Web 界面建了卷（Basic 模式），实际结构比预期多一层：

```
p3  19146 MiB（带 raid 标志）
 └─ /dev/md0                              mdadm（Basic 单盘也包了一层）
     └─ VG  trim_f8675e44_5793_42d6_915c_9479f2c43832
         └─ LV  0                         18.68 GiB
             └─ /vol1                     btrfs，19G 用 83M
```

### mount 表

```
id | uuid                                        | comment | state | pool_type
 1 | trim_f8675e44_5793_42d6_915c_9479f2c43832-0 |         |     0 |         0
```

`appcenter-cli default-volume` 返回 `0` —— 这是**索引**（第一个卷），不是「无卷」，正常。

### /vol1 上的目录

| 目录 | 占用 | 说明 |
|---|---|---|
| `@appmeta` | 79M | 应用元数据 |
| `docker` | 2.0M | Docker data-root |
| `thumb` | 1.2M | 缩略图缓存 |
| `mediasrv.transcode` | 320K | 影视转码临时 |
| `1000` | 192K | 用户存储目录（uid 1000 = admin） |
| `appcenter-downloads` | 64K | 应用中心下载包 |
| `lost+found` | 64K | — |

### Docker 自动配好了

`/etc/docker/daemon.json`（fnOS 生成，不用手改）：

```json
{
  "data-root": "/vol1/docker",
  "live-restore": true,
  "log-driver": "json-file",
  "log-opts": { "max-file": "5", "max-size": "100m" },
  "registry-mirrors": ["https://docker.fnnas.com", "https://registry.hub.docker.com"]
}
```

日志限制 `100m × 5` 很关键——不然容器日志能把卷写满。镜像源 `docker.fnnas.com` 是飞牛自带的国内源。

### 已装应用

```
trim.photos  相册  0.9.14  running
trim.media   影视  0.9.9   running
```

`/usr/local/apps/@apphome` 和 `@appdata` 里各多了这两个目录。

### 内存才是真瓶颈

```
Mem:   1.9Gi 总  |  1.0Gi 已用  |  906Mi 可用
Swap:  984Mi（zram）|  75Mi 已用
```

磁盘 19G 很宽裕，但 **2GB 内存开不了几个容器**。建议：

- 每个容器都加 `--memory` 限制，别让 zram 一直被压
- zram 换页多了整机都会卡（eMMC + 2GB 内存的机器尤其明显）
- 应用中心里装应用时留意内存占用，必要时只开一两个

### 遗留

`/vol00` 是装机时留下的空目录，没挂载，不用管。

---

## 七、下一步

✅ 建存储空间 —— 已完成
✅ Docker 起来 —— 已完成
⏳ **在线更新 fnOS** —— 更新后必须验证下面这些没被冲掉（见「在线更新后的验证」）

---

## 八、在线更新后的验证

⚠️ **fnOS 在线更新有冲掉改动的风险**，尤其是 out-of-tree 内核模块
（内核版本一变 vermagic 就不匹配，模块直接加载失败）。

### 验证脚本

已放在设备上（`/tmp` 重启会清空，所以放 `/root`）：

```sh
sudo sh /root/e11-verify/verify_after_update.sh
```

三个补丁包也传上去了，`/root/e11-patches/`：
`e11-audio-patch.tar.gz` / `e11-wifi-patch.tar.gz` / `e11-panel-patch.tar.gz`

### 检查项（按被冲掉的概率排序）

| 项 | 风险 | 掉了怎么办 |
|---|---|---|
| `acm8623.ko`（音频） | **高** | `e11-audio-patch/install.sh`（内核变了要先 `src/build_on_device.sh` 重编） |
| `88x2es.ko`（WiFi） | **高** | `e11-wifi-patch/install.sh` |
| `e11_panel.ko` / `e11_backlight.ko` | **高** | `e11-panel-patch/install.sh` |
| DTB（p15+音频+按键+关spdif） | 中 | `dtb_merge_audio.py` → `dtb_merge_keys.py` → `dtb_merge_nospdif.py` 重新生成并刷 `/boot` |
| `e11-volkeys.service` | 低 | `e11-audio-patch/install.sh` |
| 分区布局 p2/p3 | 低 | `shrink_sfdisk.sh` |
| `/vol1` 卷 | 低 | Web 界面重新建 |

### 关键判据

| 现象 | 含义 |
|---|---|
| 内核版本 ≠ `6.18.18.c1202-trim` | **所有 out-of-tree 模块都要重编** |
| DTB md5 ≠ `b38f0bfa1e65a6c30e57cb385de3e574` | DTB 被重写 |
| `dmesg \| grep 'already requested by fe460000.spdif'` | spdif 又抢 gpio1-4，声卡会退化成 SPDIF |
| `dmesg \| grep 'supply vref not found'` | saradc 的 vref-supply 丢了，按键会失效 |
| `dmesg \| grep 'nobody cared'` | USB-C 的 compatible 被改回去，IRQ 风暴回来了 |
| `dmesg \| grep 'version magic'` | 模块 vermagic 不匹配 |

### 更新前基线（.57，2026-12-12）

```
通过 24 项，失败 8 项
```

**8 项失败全部是 WiFi 和内屏**——.57 中途重刷过系统，WiFi 驱动被冲掉；
内屏补丁本来就只装在正式机 .45。**这不是更新冲掉的，是 .57 的既有状态。**

### ⚠️ 2026-12-12 实测：在线更新会开不了机

用户尝试在线更新到 fnOS 1.2.1202，**系统起不来**，只能重刷 `boot_part_e11p15.img`。

重刷只写 boot 分区（`0x10000`），所以 rootfs 完好：

| 项 | 状态 |
|---|---|
| 内核 `6.18.18.c1202-trim` | ✅ 没变，out-of-tree 模块不用重编 |
| `acm8623.ko` | ✅ 还在 |
| `e11-volkeys` 服务 | ✅ 还在 |
| 分区 p2/p3、btrfs 10G | ✅ 还在 |
| `/vol1` 卷、Docker、相册/影视 | ✅ 全在 |
| **DTB** | ❌ **被刷回 p15 原版**（md5 `973aa30b…`，58368 B） |

**只有 DTB 丢了**——`/sound`、`/adc-keys`、`/acm8623@0c` 三个节点全没，
spdif 变回 `okay`（会抢 gpio1-4）。

### 恢复过程（四步，漏一步就白干）

```sh
py -3.13 dtb_enable_i2c.py  rk3566-box-demo-e11p15.dtb  s1.dtb  /i2c@fe5c0000
py -3.13 dtb_merge_audio.py   s1.dtb  s2.dtb
py -3.13 dtb_merge_keys.py    s2.dtb  s3.dtb
py -3.13 dtb_merge_nospdif.py s3.dtb  s4_final.dtb
```

⚠️ **第一步 `dtb_enable_i2c.py` 极易漏**。p15 原版里 `/i2c@fe5c0000`（I2C3）
是 `disabled`，而 ACM8623 就挂在这条总线上。`dtb_merge_audio.py` 只加
`acm8623@0c` 子节点，**不会启用父总线**，自检也不查这一项——
所以会生成一个「自检全过但装上没声」的 DTB。

对比表（恢复时必须逐行核对）：

| 节点 | p15 原版 | 旧 keys2 | 新 s4_final |
|---|---|---|---|
| `/i2c@fe5c0000` | `disabled` | okay | **okay** ✓ |
| `/i2c@fe5c0000/acm8623@0c` | 不存在 | okay | okay ✓ |
| `/sound` | 不存在 | okay | okay ✓ |
| `/adc-keys` | 不存在 | okay | okay ✓ |
| `/saradc@fe720000` | `disabled` | okay | okay ✓ |
| `/spdif@fe460000` | okay | `disabled` | `disabled` ✓ |

### 装内屏补丁必须用 `--no-boot`

⚠️ `e11-panel-patch/install.sh` 默认会覆盖 DTB：

```sh
cp "$HERE/boot/rk3566-box-demo-e11p15.dtb" "$DTB_DST"   # 把音频+按键节点冲掉
```

必须加 `--no-boot`：

```sh
cd e11-panel-patch && sudo ./install.sh --no-boot
```

因为我们的 DTB 本来就是从 p15 建的（面板节点已在里面），
`fnEnv.txt` 的 `fbcon=rotate:3` 也是 p15 自带的，boot 侧根本不用动。

### 恢复后（2026-12-12）

```
通过 35 项，失败 0 项
```

比更新前的 24/8 还多——**WiFi 和内屏这次都装上了**：

```
✓ DSI-1 connected        屏幕亮了
✓ fbcon rotate=3         方向正确
✓ wlan0 <wlan0-mac-a>   efuse 真值
✓ rockchip,i2s1-sound    声卡
✓ Playback Volume 128    -40 dB
✓ /dev/input/event0 adc-keys
✓ /vol1 19G  |  docker active  |  相册/影视 running
```

新 DTB md5 `385d162f1bffbcf5605a5da21e3d14dd`（59396 B），
比旧 keys2（61256 B）小是因为**不含摄像头节点**——那套已判定硬件无解，去掉更干净。

### 给下次更新的建议

1. **别在线更新**。E11 上 fnOS 1.2.1202 起不来，直接重刷 p15 更省事。
2. 更新/重刷前先把 DTB 存一份：
   ```sh
   cp /boot/dtb/rockchip/rk3566-box-demo.dtb /root/e11-patches/
   ```
   这样恢复时直接 `cp` 回去，不用重新生成（也就不会漏 `dtb_enable_i2c.py`）。
3. 三个补丁包 + 验证脚本放 `/root/`，`/tmp` 重启就清空。

---

## 九、回滚

备份都在设备 `/var/backups/e11-fnos/`：

```sh
# 还原分区表（恢复到 p2 = 29140 MiB）
sfdisk --no-reread --force /dev/mmcblk0 < /var/backups/e11-fnos/gpt-sfdisk-*.txt

# 还原 btrfs 大小
btrfs filesystem resize max /

# 重启生效
reboot
```

| 备份文件 | 内容 |
|---|---|
| `gpt-sfdisk-*.txt` | sfdisk 格式的完整分区表 |
| `gpt-*.bin` | GPT 原始头尾（dd 前 1MB） |

---

## 十、给正式机 .45 也装上（2026-12-12）

.45 和 .57 差别很大，坑也不一样。

### .45 的现状

| 项 | .45 | .57 |
|---|---|---|
| `/vol1` | **USB 盘**（sda→md0 raid1→LVM→ext4，119G，已用 94G） | eMMC p3，19G |
| 根分区 | 3.2G，**已用 2.7G 剩 265M（92%）** ⚠️ | 10G，剩 6.2G |
| 原 DTB | **摄像头版**（md5 `5dee1b0c…`，60192 B） | p15 → s4_final |
| 摄像头节点 | 全在 + 4 个 .ko，但 `/dev/video*` 是空的 | 无 |
| 声卡编号 | **card 1**（HDMI 占 card 0） | card 0 |
| `alsa-utils` | ❌ **没装**（只有 libasound2 库） | ✅ |

### 换 DTB 会丢摄像头节点

p16 的 DTB 从纯 p15 建，不含摄像头节点。.45 那套
（`/i2c@fe5b0000` + `sc2336@30` + `rkisp@fdff0000` + `csi2-dphy1` + `phy@fe870000`）会被覆盖。

**但摄像头已判定硬件死结**（两台机器 I2C2 上都没设备应答），
所以没有实际功能损失。摄像头版 DTB 已备份：
`/boot/dtb/rockchip/rk3566-box-demo.dtb.bak-cam-20261212-013336`
和 `/root/e11-patches/rk3566-box-demo.dtb.cam45`。

### 不用刷机，远程换 DTB 就等价

p16 相对 p15 的**唯一区别就是那个 DTB**，所以：

```sh
cp e11p15_s4_final.dtb /boot/dtb/rockchip/rk3566-box-demo.dtb
reboot
```

效果和刷 p16 一样，不用进 Loader 模式动 RKDevTool。

### 坑 1：声卡编号不能写死 0

.45 有 HDMI 声卡占了 card 0，我们的变成 card 1：

```
0 [HDMI           ]: simple-card - HDMI
1 [rockchipi2s1sou]: simple-card - rockchip,i2s1-sound   ← ACM8623
```

`volkeys.py` 原来写死 `CARD = "0"`，会去控制 HDMI。改成按名字探测：

```python
CARD_NAME = "rockchip,i2s1-sound"

def detect_card():
    with open("/proc/asound/cards") as f:
        txt = f.read()
    for line in txt.splitlines():
        if CARD_NAME not in line:
            continue
        head = line.split("[", 1)[0].strip()
        if head.isdigit():
            return head
    return None
```

`install.sh` / `verify.sh` 里的 `amixer -c 0` / `aplay -l | grep 'card 0'` 也一起改了。

### 坑 2：.45 没装 alsa-utils

只有 `libasound2`（库），没有 `amixer` / `aplay`（命令）。表现是：

```
[volkeys] !! 读不到音量控件，amixer 有问题
```

装上就好：

```sh
apt-get install -y --no-install-recommends alsa-utils
```

`install.sh` 第 0 步现在会检查 `amixer` 在不在，不在就提示（还会问你装不装）。

### 坑 3：音频补丁要重启后再装

`install.sh` 第 0 步查的是**运行中的设备树**（`/sys/firmware/devicetree/base`），
不是磁盘上的 DTB。所以换完 DTB 必须**先重启**再装补丁——否则它看到旧 DTB，
会提示「DTB 缺 /sound、/adc-keys」然后中止。

正确顺序：

```
1. cp 新 DTB 到 /boot
2. reboot                    ← 让设备树生效
3. 装音频 / WiFi 补丁
```

### .45 装完的结果

```
✓ 内屏     DSI-1 connected, fbcon rotate=3, 无 IRQ 风暴
✓ WiFi     88x2es, wlan0 <wlan0-mac-b>
✓ 音频     card 1, Playback Volume 128 (-40 dB)
✓ 音量键   /dev/input/event0 adc-keys
✓ 数据     /vol1 94G/119G，/vol1/1000 = 87G 完好
✓ 守护进程 找到声卡 card 1 → 就绪
```

⚠️ **.45 根分区只剩 265M（92%）**，装完音频+WiFi 补丁后更紧。
它也有 25.26G 的 btrfs slack 白放着——**已做分区重划**，见下一节。

### .45 分区重划（2026-12-12 已完成）

和 .57 一模一样的流程和数字（p2 起始扇区、大小都相同）：

```
p2   428 → 10732 MiB   10304 MiB   btrfs 10.00 GiB
     10732 → 29880 MiB  19148 MiB   ≈ 18.7 GiB 未分区

df /:  3.2G/2.7G/263M (92%)  →  10G/2.7G/7.1G (28%)
```

`/vol1`（USB 119G，87G 用户数据）**完全没碰**——只操作 mmcblk0p2。

#### 坑 4：PARTUUID 不能写死

第一次跑 `shrink_45.sh` 被自己的安全检查拦下了：

```
✗ p2 PARTUUID 丢了！中止
```

原因是我把 .57 的 PARTUUID（`40DA4F94…`）写死在检查里，
而 .45 的是 `9E5B7E20-5E37-0746-A033-50646DF18551`。
脚本中止得很对——当时 btrfs 已缩到 10G，但分区没动，系统完好。

改成**和原文件对比**而不是写死值：

```sh
# p1 整行未变
P1_ORIG=$(grep 'p1 :' /tmp/gpt45_orig.txt)
P1_NEW=$(grep 'p2 :' /tmp/gpt45_new.txt)
[ "$P1_ORIG" = "$P1_NEW" ] || exit 1

# p2 除了 size 之外都相同
P2_ORIG_NOSIZE=$(grep 'p2 :' /tmp/gpt45_orig.txt | sed -E 's/size=\s*[0-9]+/size=X/')
P2_NEW_NOSIZE=$(grep 'p2 :' /tmp/gpt45_new.txt | sed -E 's/size=\s*[0-9]+/size=X/')
[ "$P2_ORIG_NOSIZE" = "$P2_NEW_NOSIZE" ] || exit 1

# 全文只有 size 一处差异
DIFF=$(diff /tmp/gpt45_orig.txt /tmp/gpt45_new.txt | grep -c '^[<>]')
[ "$DIFF" = "2" ] || exit 1
```

#### 坑 5：声卡编号每次重启都可能变

.45 上实测：

```
重启前:  0 [HDMI]  1 [rockchipi2s1-sound]
重启后:  0 [rockchipi2s1-sound]  1 [HDMI]
```

**编号顺序不稳定**——所以 `volkeys.py` 按名字探测是必须的，
写死 `CARD = "0"` 会时灵时不灵。

#### .45 现在的状态

```
✓ 内屏     DSI-1 connected, fbcon rotate=3
✓ WiFi     88x2es, wlan0 <wlan0-mac-b>
✓ 音频     card 0 (rockchip,i2s1-sound), Playback Volume 128 (-40 dB)
✓ 音量键   /dev/input/event0 adc-keys
✓ 数据     /vol1 94G/119G，/vol1/1000 = 87G 完好
✓ 应用     opencode / mali-driver / 相册 / 影视
✓ 服务     ssh / e11-audio / e11-volkeys / e11-backlight / rtl8822es / docker 全 active
✓ 根分区   10G 用 2.7G 剩 7.1G（28%）
```

回滚备份：`/var/backups/e11-fnos/gpt45-sfdisk-*.txt`

### .45 建了第二个卷（2026-12-12 已完成）

```
mount 表 2 行
  1 | trim_348f971c… → /vol1   USB 119G，94G 已用（79%）   ← 原有，用户数据
  2 | trim_d6e23ff7… → /vol2   eMMC 19G，140M 已用（1%）   ← 新建

md0: sda1 (USB)        → LVM → /vol1
md1: mmcblk0p3 (18.68G) → LVM → /vol2
```

建完 fnOS 自动做了两件事：

- **`default-volume` 变成 2** —— 新卷成了默认
- **Docker `data-root` 迁到 `/vol2/docker`** —— `daemon.json` 自动改了

`/vol2` 上的目录：`@appmeta` 137M、`docker` 2.0M、`thumb` 640K、`1000` 64K。

应用列表多了个 `trim.security`（安全中心 0.0.8，running）。

### boot 镜像不需要更新

两台机器的 boot 内容和 `boot_part_e11p16.img` 完全一致：

| 文件 | .57 | .45 | p16 |
|---|---|---|---|
| DTB | `385d162f…` | `385d162f…` | `385d162f…` |
| fnEnv.txt | `4cc89d51…` | `4cc89d51…` | `4cc89d51…` |
| vmlinuz | `6b36bcae…` | `6b36bcae…` | `6b36bcae…` |
| boot.scr | `4fca826f…` | `4fca826f…` | `4fca826f…` |
| boot 分区 | 778240 扇区 | 778240 扇区 | 398458880 B |

**分区重划改的是 GPT（地址 `0x0`），不在 boot 分区（`0x10000`）里**，
所以跟 boot 镜像无关。p16 仍然是最新成品。

### ⚠️ 但整盘镜像过时了

`成品镜像/01-整盘重装/fnos_from_32mb_e11p15.img`（3.85 GB）里面是：

- **p15 的 DTB**（无音频 / 按键 / spdif 未关）
- **旧分区布局**（p2 占满整盘，无未分区空间）

全新机器用它装完，还得手动：

```
1. dtb_enable_i2c.py → dtb_merge_audio.py → dtb_merge_keys.py → dtb_merge_nospdif.py
2. 刷 DTB + 重启
3. shrink_sfdisk.sh 缩分区 + 重启
4. Web 界面建卷
5. 装三个补丁包
```

如果以后要装第三台机器，可以从 .57 重新 dump 一个整盘镜像
（`dd if=/dev/mmcblk0` + 前 34 扇区 GPT），那样就是一步到位。
但 3.85 GB 传输比较慢，而且目前两台都跑通了，**不急**。

---

## 十一、相关脚本（`firmware/split/`）

| 脚本 | 用途 |
|---|---|
| `chk_emmc.sh` | 摸底：块设备 / 分区表 / btrfs 用量 / 挂载 |
| `chk_fnos_storage.sh` | fnOS 存储模型：/vol00、trimafs、应用目录、Docker |
| `chk_fnos_apps.sh` | 应用目录是否空、Docker 为何 failed |
| `chk_fnos_vol.sh` | appcenter-cli / trim 二进制 / 分区空闲 |
| `chk_fnos_resize.sh` | fnOS 自带 `resize-rootfs.sh` |
| `chk_fnos_db.sh` | PostgreSQL 表结构 |
| `chk_vol_reg.sh` | 卷注册机制 |
| `chk_mountcfg.sh` | 找 `mount_info.json` |
| `chk_mount_table.sh` | `mount` 表结构 + LVM/mdadm 现状 |
| `do_resize.sh` | btrfs 扩容到整个分区（**已弃用**，会吃掉未分区空间） |
| `shrink_p2.sh` | 缩 btrfs（parted 那步无效，保留作记录） |
| `shrink_part.sh` | parted 尝试（失败，保留作记录） |
| `shrink_sfdisk.sh` | **实际用的**：sfdisk 缩分区，带完整复核 |
| `verify_shrink.sh` | 重启后验证分区 |
| `verify_vol.sh` | 建卷后验证（四层结构 / Docker / 应用） |
| `verify_after_update.sh` | ⭐ **在线更新后验证**，35 项检查 |
| `make_boot_p16.sh` | 制作 p16 boot 镜像（dump + loopback 校验） |
| `chk_45_state.sh` / `chk_45_vol.sh` | .45 现状摸底（USB 卷 / 摄像头 DTB / 根分区） |
| `apply_45_dtb.sh` | .45 远程换 DTB（等价刷 p16） |
| `run_45_patches.sh` / `run_45_audio.sh` | .45 装补丁 |
| `diag_45_audio.sh` / `fix_45_volkeys.sh` | .45 音频诊断 / 修声卡编号 |
| `find_card.sh` | 按名字找声卡 card 号 |
| `chk_45_disk.sh` | .45 分区重划前摸底（确认 10G 够用） |
| `shrink_45.sh` | .45 缩 btrfs + 分区（PARTUUID 检查写死了，被拦下过） |
| `shrink_45_part.sh` | **实际用的**：只缩分区，复核改成和原文件对比 |
| `verify_45_shrink.sh` | .45 重启后验证 |

---

## 十二、一句话总结

**btrfs slack 不等于未分区空间。** fnOS 要的是后者。
先 `resize max` 拿空间是安全的，但那是错的方向；
正确做法是缩 btrfs → 缩分区 → 把空间还给 fnOS 自己建卷。
先 `resize max` 拿空间是安全的，但那是错的方向；
正确做法是缩 btrfs → 缩分区 → 把空间还给 fnOS 自己建卷。
