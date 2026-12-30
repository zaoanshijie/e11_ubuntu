# GMAC1 千兆以太网｜旧机管理通道

**依据**：[板级 DTS](../../dts/rk3566-e11.dts) 将 ethernet0 指向 gmac1，核对 RGMII M0 及 [内核配置](../../configs/e11.config) MAXIO_PHY，勿照移另一板的时钟与延迟。

**问题及结果**：无屏测试必须保住管理网。旧机千兆链路正常，启用 WiFi 时只重管 wlan0，`ip route show default` 仍走有线。没有做满速吞吐测试，Linux 链路不证明 U-Boot 网络回退。

**后续**：新机先看 `ip -br link`、`ethtool eth0` 与地址分配，接口名按实机替换；拔插复测、长传误码和冷启动仍待验。无有线或串口控制时暂停面板试验。
