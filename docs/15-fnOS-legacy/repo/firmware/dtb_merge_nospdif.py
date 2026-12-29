"""关掉 SPDIF 控制器，把 gpio1-4 让给 I2S1。

背景：
  RK3566 的 gpio1-4 是复用的，四个功能都能选：
      func=1  i2s1m0-sclkrx     <- 我们要的（ACM8623 功放走 I2S1）
      func=2  uart4m0-xfer
      func=3  pdmm0-clk1
      func=4  spdifm0-tx        <- 抢路的元凶

  /spdif@fe460000 和 /i2s@fe410000 在 DTB 里都是 status=okay，两个驱动 probe
  时都会去申请 gpio1-4，先到先得。之前 I2S1 赢了（声卡是 rockchip,i2s1-sound），
  这次 SPDIF 赢了（声卡退化成 SPDIF，dmesg 报 pin-36 could not request）。

  这是竞态，不是配置错误 —— 每次开机结果可能不同。必须从 DTB 层面关掉一个。

为什么关 SPDIF：
  E11 的声音是 I2S1 -> ACM8623 数字功放 -> 内置喇叭，没有光纤/同轴输出，
  SPDIF 控制器在硬件上没接东西。/spdif-sound 那张声卡也是白注册。

用法:
    py -3.13 dtb_merge_nospdif.py <输入.dtb> <输出.dtb>
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, serialize, walk, find_by_path, phandle_map, fmt_value  # noqa

TARGETS = [
    ("/spdif@fe460000", "SPDIF 控制器（占 gpio1-4 func=4）"),
    ("/spdif-sound", "SPDIF 声卡（引用上面的控制器）"),
]


def u32s(v):
    if v is None or len(v) % 4:
        return []
    return list(struct.unpack(">%dI" % (len(v) // 4), v))


def set_prop(node, name, value):
    for i, (pn, _pv) in enumerate(node.props):
        if pn == name:
            node.props[i] = (name, value)
            return
    node.props.append((name, value))


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    inp, outp = sys.argv[1], sys.argv[2]

    with open(inp, "rb") as f:
        root, info = parse(f.read())
    pm = phandle_map(root)
    print("输入: %s" % inp)

    # ---- 确认 gpio1-4 的归属 ----
    print()
    print("gpio1-4 的复用情况:")
    users = {}
    for n in walk(root):
        if not n.path().startswith("/pinctrl/"):
            continue
        pins = u32s(n.get("rockchip,pins") or b"")
        for i in range(0, len(pins) - 3, 4):
            if pins[i] == 1 and pins[i + 1] == 4:
                users[n.path()] = pins[i + 2]
                print("  func=%d  %s" % (pins[i + 2], n.path()))

    # ---- 关掉 spdif ----
    print()
    for path, desc in TARGETS:
        n = find_by_path(root, path)
        if n is None:
            print("  - %s 不存在，跳过" % path)
            continue
        old = n.get_str("status") or "okay(默认)"
        set_prop(n, "status", b"disabled\x00")
        print("  ✓ %s" % path)
        print("      %s" % desc)
        print("      status: %s -> disabled" % old)

    # ---- 确认 i2s1 还在 ----
    i2s = find_by_path(root, "/i2s@fe410000")
    if i2s is None:
        raise SystemExit("!! 没有 /i2s@fe410000")
    st = i2s.get_str("status") or "okay(默认)"
    if st not in ("okay", "okay(默认)"):
        raise SystemExit("!! i2s1 status 是 %s，不能用" % st)
    print()
    print("  ✓ /i2s@fe410000 status=%s，pinctrl-0 保留" % st)

    # ---- 写回 ----
    blob = serialize(root, info)
    with open(outp, "wb") as f:
        f.write(blob)

    # ---- 自检 ----
    with open(outp, "rb") as f:
        r2, _ = parse(f.read())
    pm2 = phandle_map(r2)
    print()
    print("=" * 70)
    print("自检")
    print("=" * 70)
    print("  大小 %d -> %d B, 节点 %d -> %d, phandle %d -> %d" %
          (os.path.getsize(inp), len(blob),
           sum(1 for _ in walk(root)), sum(1 for _ in walk(r2)),
           len(pm), len(pm2)))

    ok = True
    for path, _desc in TARGETS:
        n = find_by_path(r2, path)
        st = n.get_str("status") if n else None
        good = st == "disabled"
        ok &= good
        print("  %s %s status=%s" % ("✓" if good else "✗", path, st))

    n = find_by_path(r2, "/i2s@fe410000")
    st = n.get_str("status") if n else None
    good = n is not None and (st is None or st == "okay")
    ok &= good
    print("  %s /i2s@fe410000 status=%s" % ("✓" if good else "✗", st or "okay"))

    # i2s1 的 pinctrl 还得指向 i2s1m0 组
    n = find_by_path(r2, "/i2s@fe410000")
    good = False
    if n is not None:
        v = u32s(n.get("pinctrl-0"))
        paths = [pm2[x].path() for x in v if x in pm2]
        good = any("i2s1" in p for p in paths)
        print("  %s i2s1 pinctrl-0 -> %d 个组，含 i2s1: %s" %
              ("✓" if good else "✗", len(paths), good))
    ok &= good

    # 音频相关的节点不能被动过
    for path in ("/sound", "/i2c@fe5c0000/acm8623@0c", "/adc-keys"):
        n = find_by_path(r2, path)
        good = n is not None
        ok &= good
        print("  %s %s 仍在" % ("✓" if good else "✗", path))

    print()
    print("结果: %s" % ("全部通过" if ok else "有失败项"))
    print("已写出 %s" % outp)
    if not ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
