# E11 工程状态 · 2027-01-02 · 0.1.8 RC8

[重刷与新机操作手册](E11-RC8.md) · [发布说明](release-notes/usb-v0.1.8-rc8.md) · [分阶段调试记录](verification-20270101.md) · [发布检查](release-audit.md)

本版为 USB 整盘验证版。旧机分项测试使用过不同的镜像、内核和临时模块。RC8 仍需独立上板验证，新机尚未接入。下表优先于历史记录。

|项目|旧机证据|RC8 交付及待办|
|---|---|---|
|引导与存储|两种盘各三次冷启，RC6 一次性 eMMC 往返，p3 零写，HS200 实际 200 MHz|保留可用引导，附同机合成套件。复测冷启、热启、存储隔离和枚举告警|
|[USB](port/usb.md)|F302 5000 Mbps，三次读取 192/166/209 MB/s。Innostor 480 Mbps|合入 PHY PM 修正，复核错误计数和盘型差异|
|网络|有线约 941 Mbps 双向，5 GHz 上下行 137/153 Mbps，三轮重连|内置 88x2es，无现场连接配置。补测 2.4 GHz 和共存|
|[蓝牙](port/bluetooth.md)、[音频](port/audio.md)|H5 PIO 配对、手机 A2DP 经 PipeWire 到 ACM8623，低音量可闻|无原厂固件。排查唤醒、停止轮询后断连、功放保护位和默认路由|
|[相机](port/camera.md)、[云台](port/ptz-calibration.md)|RG10 1080p 900 帧 30.01 fps，双端人工标定 71 格|模块及联合 DTB 供手动实验。断电后无绝对位置，禁止自动寻零|
|[显示](port/panel.md)|旧机屏损坏，仅临时 DSI 链路|旧机验收后，新机独立备份、确认 USB 根、面板、背光、触控和方向依次测试|
|计算与视频|修正 devfreq 统计，旧机热启统计恢复|保留 rknpu 内核模块，公开镜像省略 RKNN 用户态。NPU 推理排在其他硬件之后|

## 交付流程

本地隔离构建、脱敏与离线回归 → main 全量 CI → 同一提交的 USB 标签工作流读取通过的构建，校验固定上游包并发布候选版 → 旧机重刷 → 新机显示开发。状态以对应提交工作流及上板记录为准。未完成验收前保持候选版标记。

---

## 历史基线 · RC7（下列待办及打包范围仅适用于当时）

**结论：主线完成阶段集成，未达到整机稳定版。** RK3566，Linux 6.18.70，Ubuntu 24.04 arm64。旧机分项实测来自多次不同内核、DTB、模块及启动介质组合，不是同一镜像的全项验收。新机未刷写。下述状态优先于历史文档。公开包仅供诊断、复现和开发。

## 版本关系与证据

|里程碑|内容与证据|尚不能推断|
|---|---|---|
|集成 RC1–3|[22 项分册](16-integration.md)；USB 根 UUID 与密实内核、SMART 无盘退出、NVMe 条件启动；NPU MMIO 截至 IOMMU 前，SDIO 固定 3.3V|分册中的旧待办不代表当前状态|
|集成 RC4–6|[双 FIT 实测](uboot-rc5-tests.md)、[分段合成](uboot-rc5.md)、[背标恢复](uboot-rc6.md)，主线原基线 `535c2e8`|不再开发引导器；不覆盖原机身份|
|系统网络 RC1–4|[地址来源、原厂对照及构建选项](system-mac.md)，`caa732b` → `0bc7f5a`；修复覆盖层 UID 泄漏和 NetworkManager 连接权限|原厂内核静态分析不等于原厂运行实测|
|系统网络 RC5–6|[H5 首次通信](system-mac-rc5.md)、[PIO 自动加载](system-mac-rc6.md)，`8328b1b` → `2c8c9b8`|仅本地选配，公开镜像不带原厂蓝牙固件|

## 启动、恢复和存储

