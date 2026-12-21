# 成品引导区镜像（仅原厂安卓机首次转换用）

| 文件 | 大小 | SHA256 |
|---|---:|---|
| `cx3566z_boot_0x40_to_32mb.bin` | 33,521,664 B（32 MiB 区域，末尾 32 KiB 为 0） | `ae9e311a19c97bc8cfccbc5084186f3d395f72e03dc0769bc52a625215347d53` |

- **用途**：原厂安卓机首次转换为 Ubuntu，或 `0x00000040` 引导区被破坏时，用 RKDevTool 写入 eMMC `0x00000040`（32 KiB）起 32 MiB。
- **已有 fnOS 引导的设备不需要写**：本工程不改动设备上已验证可用的成品 U-Boot。
- **来源**：旧 E11 公开项目 `yuanyiHY/AIUniBOX-E11-fnos` 的 `images/cx3566z_boot_0x40_to_32mb.bin`，内容与上游 `ophub/u-boot` 的 `cx3566-z/idbloader.img` + `u-boot.itb` 逐字节一致（`idbloader` 位于绝对 32 KiB，`u-boot.itb` 位于绝对 8 MiB）。
- 本仓库不重编、不修改该二进制；仅原样归档并随 Release 分发，以便从 Release 一次性下载全部所需文件。
- 校验：`sha256sum -c cx3566z_boot_0x40_to_32mb.bin.sha256`（在本目录执行）。
