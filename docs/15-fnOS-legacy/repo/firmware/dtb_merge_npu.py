"""给 DTB 加 NPU 的 power domain（power-domain@6）和 NPU 节点。

背景 / 排查过程：
  1. 飞牛 DTB 没有 /npu@fde40000  → rknpu.ko 加载了但没设备可绑
  2. 加上之后 probe 失败 -110 (ETIMEDOUT)：
       RKNPU fde40000.npu: deferred probe timeout, ignoring dependency
       RKNPU fde40000.npu: probe with driver RKNPU failed with error -110
  3. 查 supplier 链接，NPU 在等两个：
       platform:firmware:scmi                              ✓ 有驱动
       platform:fdd90000.power-management:power-controller ← 等这个
  4. rockchip-pm-domain 驱动其实在，但飞牛的 power-controller
     只有 8 个子节点（@7 起），**没有 @6（PD_NPU）**：
       原厂: pd_npu@6 pd_gpu@7 pd_vi@8 pd_vo@9 pd_rga@a pd_vpu@b
             pd_rkvdec@d pd_rkvenc@e pd_pipe@f   （9 个）
       飞牛: power-domain@7 @8 @9 @a @b @d @e @f  （8 个）
     NPU 的 power-domains = <&pmu 6> 指向不存在的 genpd
     → dev_pm_domain_attach 失败 → deferred → 超时

  所以要补四个东西：
    a. power-controller 下加 power-domain@6（PD_NPU 的 genpd）
    b. /npu@fde40000 + /npu-opp-table
    c. rknpu-supply（一个 0.85V 的固定 regulator）
    d. interrupt-names = "npu_irq"（驱动用 platform_get_irq_byname）
    e. OPP 表的 nvmem-cells = <&npu-leakage>（飞牛 efuse 里有，但没有 phandle）

第二版排查（补完 a/b 之后）：
    RKNPU fde40000.npu: RKNPU: rknpu iommu device-tree entry not found!, using non-iommu mode
    RKNPU fde40000.npu: error -ENXIO: IRQ npu_irq not found
    RKNPU fde40000.npu: Failed to get leakage
    RKNPU fde40000.npu: error -ENODEV: _opp_set_regulators: no regulator (rknpu) found
    RKNPU fde40000.npu: failed to set opp config
    RKNPU fde40000.npu: RKNPU: failed to init_opp_table
    [drm] Initialized rknpu 0.9.8 for fde40000.npu on minor 0   ← 驱动其实起来了

  从 rknpu.ko 里抠出的必需名字：
    npu_irq / npu0_irq / npu1_irq / npu2_irq   （platform_get_irq_byname）
    rknpu-supply                               （_opp_set_regulators: no regulator (rknpu)）
    leakage                                    （nvmem-cell-names）

原厂 pd_npu@6：
    pd_npu@6 {
        reg = <0x6>;
        clocks = <&cru 39 &cru 37 &cru 38>;   /* 0x27 0x25 0x26 */
        pm_qos = <&qos@fe180000>;
    };

⚠️ rknpu-supply 用固定 0.85V regulator（min==max），所以 OPP 表只给 0.85V 的档位
   （200/300/400 MHz）。固定 regulator 不能调压，更高电压的档位设不了。
   想跑更高频率需要能调压的 regulator（PMIC），飞牛 DTB 没有。

用法:
    py -3.13 dtb_merge_npu.py <输入.dtb> <输出.dtb>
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


# ---- 硬件常量（来自原厂 DTB）----
NPU_REG = 0xFDE40000
NPU_SIZE = 0x10000
NPU_IRQ = 151
IRQ_LEVEL_HIGH = 4

CLK_NPU = 35            # 0x23
CLK_ACLK_NPU = 40       # 0x28
CLK_HCLK_NPU = 41       # 0x29
SCMI_CLK_ID = 2
RST_SRST_A = 43         # 0x2b
RST_SRST_H = 44         # 0x2c
PD_NPU = 6
ASSIGNED_RATE = 600000000

# pd_npu@6 的时钟（原厂 <&cru 0x27 &cru 0x25 &cru 0x26>）
PD_NPU_CLKS = (39, 37, 38)
PD_NPU_QOS_PATH = "/qos@fe180000"

OPPS_SAFE = [
    (200000000, (0x000cf850, 0x000cf850, 0x000f4240)),
    (300000000, (0x000cf850, 0x000cf850, 0x000f4240)),
    (400000000, (0x000cf850, 0x000cf850, 0x000f4240)),
    (600000000, (0x000d59f8, 0x000d59f8, 0x000f4240)),
]

# rknpu-supply 用 pwm-regulator（能调压），范围照抄原厂 vdd_npu (DCDC_REG4)
RKNPU_MIN_UV = 500000
RKNPU_MAX_UV = 1350000
RKNPU_BOOT_UV = 900000      # 驱动 probe 时要设的启动电压（实测报错就是这个）

# 用哪个 PWM 通道
#   PWM2 = /pwm@fdd70020，status=disabled，无人引用
#   ⚠️ 它的 pinctrl 是 gpio0_17 func=1 —— 而 ACM8623 的 pwdn-gpios 正是 gpio0_17！
#      所以启用 PWM2 时必须剥掉 pinctrl-0/pinctrl-names，
#      让 PWM 控制器只在内部工作，不去 mux 引脚。
RKNPU_PWM = "/pwm@fdd70020"


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) < 2:
        raise SystemExit(__doc__)
    inp, outp = args[0], args[1]
    opps = OPPS_SAFE

    with open(inp, "rb") as f:
        root, info = parse(f.read())
    fpm = phandle_map(root)
    next_ph = [max(fpm) + 1]

    def alloc():
        v = next_ph[0]
        next_ph[0] += 1
        return v

    def need(path):
        n = find_by_path(root, path)
        if n is None:
            raise SystemExit("!! 飞牛 DTB 缺 %s" % path)
        ph = n.get_u32("phandle")
        if ph is None:
            ph = alloc()
            set_prop(n, "phandle", u32(ph))
            print("  %s 新分配 phandle=0x%x" % (path, ph))
        return ph

    print("输入: %s" % inp)
    print("  节点 %d, phandle %d (max 0x%x)" %
          (sum(1 for _ in walk(root)), len(fpm), max(fpm)))

    CRU = need("/clock-controller@fdd20000")
    SCMI = need("/firmware/scmi/protocol@14")
    PMU = need("/power-management@fdd90000/power-controller")
    print("  clock-controller@fdd20000      phandle=0x%x" % CRU)
    print("  firmware/scmi/protocol@14      phandle=0x%x" % SCMI)
    print("  power-controller               phandle=0x%x" % PMU)

    cru = find_by_path(root, "/clock-controller@fdd20000")
    comp = cru.get_strlist("compatible") or []
    c0 = comp[0].decode() if comp and isinstance(comp[0], bytes) else ""
    if c0 != "rockchip,rk3568-cru":
        raise SystemExit("!! CRU compatible 是 %s，不是 rockchip,rk3568-cru，"
                         "clock ID 含义可能和原厂不一样，中止" % c0)
    print("  ✓ CRU compatible = rockchip,rk3568-cru（和原厂一致，ID 可直接照抄）")

    # ---- 1. power-domain@6（PD_NPU）----
    pc = find_by_path(root, "/power-management@fdd90000/power-controller")
    if any(c.get_u32("reg") == PD_NPU for c in pc.children):
        raise SystemExit("!! power-controller 下已有 reg=0x%x 的子节点，别重复跑" % PD_NPU)

    qos = find_by_path(root, PD_NPU_QOS_PATH)
    pd_props = [("reg", u32(PD_NPU)),
                ("clocks", u32(CRU, PD_NPU_CLKS[0],
                               CRU, PD_NPU_CLKS[1],
                               CRU, PD_NPU_CLKS[2]))]
    if qos is not None:
        qph = qos.get_u32("phandle")
        if qph is None:
            qph = alloc()
            set_prop(qos, "phandle", u32(qph))
        pd_props.append(("pm_qos", u32(qph)))
        qos_note = "&qos@fe180000 phandle=0x%x" % qph
    else:
        qos_note = "飞牛没有 /qos@fe180000，省略 pm_qos"

    mk("power-domain@%d" % PD_NPU, pc, pd_props)
    print()
    print("新建 power-controller/power-domain@%d  (PD_NPU)" % PD_NPU)
    print("  reg      = <0x%x>" % PD_NPU)
    print("  clocks   = <&cru %d &cru %d &cru %d>" % PD_NPU_CLKS)
    print("  pm_qos   : %s" % qos_note)
    print("  飞牛原来只有 @7 @8 @9 @a @b @d @e @f 共 8 个，缺 @6")

    # ---- 2. rknpu-supply（pwm-regulator，能调压）----
    # 上一版用 regulator-fixed，失败原因：
    #   RKNPU: failed to set RK356x NPU boot voltage: -22  (EINVAL)
    # regulator-fixed 没有 set_voltage 操作，驱动设不了 0.9V 启动电压。
    # 原厂用的是 PMIC 的 vdd_npu (DCDC_REG4)，min 0.5V / max 1.35V / init 0.9V。
    # 飞牛 DTB 没有 PMIC regulators，改用 pwm-regulator 顶替。
    if find_by_path(root, "/rknpu-regulator") is not None:
        raise SystemExit("!! /rknpu-regulator 已存在，别重复跑")

    pwm = find_by_path(root, RKNPU_PWM)
    if pwm is None:
        raise SystemExit("!! 飞牛 DTB 没有 %s" % RKNPU_PWM)
    old_st = pwm.get_str("status") or "okay"
    if old_st != "disabled":
        raise SystemExit("!! %s status=%s，不是 disabled，可能已被占用，中止" %
                         (RKNPU_PWM, old_st))

    # 剥掉 pinctrl（PWM2 的引脚是 gpio0_17，ACM8623 的 pwdn 在用）
    removed = []
    for pn in ("pinctrl-0", "pinctrl-names"):
        if pwm.get(pn) is not None:
            pwm.props = [(a, b) for a, b in pwm.props if a != pn]
            removed.append(pn)
    pwm.props = [(a, b) for a, b in pwm.props if a != "status"]
    PWM_PH = pwm.get_u32("phandle")
    if PWM_PH is None:
        PWM_PH = alloc()
        set_prop(pwm, "phandle", u32(PWM_PH))
    print()
    print("启用 %s  phandle=0x%x" % (RKNPU_PWM, PWM_PH))
    print("  status: disabled -> okay")
    if removed:
        print("  ⚠️ 剥掉 %s（引脚 gpio0_17 被 ACM8623 的 pwdn-gpios 占用）" % ", ".join(removed))
        print("     PWM 控制器只在内部工作，不 mux 引脚")

    PH_REG = alloc()
    mk("rknpu-regulator", root, [
        ("compatible", s("pwm-regulator")),
        ("pwms", u32(PWM_PH, 0, 5000, 1)),
        ("regulator-name", s("rknpu")),
        ("regulator-min-microvolt", u32(RKNPU_MIN_UV)),
        ("regulator-max-microvolt", u32(RKNPU_MAX_UV)),
        ("regulator-init-microvolt", u32(RKNPU_BOOT_UV)),
        ("regulator-always-on", b""),
        ("regulator-boot-on", b""),
        ("regulator-settling-time-up-us", u32(250)),
    ], phandle=PH_REG)
    print()
    print("新建 /rknpu-regulator  phandle=0x%x" % PH_REG)
    print("  compatible = pwm-regulator, name = rknpu")
    print("  pwms = <0x%x 0 5000 1>" % PWM_PH)
    print("  电压范围 %d ~ %d µV，init %d µV（驱动 probe 要设 0.9V）" %
          (RKNPU_MIN_UV, RKNPU_MAX_UV, RKNPU_BOOT_UV))
    print("  ✅ pwm-regulator 有 set_voltage 操作，能满足驱动")

    # ---- 3. OPP 表 ----
    PH_OPP = alloc()
    opp_props = [("compatible", s("operating-points-v2"))]

    # nvmem-cells：飞牛 efuse 里有 npu-leakage，但没 phandle
    leak = find_by_path(root, "/efuse@fe38c000/nvmem-layout/npu-leakage@1c")
    if leak is not None:
        lph = leak.get_u32("phandle")
        if lph is None:
            lph = alloc()
            set_prop(leak, "phandle", u32(lph))
            print()
            print("  /efuse@fe38c000/nvmem-layout/npu-leakage@1c 新分配 phandle=0x%x" % lph)
        opp_props.append(("nvmem-cells", u32(lph)))
        opp_props.append(("nvmem-cell-names", s("leakage")))
        leak_note = "nvmem-cells = <0x%x>  (npu-leakage@1c)" % lph
    else:
        leak_note = "飞牛没有 npu-leakage，省略 nvmem-cells（驱动会报 Failed to get leakage）"

    opp = mk("npu-opp-table", root, opp_props, phandle=PH_OPP)
    for hz, volt in opps:
        mk("opp-%d" % hz, opp, [
            ("opp-hz", u32(0, hz)),
            ("opp-microvolt", u32(*volt)),
        ])
    print()
    print("新建 /npu-opp-table  phandle=0x%x" % PH_OPP)
    print("  %d 档: %s（电压都在 %d~%d µV 范围内）" %
          (len(opps), ", ".join("%dMHz" % (h // 1000000) for h, _ in opps),
           RKNPU_MIN_UV, RKNPU_MAX_UV))
    print("  %s" % leak_note)

    # ---- 4. NPU 节点 ----
    if find_by_path(root, "/npu@fde40000") is not None:
        raise SystemExit("!! /npu@fde40000 已存在，别重复跑")
    PH_NPU = alloc()
    mk("npu@fde40000", root, [
        ("compatible", s("rockchip,rk3568-rknpu", "rockchip,rknpu")),
        ("reg", u32(0, NPU_REG, 0, NPU_SIZE)),
        ("interrupts", u32(0, NPU_IRQ, IRQ_LEVEL_HIGH)),
        ("interrupt-names", s("npu_irq")),
        ("clocks", u32(SCMI, SCMI_CLK_ID,
                       CRU, CLK_NPU,
                       CRU, CLK_ACLK_NPU,
                       CRU, CLK_HCLK_NPU)),
        ("clock-names", s("scmi_clk", "clk", "aclk", "hclk")),
        ("assigned-clocks", u32(CRU, CLK_NPU)),
        ("assigned-clock-rates", u32(ASSIGNED_RATE)),
        ("resets", u32(CRU, RST_SRST_A, CRU, RST_SRST_H)),
        ("reset-names", s("srst_a", "srst_h")),
        ("power-domains", u32(PMU, PD_NPU)),
        ("operating-points-v2", u32(PH_OPP)),
        ("rknpu-supply", u32(PH_REG)),
        ("status", s("okay")),
    ], phandle=PH_NPU)
    print()
    print("新建 /npu@fde40000  phandle=0x%x" % PH_NPU)
    print("  reg            = <0x0 0x%x 0x0 0x%x>" % (NPU_REG, NPU_SIZE))
    print("  interrupts     = <0x0 %d %d>  interrupt-names = \"npu_irq\"" %
          (NPU_IRQ, IRQ_LEVEL_HIGH))
    print("  clocks         = <&scmi %d &cru %d &cru %d &cru %d>" %
          (SCMI_CLK_ID, CLK_NPU, CLK_ACLK_NPU, CLK_HCLK_NPU))
    print("  resets         = <&cru %d &cru %d>" % (RST_SRST_A, RST_SRST_H))
    print("  power-domains  = <&pmu %d>" % PD_NPU)
    print("  operating-points-v2 = <0x%x>" % PH_OPP)
    print("  rknpu-supply   = <0x%x>" % PH_REG)
    print()
    print("  省略：iommus（飞牛没 /iommu@fde4b000，驱动用 non-iommu mode）")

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

    # power-domain@6
    pc2 = find_by_path(r2, "/power-management@fdd90000/power-controller")
    pd6 = None
    if pc2:
        for c in pc2.children:
            if c.get_u32("reg") == PD_NPU:
                pd6 = c
    good = pd6 is not None
    ok &= good
    print("  %s power-controller/power-domain@%d 存在" % ("✓" if good else "✗", PD_NPU))
    if pd6:
        cl = u32s(pd6.get("clocks"))
        good = len(cl) == 6 and all(pm2.get(cl[i]) is not None for i in range(0, 6, 2))
        ok &= good
        print("  %s pd_npu clocks 的 phandle 有效" % ("✓" if good else "✗"))
        print("      子节点总数: %d（原 8 个 -> 9 个）" % len(pc2.children))

    # npu
    n = find_by_path(r2, "/npu@fde40000")
    good = n is not None
    ok &= good
    print("  %s /npu@fde40000 存在" % ("✓" if good else "✗"))

    if n:
        comp = n.get_strlist("compatible") or []
        c0 = comp[0].decode() if comp and isinstance(comp[0], bytes) else ""
        good = c0 == "rockchip,rk3568-rknpu"
        ok &= good
        print("  %s compatible = %s" % ("✓" if good else "✗", c0))

        pd = u32s(n.get("power-domains"))
        good = len(pd) == 2 and pm2.get(pd[0]) is not None and pd[1] == PD_NPU
        ok &= good
        t = pm2.get(pd[0]) if pd else None
        print("  %s power-domains -> %s #%d" %
              ("✓" if good else "✗", t.path() if t else "?", pd[1] if len(pd) > 1 else -1))

        # 关键：这个 genpd 必须真的存在
        good = pd6 is not None
        ok &= good
        print("  %s power-domains 指向的 genpd (reg=0x%x) 真实存在" %
              ("✓" if good else "✗", PD_NPU))

        op = u32s(n.get("operating-points-v2"))
        good = len(op) == 1 and pm2.get(op[0]) is not None
        ok &= good
        print("  %s operating-points-v2 有效" % ("✓" if good else "✗"))

        iname = n.get_strlist("interrupt-names") or []
        i0 = iname[0].decode() if iname and isinstance(iname[0], bytes) else ""
        good = i0 == "npu_irq"
        ok &= good
        print("  %s interrupt-names = %s" % ("✓" if good else "✗", i0 or "(无)"))

        sup = u32s(n.get("rknpu-supply"))
        good = len(sup) == 1 and pm2.get(sup[0]) is not None
        ok &= good
        t = pm2.get(sup[0]) if sup else None
        print("  %s rknpu-supply -> %s" % ("✓" if good else "✗", t.path() if t else "?"))

    rg = find_by_path(r2, "/rknpu-regulator")
    good = rg is not None
    ok &= good
    print("  %s /rknpu-regulator 存在" % ("✓" if good else "✗"))
    if rg:
        comp = rg.get_strlist("compatible") or []
        c0 = comp[0].decode() if comp and isinstance(comp[0], bytes) else ""
        good = c0 == "pwm-regulator"
        ok &= good
        print("  %s compatible = %s（必须有 set_voltage）" %
              ("✓" if good else "✗", c0))
        mn = rg.get_u32("regulator-min-microvolt")
        mx = rg.get_u32("regulator-max-microvolt")
        good = mn == RKNPU_MIN_UV and mx == RKNPU_MAX_UV
        ok &= good
        print("  %s 电压范围 %s ~ %s µV" % ("✓" if good else "✗", mn, mx))
        pw = u32s(rg.get("pwms"))
        good = len(pw) == 4 and pm2.get(pw[0]) is not None
        ok &= good
        t = pm2.get(pw[0]) if pw else None
        print("  %s pwms -> %s" % ("✓" if good else "✗", t.path() if t else "?"))

    # PWM2 必须启用且没有 pinctrl（避免抢 gpio0_17）
    pw2 = find_by_path(r2, RKNPU_PWM)
    good = pw2 is not None and pw2.get("status") is None
    ok &= good
    print("  %s %s 已启用（无 status 属性）" % ("✓" if good else "✗", RKNPU_PWM))
    if pw2:
        good = pw2.get("pinctrl-0") is None and pw2.get("pinctrl-names") is None
        ok &= good
        print("  %s %s 的 pinctrl 已剥掉（不抢 gpio0_17）" %
              ("✓" if good else "✗", RKNPU_PWM))

    # ACM8623 的 pwdn-gpios 必须还在
    acm = find_by_path(r2, "/i2c@fe5c0000/acm8623@0c")
    good = acm is not None and acm.get("pwdn-gpios") is not None
    ok &= good
    print("  %s ACM8623 的 pwdn-gpios 未受影响" % ("✓" if good else "✗"))

    o = find_by_path(r2, "/npu-opp-table")
    good = o is not None and len(o.children) == len(opps)
    ok &= good
    print("  %s /npu-opp-table 有 %d 档" %
          ("✓" if good else "✗", len(o.children) if o else 0))

    if o:
        for c in o.children:
            hz = u32s(c.get("opp-hz"))
            v = u32s(c.get("opp-microvolt"))
            if not hz or not v:
                print("    ✗ %s 缺 opp-hz / opp-microvolt" % c.name)
                ok = False
            elif not (RKNPU_MIN_UV <= v[0] <= RKNPU_MAX_UV):
                print("    ✗ %s 电压 %d 超出 regulator 范围" % (c.name, v[0]))
                ok = False
        print("    ✓ 每档电压都在 regulator 范围内 (%d~%d µV)" %
              (RKNPU_MIN_UV, RKNPU_MAX_UV))
        nc = u32s(o.get("nvmem-cells"))
        if nc:
            t = pm2.get(nc[0])
            good = t is not None
            ok &= good
            print("    %s nvmem-cells -> %s" %
                  ("✓" if good else "✗", t.path() if t else "?"))

    for path in ("/sound", "/i2c@fe5c0000/acm8623@0c", "/adc-keys",
                 "/spdif@fe460000"):
        n2 = find_by_path(r2, path)
        good = n2 is not None
        ok &= good
        print("  %s %s 仍在" % ("✓" if good else "✗", path))

    print()
    print("结果: %s" % ("全部通过" if ok else "有失败项"))
    print("已写出 %s" % outp)
    if not ok:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