- Linux SPL 固定双 FIT，不借 Android A/B 管理启动。主 IDB 为 Linux06，后四份保留已测基线；主 FIT Linux06、备 FIT Linux05。补 BL32，修正 fnEnv 读取地址与 OP-TEE 安全区重叠。冷启动 USB 优先，无盘回 eMMC；配套 `sudo e11-reboot-emmc --check` 预检，`sudo e11-reboot-emmc` 仅本次切换，普通重启恢复 USB 优先。只在匹配固件、模块、CID 和目标系统保护均确认后使用。
- 已测试主 IDB 损坏冷启、主 FIT 损坏回退、模拟读取失败、自动启动卡死看门狗复位、全部 IDB 或双 FIT 失效时通过 Maskrom、RAM Loader 救援及恢复回读。未逐一隔离验证四份备用 IDB；看门狗不覆盖全部早期阶段。校验摘要不等于安全启动签名。
- 仅使用[引导 RC6 分段套件](https://github.com/zaoanshijie/e11_ubuntu/releases/tag/integration-v0.1.8-rc6)。仅替换 LBA 0x40–0x143f 与 0x4000–0x5fff；中间和尾部由同机备份提供。JSON 不能代替底图、不能恢复未知认证后缀。全擦除重建仅离线模拟，勿复制另一台设备身份。
- `e11-install` 当前按预检理解；开发迁移仅 loop 验证。保留数据的安装只允许已有 p1/p2，禁止写 GPT、引导区、p3，禁止首启脚本间接写。历史整盘组装包含建表和数据初始化，不是保数据安装方案。FIT 更新工具只用于开发。

## 系统与硬件矩阵

|项目|实测或已实现|缺口|
|---|---|---|
|USB、eMMC、系统服务|USB 根启动、回退、千兆 SSH；服务 running，验收阶段 p3 零写|HS200 降频警告、多盘兼容、长期 I/O|
|GMAC1|默认 ethernet0→ID3 第一组；`E11_LAN_ALIAS=ethernet1` 取第二组背标地址，仍叫 eth0，千兆 DHCP 和网关通过|切换后 DHCP 地址可能改变，必须保留串口|
|RTL8822ES WiFi|SDIO 双频扫描；旧机 eFuse 与运行、永久地址一致，不等于重建 ID2|驱动正式打包、入网、重连和吞吐|
|RTL8822ES 蓝牙|UART1 115200 8E1、设备唤醒、H5；PIO 三轮自动加载，固件 0x0352d597。串口运行时唤醒；两轮 NetworkManager + BLE 扫描 56/3、46/6。地址稳定，不等于重建 ID4|启用 PL330 后 RX=0，PIO 是规避；冷启、配对、音频、系统休眠和并发传输未验|
|身份诊断|`sudo e11-mac-audit` 脱敏比对，`--efuse` 会唤醒 WiFi。两份原厂样本无线地址相对 LAN2 为 ±20000|不推广为全批次规则，不强制改写无线地址|
|NPU、GPU、RGA、VPU|NPU 200–800 MHz 调频；Mali 离屏像素与中断；RGA 两组转换；Hantro H.264 48 帧一致|推理、桌面、真实管线；GStreamer CRITICAL、RKVENC 未验|
|相机和音频|GC2083 双 lane、VICAP 1080p RAW10 约 30 fps；RGB/软件 H.264 75 帧回环；ACM8623 听音|曝光校色、软编约 12 fps、保护位和长稳；不默认采集|
|屏幕、触控、按键、云台|旧机屏坏，DSI 临时链路；历史按键有实测|背光、触控、旋转、新机按键和机械限位另验，暂不接新机|

## CI/CD 与复现

- [build](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml)：main、PR、v*、手动触发。Linux 上运行网络和存储测试、脚本语法、默认别名、蓝牙 overlay 合成、PIO 补丁 dry-run，再编译内核、RootFS、组装镜像；U-Boot 旧构建仅编译检查，不上传引导产物。镜像 job 只上传 USB 相关文件，不上传 eMMC GPT、合并镜像或 eMMC 脚本。CI 成功不是刷机许可。
- [integration-prerelease](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/integration.yml)：`integration-vX.Y.Z-rcN` 标签，验证提交属于 main、Linux 快测和附件精确清单，仅新建预发布。与耗时的全量构建独立，不发布整盘。标签必须有同名 `docs/release-notes/` 文件。主分支是否全绿请按提交查运行记录。
- Linux 干净检出后运行 `python3 tools/test_system_mac.py`、`python3 tools/dev/test-storage.py`、`bash scripts/build-kernel.sh dtb`。全构建顺序为 `bash scripts/build-kernel.sh full`、`bash scripts/build-rootfs.sh`、`bash scripts/build-image.sh`，只用独立工作区与可信输入。私有选配见蓝牙 RC6；其镜像入口未端到端验收。源码 ZIP 以 GitHub 标签为准；精选包不含所有依赖或分册。

## 后续执行顺序与放行标准

1. **P0 存储**：USB 根下只读记录 MMC 时钟、时序、调谐日志和错误计数，复测多次冷/热启与重复读摘要。先定位降频原因，再评估单变量 DTB；任何 CRC、超时或数据差异即停。
2. **P0 可复现镜像**：核验公开 CI 产物与本地私有路径；锁定 WiFi 来源、许可、vermagic、自动加载。离线确认 USB UUID、boot.scr、无数据初始化和 /data 自动挂载。用独立测试盘，保留可恢复基线；不得把整盘方案当升级工具。
3. **P1 旧机验收**：至少三次冷启、一次热启，核对启动源、零失败单元、p3 零写、引导摘要不变；WiFi 双频入网与重连、蓝牙配对和共存传输、恢复与长稳。保存同一版本的哈希和串口证据。
4. **P2 外设**：NPU 推理、视频编解码、音频和相机。系统稳定且另获授权才安排新机显示链路；云台须有人在场、有急停。Armbian 最后；暂缓备份恢复产品化。未满足条件不升稳定版。
