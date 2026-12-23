# dts：rk3566-e11.dts 说明

`rk3566-e11.dts` 由 `ophub/linux-6.18.y`（commit `0c57f6dbefdd68d9fcef7ef2818e335d24b2fd99`）的
`arch/arm64/boot/dts/rockchip/rk3566-cx3566-z.dts` 派生（原文件 SPDX：`GPL-2.0+ OR MIT`，版权归原作者）。

## 相对基线的主要改动

1. `model` / `compatible` 改为 AIUniBOX E11；`chosen` 节点**不设置 `bootargs`**（由 `boot/boot.cmd.in` 提供完整命令行，含 `earlycon` 与 `console=ttyS2,1500000`；原因见 `docs/09-原厂镜像对照与修正.md`）。
2. 删除无主线驱动的 `rk809_sound`（`rockchip,multicodecs-card`）。
3. 追加 `AIUniBOX E11 additions` 区块：
   - `/adc-keys`（SARADC ch0 三键：音量+ 115/1750 µV、音量− 114/297500 µV、麦克风 248/980000 µV）；
   - `/sound`（`simple-audio-card`，I2S1 主，ACM8623 codec）；
   - `&i2c3` + `acm8623@c`（`pwdn-gpios = GPIO0_PC1`、`power-gpios = GPIO0_PC7`）；
   - `&pwm4`、`&dsi_dphy0`、`&dsi0` 启用；
   - `panel@0`（720×1280，4 lane，`dsi,flags = 0x0a03`，375 字节 `panel-init-sequence` 取自原厂 DTB，`reset-gpios = GPIO0_PA6` 低有效，含 `display-timings`）；
   - `&vp1` → DSI 端点；`&pinctrl` 增加 `lcd_rst`。
   - GPU OPP（`/opp-table-1/*`）只保留 `opp-microvolt`，**不写 `opp-supported-hw`**：主线 panfrost 未调用 `dev_pm_opp_set_supported_hw()`，带该属性会被 OPP 核心全部过滤（v0.1.4 日志 `_of_add_opp_table_v2: no supported OPPs` → GPU probe -2）；`&gpu_opp_table` 上的 vendor 校准属性仅作文档保留。
   - `rk3568-npu.dtsi` 的 NPU OPP 节点仍带 `opp-supported-hw`；当前 `rknpu` 驱动未启用，后续启用时需同样移除。

## 不在本阶段

摄像头（GC2083 的 I2C2 M1 / CSI / VICAP 节点）、Type-C（HUSB311 + `usb@fcc00000` host 模式）、PDM 麦克风节点按 `docs/04-工程移植指南.md` 后续阶段补充。

## 校验

CI 的 `dtb` job 会编译并用 `dtc` 反编译检查；构建脚本还会断言 `CONFIG_CMA_SIZE_MBYTES=256`。
修改 DTS 时不要引入重复根节点或悬空 `phandle`，也不要把 E11 改动散落到基线中间（统一放文件末尾，便于比对上游）。
