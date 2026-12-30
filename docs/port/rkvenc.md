# RKVENC v1 / VEPU540｜仅完成调查

**故障定位**：FFmpeg 列出 h264_v4l2m2m，合成帧仍报找不到设备。6.18.70 无匹配模块，/dev/video5 是解码器。fdf40000 的 BSP 节点为 rockchip,rkv-encoder-v1，reg 长度 0x400，时钟 aclk_vcodec/hclk_vcodec/clk_core，复位 video_a/video_h/video_core。仅换 FFmpeg 或 compatible 不够。

**资料**：[RFC](https://lkml.iu.edu/2611.1/22038.html)、[绑定](https://lkml.iu.edu/hypermail/linux/kernel/2611.1/22039.html)、[作者后续](https://lkml.iu.edu/2612.0/01754.html)、[OpenWrt 6.18 补丁](https://github.com/openwrt/openwrt/tree/main/target/linux/rockchip/patches-6.18)。已查 183-03 含 rockchip,rk3568-rkvenc 和 rkvenc_variant_rk3568。作者的 RV1126 VEPU541 实测不能代替 RK3566 VEPU540；RK3588 VEPU580 也不是同代。

**后续与边界**：先固定上游提交，隔离编译驱动，核对 MMIO 覆盖、IRQ、IOMMU、axi/ahb/core 时钟和复位、电源域与 OPP。不要套 RV1126 DT。独立 USB 覆盖层先验 NV12 色条→H.264→软解，再验码率、超时恢复和热控。无合格结果前保留 libx264，不改默认 DTS、不切 BSP。
