"""在已有相机版 DTB 基础上，额外打开指定的 I2C 控制器（排查摄像头在哪条总线）。

用法:
    py -3.13 dtb_enable_i2c.py <输入.dtb> <输出.dtb> /i2c@fe5a0000 [/i2c@fe5c0000 ...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, serialize, walk, find_by_path, phandle_map, fmt_value  # noqa


def main():
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    inp, outp, paths = sys.argv[1], sys.argv[2], sys.argv[3:]

    with open(inp, "rb") as f:
        root, info = parse(f.read())
    pm = phandle_map(root)

    for p in paths:
        n = find_by_path(root, p)
        if n is None:
            print("  ✗ %s 不存在" % p)
            continue
        old = n.get_str("status") or "okay"
        # 删掉 status（缺省即 okay），避免残留 disabled
        n.props = [(pn, pv) for pn, pv in n.props if pn != "status"]
        p0 = n.get("pinctrl-0")
        groups = []
        if p0:
            import struct
            vals = struct.unpack(">%dI" % (len(p0) // 4), p0)
            for v in vals:
                t = pm.get(v)
                groups.append(t.path().split("/")[-1] if t else "0x%x?" % v)
        print("  ✓ %-20s status %s -> okay   pinctrl=%s" %
              (p, old, ",".join(groups) if groups else "(无)"))

    blob = serialize(root, info)
    with open(outp, "wb") as f:
        f.write(blob)

    with open(outp, "rb") as f:
        r2, _ = parse(f.read())
    print()
    print("  大小 %d -> %d B, 节点 %d -> %d" %
          (os.path.getsize(inp), len(blob),
           sum(1 for _ in walk(root)), sum(1 for _ in walk(r2))))
    for p in paths:
        n = find_by_path(r2, p)
        print("  %s  status=%s" % (p, n.get_str("status") or "okay(默认)" if n else "不存在"))
    print("  已写出 %s" % outp)


if __name__ == "__main__":
    main()
