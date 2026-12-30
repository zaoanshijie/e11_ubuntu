# RKNPU｜保留主线已有集成

**来源与问题**：[已有驱动说明](../../drivers/npu/README.md)、[内核脚本](../../scripts/build-kernel.sh)。旧机 USB 基线 0f76aec 与 main 不同；直接用旧树覆盖会丢失 rknpu、RKNN 用户态及 OPP 适配。

**处理**：从 8ee06a6 合并保留现有实现及 modules-load；候选 DTS 保留主线 NPU 频点约束，非旧机基础 DTB 的二进制副本。今夜没有完成候选镜像 NPU 推理验证。

**后续**：上板先查 `dmesg` 的 rknpu、IOMMU 和电源告警，确认模块、运行库与模型匹配，再做已知输出对照和温升记录。异常只在测试盘隔离模块，不提高电压或解锁额外频点。
