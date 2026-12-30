# Innosilicon CSI D-PHY｜运行时电源修正

**问题**：内核未构建所需 PHY，fdfb0000.csi 延迟探测。补模块后能采集，但初始化与停流报 `Runtime PM usage count underflow`。

**依据及处理**：6.18.70 的 drivers/phy/phy-core.c 在创建子设备时检查父设备 PM；rockchip/phy-rockchip-inno-csidphy.c 原来创建后才启用。[构建脚本](../../scripts/build-camera-lab.sh) 校验源摘要，在副本里提前调用 devm_pm_runtime_enable，移除重复释放。不要同时装原版和修正版。

**接线**：[测试覆盖层](../../dts/e11-camera-lab.dtso) 依赖带符号 DTB。离线 dtc -@ 编译、fdtoverlay 合成到新文件，核对端点后仅用于有备份的旧机 USB。加载修正 PHY、dw_mipi_csi2rx、rockchip_cif、e11gc，按[接收与采集](vicap.md)复测。

**结果与限制**：四轮启停和 300 帧直采后无新增下溢，父设备 suspended。未做整机睡眠恢复；若复现先停止采集，保留内核日志，恢复未覆盖 DTB。
