"""对比原厂 DTB 和飞牛 DTB 的摄像头相关节点，输出移植所需的全部信息。

用法: py -3.13 dtb_analyze.py
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, walk, find_by_path, phandle_map, fmt_value, to_dts  # noqa

HERE = os.path.dirname(os.path.abspath(__file__))
STOCK = os.path.join(HERE, "..", "stock", "stock_dtb.dtb")
FNOS = os.path.join(HERE, "rk3566-box-demo-e11p15.dtb")

# 需要从原厂搬到飞牛的节点（按依赖顺序）
STOCK_NODES = [
    "/i2c@fe5b0000",
    "/csi2-dphy1",
    "/csi2-dphy-hw@fe870000",
    "/rkisp@fdff0000",
    "/rkisp-vir0",
    "/reserved-memory",
]

FNOS_NODES = [
    "/i2c@fe5b0000",
    "/phy@fe870000",
    "/reserved-memory",
    "/clock-controller@fdd20000",
]


def load(p):
    with open(p, "rb") as f:
        return parse(f.read())


def u32s(v):
    if v is None or len(v) % 4:
        return []
    return list(struct.unpack(">%dI" % (len(v) // 4), v))


def collect_refs(node, out):
    """收集节点树里所有可能是 phandle 的 u32 值（粗筛，后面再核对）。"""
    for pn, pv in node.props:
        if pn in ("phandle", "linux,phandle"):
            continue
        for x in u32s(pv):
            out.add(x)
    for c in node.children:
        collect_refs(c, out)


def show(node, pm, label, indent="  "):
    print("%s%s  (%s, phandle=%s)" % (indent, label, node.path(),
                                      node.get_u32("phandle")))
    for pn, pv in node.props:
        if pn in ("phandle", "linux,phandle"):
            continue
        extra = ""
        vals = u32s(pv)
        refs = [v for v in vals if v in pm]
        if refs:
            extra = "   <-- " + ", ".join(
                "0x%x=%s" % (v, pm[v].path()) for v in refs)
        print("%s    %-34s = %s%s" % (indent, pn, fmt_value(pv), extra))
    for c in node.children:
        show(c, pm, c.name, indent + "  ")


def main():
    sroot, sinfo = load(STOCK)
    froot, finfo = load(FNOS)
    spm = phandle_map(sroot)
    fpm = phandle_map(froot)

    print("=" * 78)
    print("原厂 DTB : %s" % STOCK)
    print("  节点 %d, phandle %d (max 0x%x), rsvmap %d" %
          (sum(1 for _ in walk(sroot)), len(spm), max(spm), len(sinfo["rsvmap"])))
    print("飞牛 DTB : %s" % FNOS)
    print("  节点 %d, phandle %d (max 0x%x), rsvmap %d" %
          (sum(1 for _ in walk(froot)), len(fpm), max(fpm), len(finfo["rsvmap"])))
    print("=" * 78)

    print()
    print("### 原厂 DTB 的摄像头节点（phandle 已解析）")
    for p in STOCK_NODES:
        n = find_by_path(sroot, p)
        print()
        if n is None:
            print("  !! 原厂没有 %s" % p)
            # 找相近的
            base = p.split("@")[0].strip("/")
            for c in walk(sroot):
                if base.lower() in c.path().lower():
                    print("     相近: %s" % c.path())
            continue
        show(n, spm, p)

    print()
    print("=" * 78)
    print("### 飞牛 DTB 的对应节点（phandle 已解析）")
    for p in FNOS_NODES:
        n = find_by_path(froot, p)
        print()
        if n is None:
            print("  !! 飞牛没有 %s" % p)
            base = p.split("@")[0].strip("/")
            for c in walk(froot):
                if base.lower() in c.path().lower():
                    print("     相近: %s" % c.path())
            continue
        show(n, fpm, p)

    print()
    print("=" * 78)
    print("### 原厂摄像头节点引用的 phandle -> 在飞牛里找对应节点")
    refs = set()
    for p in STOCK_NODES:
        n = find_by_path(sroot, p)
        if n is not None:
            collect_refs(n, refs)
    refs = sorted(v for v in refs if v in spm)
    print("  原厂用到 %d 个 phandle:" % len(refs))
    for v in refs:
        sn = spm[v]
        print()
        print("  0x%02x  原厂 -> %s" % (v, sn.path()))
        for pn, pv in sn.props:
            if pn in ("compatible", "status", "reg", "clock-names", "gpio-controller"):
                print("        %-22s = %s" % (pn, fmt_value(pv)))
        # 在飞牛里按路径找同名节点
        fn = find_by_path(froot, sn.path())
        if fn is not None:
            print("      飞牛同路径 ✓  phandle=0x%x" % (fn.get_u32("phandle") or 0))
            for pn, pv in fn.props:
                if pn in ("compatible", "status", "reg"):
                    print("        %-22s = %s" % (pn, fmt_value(pv)))
        else:
            print("      飞牛同路径 ✗ —— 需要人工找对应")
            # 按 compatible 找
            comp = sn.get_strlist("compatible") or []
            for c in walk(froot):
                fc = c.get_strlist("compatible") or []
                if comp and fc and comp[0] == fc[0]:
                    print("        compatible 匹配: %s (phandle=0x%x)" %
                          (c.path(), c.get_u32("phandle") or 0))

    print()
    print("=" * 78)
    print("### 飞牛 DTB 顶层节点一览（找 gpio / power-domain / pinctrl）")
    for c in froot.children:
        comp = c.get_strlist("compatible") or []
        if any(k in (comp[0] if comp else "") for k in
               ("gpio", "pinctrl", "power-domain", "cru", "syscon", "grf")):
            print("  %-34s phandle=0x%-4x %s" %
                  (c.name, c.get_u32("phandle") or 0,
                   ", ".join(comp[:2])))


if __name__ == "__main__":
    main()
