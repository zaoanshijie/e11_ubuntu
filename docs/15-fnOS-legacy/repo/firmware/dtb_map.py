"""检查飞牛 DTB 里有没有原厂摄像头节点依赖的各个节点，并给出 phandle 映射表。

用法: py -3.13 dtb_map.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, walk, find_by_path, phandle_map, fmt_value  # noqa


def strs(node, prop="compatible"):
    """get_strlist 返回 bytes，这里统一解码成 str。"""
    v = node.get_strlist(prop)
    if not v:
        return []
    return [x.decode("utf-8", "replace") if isinstance(x, bytes) else x for x in v]

HERE = os.path.dirname(os.path.abspath(__file__))
STOCK = os.path.join(HERE, "..", "stock", "stock_dtb.dtb")
FNOS = os.path.join(HERE, "rk3566-box-demo-e11p15.dtb")

# 原厂摄像头节点用到的、按路径对应的外部节点
NEEDED = [
    ("/clock-controller@fdd20000", "CRU（时钟/复位）"),
    ("/syscon@fdc60000", "GRF（rockchip,grf）"),
    ("/power-management@fdd90000/power-controller", "power-domain 8"),
    ("/pinctrl/i2c2/i2c2m1-xfer", "i2c2 引脚（stock 用 m1）"),
    ("/pinctrl/i2c2/i2c2m0-xfer", "i2c2 引脚（飞牛现用 m0）"),
    ("/pinctrl/cam/cam-clkout0", "传感器 xvclk 输出脚"),
    ("/pinctrl/gpio@fe760000", "GPIO3（pwdn/avdd/iren）"),
    ("/pinctrl/gpio@fdd60000", "GPIO0（irpwr）"),
    ("/interrupt-controller@fd400000", "GIC"),
    ("/reserved-memory", "保留内存"),
]

# 还需要确认的其它东西
EXTRA = [
    "/iommu@fdff0000",
    "/iommu@fdff8000",
    "/rkcif@fdfe0000",
    "/mipi-csi2@fdfb0000",
    "/csi2-dphy0",
    "/csi2-dphy1",
    "/csi2-dphy2",
    "/rkisp@fdff0000",
    "/rkisp-vir0",
    "/video-phy@fe850000",
]


def main():
    with open(STOCK, "rb") as f:
        sroot, _ = parse(f.read())
    with open(FNOS, "rb") as f:
        froot, _ = parse(f.read())
    spm = phandle_map(sroot)
    fpm = phandle_map(froot)

    print("=" * 78)
    print("### 飞牛 DTB 里有没有原厂依赖的节点")
    print("=" * 78)
    for path, desc in NEEDED:
        sn = find_by_path(sroot, path)
        fn = find_by_path(froot, path)
        sp = sn.get_u32("phandle") if sn else None
        fp = fn.get_u32("phandle") if fn else None
        print()
        print("  %s" % path)
        print("      用途    : %s" % desc)
        print("      原厂    : %s" % ("phandle=0x%x" % sp if sp else
                                       ("存在但无 phandle" if sn else "不存在")))
        print("      飞牛    : %s" % ("phandle=0x%x" % fp if fp else
                                       ("存在但无 phandle" if fn else "✗ 不存在")))
        if fn is not None:
            st = fn.get_str("status")
            if st:
                print("      飞牛 status = %s" % st)
            comp = strs(fn)
            if comp:
                print("      飞牛 compatible = %s" % ", ".join(comp))

    print()
    print("=" * 78)
    print("### 飞牛 DTB 里摄像头相关节点现状")
    print("=" * 78)
    for path in EXTRA:
        fn = find_by_path(froot, path)
        if fn is None:
            print("  ✗ %-28s 不存在" % path)
        else:
            st = fn.get_str("status") or "okay(默认)"
            comp = strs(fn)
            print("  ✓ %-28s status=%-10s %s" % (path, st, ", ".join(comp[:2])))

    print()
    print("=" * 78)
    print("### 飞牛 /pinctrl 下 i2c2 和 cam 相关子节点")
    print("=" * 78)
    pc = find_by_path(froot, "/pinctrl")
    if pc:
        for c in pc.children:
            if c.name in ("i2c2", "cam", "cif"):
                print("  /pinctrl/%s  (phandle=0x%x)" % (c.name, c.get_u32("phandle") or 0))
                for sc in c.children:
                    print("      %-24s phandle=0x%x" % (sc.name, sc.get_u32("phandle") or 0))
    else:
        print("  !! 飞牛没有 /pinctrl")

    print()
    print("=" * 78)
    print("### 飞牛 DTB 顶层 gpio / power 相关节点")
    print("=" * 78)
    for c in froot.children:
        comp = strs(c)
        c0 = comp[0] if comp else ""
        if any(k in c0 for k in ("gpio", "power-management", "syscon", "cru", "iommu")):
            print("  %-32s phandle=0x%-5x %s" %
                  (c.name, c.get_u32("phandle") or 0, ", ".join(comp[:2])))
    # power-controller 可能在子节点
    pm = find_by_path(froot, "/power-management@fdd90000")
    if pm:
        for c in pm.children:
            print("    /power-management@fdd90000/%-22s phandle=0x%-5x %s" %
                  (c.name, c.get_u32("phandle") or 0,
                   ", ".join(strs(c)[:2])))

    print()
    print("=" * 78)
    print("### phandle 空间")
    print("=" * 78)
    print("  原厂: %d 个, max 0x%x" % (len(spm), max(spm)))
    print("  飞牛: %d 个, max 0x%x" % (len(fpm), max(fpm)))
    print("  飞牛新分配 phandle 从 0x%x 开始" % (max(fpm) + 1))


if __name__ == "__main__":
    main()
