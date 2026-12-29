"""给 DTB 加 ADC 按键（音量加/减、麦克风静音）。

用法:
    py -3.13 dtb_merge_keys.py <输入.dtb> <输出.dtb>

加的东西:
  1. /saradc@fe720000   status disabled -> okay，补 phandle
  2. /adc-keys           照抄原厂定义（三个按键 + 阈值）

原厂定义:
    /adc-keys {
        compatible = "adc-keys";
        io-channels = <&saradc 0>;
        io-channel-names = "buttons";
        keyup-threshold-microvolt = <1800000>;   /* 1.8V */
        poll-interval = <100>;
        vol-up-key   { label="volume up";   linux,code=<115>; press-threshold-microvolt=<1750>;   };
        vol-down-key { label="volume down"; linux,code=<114>; press-threshold-microvolt=<297500>; };
        mic-mute-key { label="mic mute";    linux,code=<248>; press-threshold-microvolt=<980000>; };
    };

注意 vref：原厂用 vref-supply = <&pmic LDO_REG7>（约 1.8V），飞牛 DTB 里没有
PMIC 的 regulators 子节点，所以这里不加 vref-supply，让驱动用默认基准。
如果实测按键不灵，大概率是基准不同导致阈值偏移 —— 那种情况下要重新标定阈值
（用 /sys/bus/iio/devices/iio:device0/in_voltage0_raw 读按下时的原始值）。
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


# 按键定义（照抄原厂）
KEYS = [
    ("vol-up-key",   "volume up",   115, 1750),
    ("vol-down-key", "volume down", 114, 297500),
    ("mic-mute-key", "mic mute",    248, 980000),
]
KEYUP_UV = 1800000
POLL_MS = 100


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

    # ---- 1. saradc ----
    sar = find_by_path(root, "/saradc@fe720000")
    if sar is None:
        raise SystemExit("!! 飞牛 DTB 没有 /saradc@fe720000")
    old = sar.get_str("status") or "okay"
    sar.props = [(pn, pv) for pn, pv in sar.props if pn != "status"]

    # vref-supply：驱动强依赖，缺了会拿到 dummy regulator 然后 probe -EINVAL。
    # 原厂指向 /i2c@fdd40000/pmic@20/regulators/LDO_REG7 = 1.8V（名字 vcca_1v8）。
    # 飞牛 DTB 没有 PMIC regulators 子节点，但有等价的 /regulator-vcca-1v8（1.8V）。
    VREF = find_by_path(root, "/regulator-vcca-1v8")
    if VREF is None:
        raise SystemExit("!! 飞牛 DTB 没有 /regulator-vcca-1v8，找不到 1.8V 基准")
    vref_ph = VREF.get_u32("phandle")
    if vref_ph is None:
        raise SystemExit("!! /regulator-vcca-1v8 没有 phandle")
    had_vref = sar.get("vref-supply") is not None
    set_prop(sar, "vref-supply", u32(vref_ph))
    print("  saradc vref-supply = <0x%x> -> %s（%.2f V）%s" %
          (vref_ph, VREF.path(),
           (VREF.get_u32("regulator-min-microvolt") or 0) / 1e6,
           "（覆盖原有值）" if had_vref else "（新增）"))

    SAR = sar.get_u32("phandle")
    if SAR is None:
        SAR = alloc()
        set_prop(sar, "phandle", u32(SAR))
        print("  saradc 新分配 phandle=0x%x" % SAR)
    else:
        print("  saradc phandle=0x%x（已有）" % SAR)
    print("  saradc status: %s -> okay（删掉 status 属性）" % old)

    # ---- 2. adc-keys ----
    if find_by_path(root, "/adc-keys") is not None:
        raise SystemExit("!! /adc-keys 已存在，别重复跑")
    PH_KEYS = alloc()
    keys = mk("adc-keys", root, [
        ("compatible", s("adc-keys")),
        ("io-channels", u32(SAR, 0)),
        ("io-channel-names", s("buttons")),
        ("keyup-threshold-microvolt", u32(KEYUP_UV)),
        ("poll-interval", u32(POLL_MS)),
    ], phandle=PH_KEYS)
    for name, label, code, uv in KEYS:
        mk(name, keys, [
            ("label", s(label)),
            ("linux,code", u32(code)),
            ("press-threshold-microvolt", u32(uv)),
        ])
    print()
    print("新建 /adc-keys  phandle=0x%x" % PH_KEYS)
    print("  io-channels = <0x%x 0>  (saradc@fe720000)" % SAR)
    print("  keyup-threshold = %d µV (%.2f V), poll = %d ms" %
          (KEYUP_UV, KEYUP_UV / 1e6, POLL_MS))
    for name, label, code, uv in KEYS:
        print("  %-14s label=%-12s code=%-3d 阈值=%d µV (%.3f V)" %
              (name, '"%s"' % label, code, uv, uv / 1e6))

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
    n = find_by_path(r2, "/saradc@fe720000")
    st = n.get_str("status") if n else "?"
    good = n is not None and (st is None or st == "okay")
    ok &= good
    print("  %s /saradc@fe720000 status=%s" %
          ("✓" if good else "✗", st or "okay(默认)"))

    # vref 必须指向 1.8V 的 regulator，否则驱动 probe -EINVAL
    good = False
    if n is not None:
        vv = u32s(n.get("vref-supply"))
        t = pm2.get(vv[0]) if vv else None
        if t is not None and t.path() == "/regulator-vcca-1v8":
            mv = t.get_u32("regulator-min-microvolt") or 0
            good = mv == 1800000
            print("  %s vref-supply -> %s (%.2f V)" %
                  ("✓" if good else "✗", t.path(), mv / 1e6))
        else:
            print("  ✗ vref-supply 无效：%s" %
                  (t.path() if t else "<没有 vref-supply>"))
    ok &= good

    n = find_by_path(r2, "/adc-keys")
    good = n is not None and n.get("compatible") == b"adc-keys\x00"
    ok &= good
    print("  %s /adc-keys compatible" % ("✓" if good else "✗"))

    n = find_by_path(r2, "/adc-keys")
    if n:
        v = u32s(n.get("io-channels"))
        t = pm2.get(v[0]) if v else None
        good = t is not None and t.path() == "/saradc@fe720000"
        ok &= good
        print("  %s io-channels -> %s" %
              ("✓" if good else "✗", t.path() if t else "<无效>"))

    for name, label, code, uv in KEYS:
        k = find_by_path(r2, "/adc-keys/" + name)
        if k is None:
            print("  ✗ /adc-keys/%s 缺失" % name)
            ok = False
            continue
        c = k.get_u32("linux,code")
        u = k.get_u32("press-threshold-microvolt")
        good = c == code and u == uv
        ok &= good
        print("  %s %-14s code=%-3s 阈值=%s µV" %
              ("✓" if good else "✗", name, c, u))

    print()
    print("结果: %s" % ("全部通过" if ok else "有失败项"))
    print("已写出 %s" % outp)
    if not ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
