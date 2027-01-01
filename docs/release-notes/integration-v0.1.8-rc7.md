# E11 0.1.8 RC7 · Linux 引导、Ubuntu 网络与蓝牙集成快照

**源码与工具预发布，不是可刷写镜像，不用于新机部署。** [完整状态、验证边界与路线图](https://github.com/zaoanshijie/e11_ubuntu/blob/integration-v0.1.8-rc7/docs/STATUS.md) · [主线构建](https://github.com/zaoanshijie/e11_ubuntu/actions/workflows/build.yml)

- 延续 [U-Boot RC6 分段包](https://github.com/zaoanshijie/e11_ubuntu/releases/tag/integration-v0.1.8-rc6)，本次不换引导二进制。USB 优先、一次性 eMMC、双 FIT、看门狗与 Maskrom 救援已在旧机分项验证。必须保留本机厂商数据。
- 合入系统网络 RC1–6：修复系统覆盖层属主和网络配置权限，新增脱敏地址诊断及可选第二组有线 MAC，保持原默认值。旧机 WiFi eFuse 和蓝牙控制器地址均不同于推算重建的对应厂商记录。
- 蓝牙私有选配：UART1 DMA 分配后无 RX，改用板级 PIO；三次热启动自动加载，串口运行时唤醒与 WiFi/BLE 同扫通过。未验证配对、音频、整机休眠和长稳。原厂固件由使用者自行提供。
- 交付 `E11-integration.zip` 精选资料、脚本与 `SHA256SUMS`，Linux 下载后执行 `sha256sum -c SHA256SUMS`。完整源码取本标签。CI 与源码发布独立；不附 GPT、通用整段引导、私有固件或设备备份。
- 下一步：HS200 只读定位，WiFi 构建集成，隔离 USB 整机回归，之后再验余下外设。保数据安装禁止改写 GPT、引导区、p3 或由首启服务间接修改。
