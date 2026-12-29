"""给 DTB 加 ACM8623 音频链路：codec 节点 + simple-audio-card。

用法:
    py -3.13 dtb_merge_audio.py <输入.dtb> <输出.dtb>

加的东西:
  1. /i2c@fe5c0000/acm8623@0c   —— codec 节点（带 pwdn/power GPIO）
  2. /sound                     —— simple-audio-card，CPU DAI = i2s@fe410000 (I2S1)

为什么用 simple-audio-card 而不是原厂的 rockchip,multicodecs-card：
  飞牛内核里没有 snd_soc_rockchip_multicodecs / multi_dais / dummy_dai 模块，
  但有 snd_soc_simple_card（内建）。simple-audio-card 能直接把 I2S1 和
  codec 的 DAI 接起来，不需要额外编机器驱动。
"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fdt_tool import parse, serialize, walk, find_by_path, phandle_map, Node  # noqa


def u32(*vals):
    return struct.pack(">%dI" % len(vals), *vals)


def u32s(v):
    if v is None or len(v) % 4:
        return []
    return list(struct.unpack(">%dI" % (len(v) // 4), v))


def s(*strs):
    return b"".join(x.encode("utf-8") + b"\x00" for x in strs)


def set_prop(node, name, value):
    for i, (pn, _pv) in enumerate(node.props):
        if pn == name:
            node.props[i] = (name, value)
            return
    node.props.append((name, value))


def mk(name, parent, props=(), phandle=None):
    n = Node(name, parent)
    for pn, pv in props:
        n.props.append((pn, pv))
    if phandle is not None:
        n.props.append(("phandle", u32(phandle)))
    parent.children.append(n)
    return n


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    inp, outp = sys.argv[1], sys.argv[2]

    with open(inp, "rb") as f:
        root, info = parse(f.read())
    fpm = phandle_map(root)
    next_ph = [max(fpm) + 1]

    def alloc():
        v = next_ph[0]
        next_ph[0] += 1
        return v

    print("输入: %s" % inp)
    print("  节点 %d, phandle %d (max 0x%x)" %
          (sum(1 for _ in walk(root)), len(fpm), max(fpm)))

    # ---- 需要的外部节点 ----
    i2c3 = find_by_path(root, "/i2c@fe5c0000")
    if i2c3 is None:
        raise SystemExit("!! 没有 /i2c@fe5c0000（先跑 dtb_enable_i2c.py 打开它）")
    i2s1 = find_by_path(root, "/i2s@fe410000")
    if i2s1 is None:
        raise SystemExit("!! 没有 /i2s@fe410000")
    gpio0 = find_by_path(root, "/pinctrl/gpio@fdd60000")
    if gpio0 is None:
        raise SystemExit("!! 没有 /pinctrl/gpio@fdd60000")

    GPIO0 = gpio0.get_u32("phandle")
    if GPIO0 is None:
        GPIO0 = alloc()
        set_prop(gpio0, "phandle", u32(GPIO0))
        print("  GPIO0 新分配 phandle=0x%x" % GPIO0)
    else:
        print("  GPIO0 = 0x%x" % GPIO0)

    I2S1 = i2s1.get_u32("phandle")
    if I2S1 is None:
        I2S1 = alloc()
        set_prop(i2s1, "phandle", u32(I2S1))
        print("  I2S1 新分配 phandle=0x%x" % I2S1)
    else:
        print("  I2S1 = 0x%x" % I2S1)

    # ---- 1. acm8623 codec 节点 ----
    if find_by_path(root, "/i2c@fe5c0000/acm8623@0c") is not None:
        raise SystemExit("!! acm8623@0c 已存在，别重复跑")
    PH_CODEC = alloc()
    codec = mk("acm8623@0c", i2c3, [
        ("compatible", s("acme,acm8623")),
        ("status", s("okay")),
        ("reg", u32(0x0c)),
        # 原厂 DT: pwdn-gpios = <&gpio0 17 0>, power-gpios = <&gpio0 23 0>
        # 实测极性：pwdn=1 芯片才应答 I2C，pwdn=0 完全无响应
        ("pwdn-gpios", u32(GPIO0, 0x11, 0)),
        ("power-gpios", u32(GPIO0, 0x17, 0)),
        ("#sound-dai-cells", u32(0)),
    ], phandle=PH_CODEC)
    print()
    print("新建 /i2c@fe5c0000/acm8623@0c  phandle=0x%x" % PH_CODEC)
    print("  pwdn-gpios  = <0x%x 17 0>   (GPIO0_17, 实测 =1 才应答)")
    print("  power-gpios = <0x%x 23 0>   (GPIO0_23)" % GPIO0)

    # ---- 2. simple-audio-card ----
    if find_by_path(root, "/sound") is not None:
        raise SystemExit("!! /sound 已存在")
    sound = mk("sound", root, [
        ("compatible", s("simple-audio-card")),
        ("simple-audio-card,name", s("rockchip,i2s1-sound")),
        ("simple-audio-card,format", s("i2s")),
        ("simple-audio-card,mclk-fs", u32(256)),
        # 【重要】master 必须指向 CPU (I2S1)，不能指向 codec。
        # ACM8623 是纯 I2S 接收端（数字功放），自己不产生 BCLK/LRCK；
        # 把 master 指向 codec 会让 I2S1 变成从机，干等一个永远不会来的时钟
        # -> DMA 在跑但没有实际音频输出（表现为「没声音」）。
        # 原厂 DTB 里 i2s@fe410000 带 rockchip,clk-trcm = <1>，同样说明 SoC 是主。
        #
        # 注意：这两个属性必须存在。完全删掉会让 asoc-simple-card probe 失败
        # （实测报 "asoc-simple-card: parse error"，/sound 节点 deferred，
        #  声卡退化成 SPDIF）。
        ("simple-audio-card,bitclock-master", u32(I2S1)),
        ("simple-audio-card,frame-master", u32(I2S1)),
        ("status", s("okay")),
    ])
    mk("simple-audio-card,cpu", sound, [
        ("sound-dai", u32(I2S1)),
    ])
    mk("simple-audio-card,codec", sound, [
        ("sound-dai", u32(PH_CODEC)),
    ])
    print("新建 /sound  (simple-audio-card)")
    print("  cpu   = i2s@fe410000 (0x%x)" % I2S1)
    print("  codec = acm8623@0c    (0x%x)" % PH_CODEC)
    print("  format=i2s  mclk-fs=256")
    print("  bitclock/frame master = CPU i2s@fe410000 (0x%x)" % I2S1)
    print("    （ACM8623 是纯接收端，不产生 BCLK/LRCK）")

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
           len(fpm), len(pm2)))

    ok = True
    checks = [
        ("/i2c@fe5c0000/acm8623@0c", "compatible", b"acme,acm8623\x00"),
        ("/sound", "compatible", b"simple-audio-card\x00"),
    ]
    for path, prop, want in checks:
        n = find_by_path(r2, path)
        got = n.get(prop) if n else None
        good = got == want
        ok &= good
        print("  %s %-42s %s" % ("✓" if good else "✗", path, prop))

    # phandle 引用
    n = find_by_path(r2, "/sound/simple-audio-card,cpu")
    v = n.get_u32("sound-dai") if n else None
    t = pm2.get(v) if v else None
    good = t is not None and t.path() == "/i2s@fe410000"
    ok &= good
    print("  %s sound/cpu   sound-dai -> %s" %
          ("✓" if good else "✗", t.path() if t else "<无效>"))

    n = find_by_path(r2, "/sound/simple-audio-card,codec")
    v = n.get_u32("sound-dai") if n else None
    t = pm2.get(v) if v else None
    good = t is not None and t.path() == "/i2c@fe5c0000/acm8623@0c"
    ok &= good
    print("  %s sound/codec sound-dai -> %s" %
          ("✓" if good else "✗", t.path() if t else "<无效>"))

    n = find_by_path(r2, "/sound")
    # master 属性必须存在且指向 CPU (I2S1)
    for prop in ("simple-audio-card,bitclock-master", "simple-audio-card,frame-master"):
        v = n.get_u32(prop) if n else None
        t = pm2.get(v) if v else None
        good = t is not None and t.path() == "/i2s@fe410000"
        ok &= good
        print("  %s %-36s -> %s" %
              ("✓" if good else "✗", prop, t.path() if t else "<无效或缺失>"))

    n = find_by_path(r2, "/i2c@fe5c0000/acm8623@0c")
    for prop in ("pwdn-gpios", "power-gpios"):
        vals = u32s(n.get(prop)) if n else []
        good = len(vals) == 3 and pm2.get(vals[0]) is not None and \
            pm2[vals[0]].path() == "/pinctrl/gpio@fdd60000"
        ok &= good
        print("  %s %-36s -> %s pin=%s" %
              ("✓" if good else "✗", prop,
               pm2[vals[0]].path() if vals and vals[0] in pm2 else "<无效>",
               vals[1] if len(vals) > 1 else "?"))

    print()
    print("结果: %s" % ("全部通过" if ok else "有失败项"))
    print("已写出 %s" % outp)
    if not ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
