#!/usr/bin/env python3
"""把 idbloader / u-boot.itb 组装为 E11 引导区镜像（从 eMMC 0x40 起 32 MiB）。

布局与成品 cx3566z_boot_0x40_to_32mb.bin 一致：
  blob 偏移 0x000000：idbloader.img（绝对 eMMC 0x40 = 32 KiB）
  blob 偏移 0x7f8000：u-boot.itb（绝对 eMMC 0x800000 = 8 MiB）
  blob 大小 33,521,664 B = 32 MiB - 32 KiB
"""
import argparse
import hashlib
import struct
from pathlib import Path

BLOB_SIZE = 32 * 1024 * 1024 - 32 * 1024
ITB_OFFSET = 8 * 1024 * 1024 - 32 * 1024
FDT_MAGIC = b"\xd0\x0d\xfe\xed"
IDB_MAGIC = b"RKNS"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fdt_node_props(data: bytes, target: bytes) -> set:
    """返回 FDT 中名为 target 的节点的直接属性名集合（用于区分 inline/external FIT）。"""
    if data[:4] != FDT_MAGIC:
        raise ValueError("not an FDT")
    off_struct, off_strings, size_struct = (
        struct.unpack(">I", data[8:12])[0],
        struct.unpack(">I", data[12:16])[0],
        struct.unpack(">I", data[36:40])[0],
    )
    pos, end, stack, props = off_struct, off_struct + size_struct, [], set()
    while pos + 4 <= end:
        token = struct.unpack(">I", data[pos:pos + 4])[0]
        pos += 4
        if token == 1:  # FDT_BEGIN_NODE
            z = data.index(b"\0", pos)
            stack.append(data[pos:z])
            pos = (z + 4) & ~3
        elif token == 2:  # FDT_END_NODE
            stack.pop()
        elif token == 3:  # FDT_PROP
            length, nameoff = struct.unpack(">II", data[pos:pos + 8])
            pos += 8
            z = data.index(b"\0", off_strings + nameoff)
            pname = data[off_strings + nameoff:z]
            if stack and stack[-1] == target:
                props.add(pname.decode("latin1"))
            pos = (pos + length + 3) & ~3
        elif token == 4:  # FDT_NOP
            continue
        elif token == 9:  # FDT_END
            break
    return props


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--idb", required=True)
    ap.add_argument("--itb", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--uboot-commit", required=True)
    ap.add_argument("--rkbin-commit", required=True)
    ap.add_argument("--defconfig", required=True)
    ap.add_argument("--ddr-blob", required=True)
    ap.add_argument("--bl31-elf", required=True)
    ap.add_argument("--netlog", choices=("0", "1"), default="0",
                    help="E11 U-Boot 网络日志镜像开关（默认 0=关闭）")
    args = ap.parse_args()

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    idb = Path(args.idb).read_bytes()
    itb = Path(args.itb).read_bytes()

    if not idb.startswith(IDB_MAGIC):
        raise SystemExit("idbloader 不是 RKNS 格式")
    if not itb.startswith(FDT_MAGIC):
        raise SystemExit("u-boot.itb 不是 FIT/FDT")
    props = fdt_node_props(itb, b"uboot")
    if "data-offset" not in props or "data-position" in props:
        raise SystemExit(f"u-boot.itb 应为 inline FIT（data-offset），实际属性: {sorted(props)}")
    if b"rk3568-radxa-e25" not in itb:
        raise SystemExit("u-boot.itb 缺少 FIT 配置 rk3568-radxa-e25")
    if b"v1.44" not in itb:
        raise SystemExit("u-boot.itb 未包含 BL31 v1.44（rkbin 版本不符）")
    if args.netlog == "1":
        if b"e11netlog" not in itb:
            raise SystemExit("E11_NETLOG=1 时 u-boot.itb 应包含 E11 netlog 模块")
    elif b"e11netlog" in itb:
        raise SystemExit("默认关闭时 u-boot.itb 不应包含 E11 netlog 模块（CONFIG_E11_NETLOG 未关闭？）")
    if b"boot_targets=usb0 mmc1 mmc0" not in itb:
        raise SystemExit("u-boot.itb 默认 boot_targets 不是 U 盘优先（应为 usb0 mmc1 mmc0 …）")
    if b"e11_vcc5v0_host" not in itb:
        raise SystemExit("u-boot.itb 缺少 E11 USB 供电节点（usbboot.patch 的 regulator 节点被 DTB 裁剪？）")
    if b"e11_usb_hub_pwren" in itb or b"e11_usb_host3_pwren" in itb or b"e11_vcc5v0_vbus" in itb:
        raise SystemExit("u-boot.itb 仍含旧版错误的 GPIO3 供电 regulator（usbboot.patch 未更新？）")
    if b"volumedown-key" not in itb:
        raise SystemExit("u-boot.itb 缺少音量-按键节点 volumedown-key（keymode.patch 未应用？）")
    if b"download key (VOL-) pressed" not in itb:
        raise SystemExit("u-boot.itb 未包含音量-进 Maskrom（rbrom）逻辑（keymode.patch 未应用？）")
    if b"super-speed" not in itb or b"maximum-speed" not in itb:
        raise SystemExit("u-boot.itb 缺少 DWC3 maximum-speed/super-speed（bootfix.patch 未应用？）")
    if b"vsel-gpios not found" not in itb:
        raise SystemExit("u-boot.itb 未包含 bootfix 的 fan53555 vsel-gpios 日志修正")
    if b"v1.21" not in idb or b"2d653b3476" not in idb:
        raise SystemExit("idbloader 未包含预期的 DDR v1.21-2d653b3476")
    if len(idb) > ITB_OFFSET:
        raise SystemExit(f"idbloader 过大: {len(idb)} > {ITB_OFFSET}")
    if ITB_OFFSET + len(itb) > BLOB_SIZE:
        raise SystemExit(f"u-boot.itb 过大: {len(itb)}")

    blob = bytearray(BLOB_SIZE)
    blob[0:len(idb)] = idb
    blob[ITB_OFFSET:ITB_OFFSET + len(itb)] = itb

    (out / "idbloader.img").write_bytes(idb)
    (out / "u-boot.itb").write_bytes(itb)
    (out / "e11-uboot-0x40_to_32mb.bin").write_bytes(blob)

    sums = {
        "idbloader.img": idb,
        "u-boot.itb": itb,
        "e11-uboot-0x40_to_32mb.bin": bytes(blob),
    }
    manifest = [
        "uboot_source=radxa/u-boot",
        f"uboot_commit={args.uboot_commit}",
        "rkbin_source=rockchip-linux/rkbin",
        f"rkbin_commit={args.rkbin_commit}",
        f"defconfig={args.defconfig}",
        f"ddr_blob={args.ddr_blob}",
        f"bl31_elf={args.bl31_elf}",
        "fit_config=rk3568-radxa-e25",
        ("netlog=enabled (239.255.77.77:47777 UDP, env e11netlog=1 required)"
         if args.netlog == "1" else
         "netlog=disabled (default; build with E11_NETLOG=1 and env e11netlog=1 to enable)"),
        "gmac_dts=e11-gmac1 (rgmii, m0, rst gpio4_c2, tx_delay=0x28, rx_delay=0x21, vccio5=1v8)",
        "keymode=VOL+ -> Loader (Rockusb); VOL- -> Maskrom (rbrom)",
        "bootfix=ethaddr from vendor storage once (no cpuid-hash pre-set); dwc3 maximum-speed=super-speed; optional vsel-gpios quiet",
        "layout=idb@abs_0x40+itb@abs_0x800000",
        f"idbloader_offset_in_blob=0x000000",
        f"uboot_itb_offset_in_blob=0x{ITB_OFFSET:x}",
        f"blob_size={BLOB_SIZE}",
        f"idbloader_size={len(idb)}",
        f"uboot_itb_size={len(itb)}",
    ]
    for name, data in sums.items():
        manifest.append(f"{name}_sha256={sha256(data)}")
    (out / "uboot-manifest.txt").write_text("\n".join(manifest) + "\n", encoding="utf-8")
    (out / "e11-uboot-0x40_to_32mb.bin.sha256").write_text(
        f"{sha256(bytes(blob))}  e11-uboot-0x40_to_32mb.bin\n", encoding="utf-8"
    )
    print("\n".join(manifest))


if __name__ == "__main__":
    main()
