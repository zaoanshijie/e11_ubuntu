#!/usr/bin/env python3
"""把 idbloader / u-boot.itb 组装为 E11 引导区镜像（从 eMMC 0x40 起 32 MiB）。

布局与成品 cx3566z_boot_0x40_to_32mb.bin 一致：
  blob 偏移 0x000000：idbloader.img（绝对 eMMC 0x40 = 32 KiB）
  blob 偏移 0x7f8000：u-boot.itb（绝对 eMMC 0x800000 = 8 MiB）
  blob 大小 33,521,664 B = 32 MiB - 32 KiB
"""
import argparse
import hashlib
from pathlib import Path

BLOB_SIZE = 32 * 1024 * 1024 - 32 * 1024
ITB_OFFSET = 8 * 1024 * 1024 - 32 * 1024
FDT_MAGIC = b"\xd0\x0d\xfe\xed"
IDB_MAGIC = b"RKNS"


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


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
    args = ap.parse_args()

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    idb = Path(args.idb).read_bytes()
    itb = Path(args.itb).read_bytes()

    if not idb.startswith(IDB_MAGIC):
        raise SystemExit("idbloader 不是 RKNS 格式")
    if not itb.startswith(FDT_MAGIC):
        raise SystemExit("u-boot.itb 不是 FIT/FDT")
    if b"data-position" in itb:
        raise SystemExit("u-boot.itb 为外置数据布局（-p），与成品的 inline data-offset 布局不一致")
    if b"rk3568-radxa-e25" not in itb:
        raise SystemExit("u-boot.itb 缺少 FIT 配置 rk3568-radxa-e25")
    if b"v1.44" not in itb:
        raise SystemExit("u-boot.itb 未包含 BL31 v1.44（rkbin 版本不符）")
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
