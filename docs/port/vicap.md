# Rockchip VICAP / rkcif｜采集队列

**问题与依据**：旧工程用自带 rkcif，6.18.70 已有 drivers/media/platform/rockchip/rkcif，不应重复注册。旧文档的 video0 已被 RGA 占用。[复测脚本](../../scripts/test-camera-lab.sh) 从媒体实体解析 id0。

**移植与证据**：启用 vicap、vicap_mmu 和 port@1，接 [DW CSI-2](dw-csi.md)。`media-ctl -p` 核实 rkcif-mipi0 → rkcif-mipi0-id0 连接。旧机 video1–4 中仅 id0 验证，RG10 单平面、行长 3840、每帧 4147200 字节。四次启动合计 345 帧抽样通过。

**后续**：不能把四个节点视作四路已通。按实体名定位，后续增加 sequence 丢帧和 DMA/IOMMU 计数，异常先停流再回退覆盖层。
