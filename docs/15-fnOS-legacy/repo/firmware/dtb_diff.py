"""完整 diff：原始 DTB vs 相机版 DTB，列出所有差异。"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, walk, find_by_path, fmt_value  # noqa

HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, "e11_57_current.dtb")
B = os.path.join(HERE, "e11_57_camera.dtb")

with open(A, "rb") as f:
    ra, _ = parse(f.read())
with open(B, "rb") as f:
    rb, _ = parse(f.read())


def props(n):
    return {pn: pv for pn, pv in n.props}


def index(root):
    return {n.path(): n for n in walk(root)}


ia, ib = index(ra), index(rb)

only_a = sorted(set(ia) - set(ib))
only_b = sorted(set(ib) - set(ia))
common = sorted(set(ia) & set(ib))

print("=" * 74)
print("只在原始 DTB 里有的节点: %d" % len(only_a))
for p in only_a:
    print("  - %s" % p)
print()
print("只在相机版 DTB 里有的节点: %d" % len(only_b))
for p in only_b:
    print("  + %s" % p)
print()

print("=" * 74)
print("共有节点里属性有变化的:")
print("=" * 74)
nchanged = 0
for p in common:
    pa, pb = props(ia[p]), props(ib[p])
    keys = sorted(set(pa) | set(pb))
    diffs = []
    for k in keys:
        if pa.get(k) != pb.get(k):
            diffs.append((k, pa.get(k), pb.get(k)))
    if diffs:
        nchanged += 1
        print()
        print("  %s" % p)
        for k, va, vb in diffs:
            print("      %-24s" % k)
            print("          原: %s" % (fmt_value(va) if va is not None else "<无>"))
            print("          新: %s" % (fmt_value(vb) if vb is not None else "<无>"))
print()
print("共 %d 个节点属性变化" % nchanged)

print()
print("=" * 74)
print("资源地址重叠检查（新增节点的 reg 是否和现有节点撞）")
print("=" * 74)
import struct


def regs(n):
    v = n.get("reg")
    if v is None or len(v) % 4:
        return []
    vals = struct.unpack(">%dI" % (len(v) // 4), v)
    out = []
    for i in range(0, len(vals) - 1, 2):
        out.append((vals[i], vals[i + 1]))
    return out


new_nodes = [ib[p] for p in only_b if ib[p].get("reg") is not None]
old_nodes = [ia[p] for p in ia if ia[p].get("reg") is not None]
for nn in new_nodes:
    for (na, ns) in regs(nn):
        for on in old_nodes:
            for (oa, osz) in regs(on):
                if na == 0 or oa == 0:
                    continue
                if na < oa + osz and oa < na + ns:
                    print("  !! 重叠: %s [0x%x+0x%x]  vs  %s [0x%x+0x%x]" %
                          (nn.path(), na, ns, on.path(), oa, osz))
print("  (检查完毕)")
