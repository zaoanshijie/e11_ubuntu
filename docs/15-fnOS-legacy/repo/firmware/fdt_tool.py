"""FDT (Flattened Device Tree) 解析 / 反编译工具。

用法:
    py -3.13 fdt_tool.py info    <dtb>
    py -3.13 fdt_tool.py dts     <dtb> [输出.dts]
    py -3.13 fdt_tool.py find    <dtb> <关键字>       # 找包含关键字的节点路径
    py -3.13 fdt_tool.py node    <dtb> <节点路径>      # 打印某节点的 DTS
    py -3.13 fdt_tool.py grep    <dtb> <正则>          # 在 DTS 里 grep
    py -3.13 fdt_tool.py phmap   <dtb>                 # 列出全部 phandle -> 节点路径
    py -3.13 fdt_tool.py resolve <dtb> <phandle>...    # 解析指定 phandle 指向谁
    py -3.13 fdt_tool.py pack    <dtb> <输出.dtb>      # 往返校验（解析->序列化->再解析）
"""
import struct
import sys
import re

FDT_BEGIN_NODE = 0x1
FDT_END_NODE = 0x2
FDT_PROP = 0x3
FDT_NOP = 0x4
FDT_END = 0x9


class Node:
    __slots__ = ("name", "props", "children", "parent")

    def __init__(self, name, parent=None):
        self.name = name
        self.props = []          # [(name, bytes)]
        self.children = []
        self.parent = parent

    def path(self):
        if self.parent is None:
            return "/"
        p = self.parent.path()
        if p == "/":
            return "/" + self.name
        return p + "/" + self.name

    def child(self, name):
        for c in self.children:
            if c.name == name:
                return c
        return None

    def get(self, prop):
        for n, v in self.props:
            if n == prop:
                return v
        return None

    def get_str(self, prop):
        v = self.get(prop)
        if v is None:
            return None
        return v.rstrip(b"\x00").decode("utf-8", "replace")

    def get_strlist(self, prop):
        v = self.get(prop)
        if v is None:
            return None
        return [s for s in v.split(b"\x00") if s]

    def get_u32(self, prop, default=None):
        v = self.get(prop)
        if v is None or len(v) < 4:
            return default
        return struct.unpack_from(">I", v, 0)[0]


def parse(data):
    if data[:4] != b"\xd0\x0d\xfe\xed":
        raise SystemExit("不是 FDT (magic 不对)")
    (totalsize, off_struct, off_strings, off_rsvmap,
     version, last_comp, boot_cpuid, size_strings, size_struct) = struct.unpack_from(">9I", data, 4)
    info = dict(totalsize=totalsize, version=version, boot_cpuid=boot_cpuid)

    strings = data[off_strings:off_strings + size_strings]
    # 保留 mem_rsvmap，否则写回会丢
    rsv = []
    p = off_rsvmap
    while True:
        a, s = struct.unpack_from(">QQ", data, p)
        p += 16
        if a == 0 and s == 0:
            break
        rsv.append((a, s))
    info["rsvmap"] = rsv
    info["last_comp"] = last_comp

    pos = off_struct
    end = off_struct + size_struct
    root = None
    stack = []
    cur = None

    def name_at(off):
        e = strings.find(b"\x00", off)
        return strings[off:e].decode("utf-8", "replace")

    while pos < end:
        tok = struct.unpack_from(">I", data, pos)[0]
        pos += 4
        if tok == FDT_BEGIN_NODE:
            e = data.find(b"\x00", pos)
            nm = data[pos:e].decode("utf-8", "replace")
            pos = e + 1
            pos = (pos + 3) & ~3
            n = Node(nm, cur)
            if cur is None:
                root = n
            else:
                cur.children.append(n)
            stack.append(n)
            cur = n
        elif tok == FDT_END_NODE:
            stack.pop()
            cur = stack[-1] if stack else None
        elif tok == FDT_PROP:
            plen, nameoff = struct.unpack_from(">II", data, pos)
            pos += 8
            val = data[pos:pos + plen]
            pos += plen
            pos = (pos + 3) & ~3
            cur.props.append((name_at(nameoff), val))
        elif tok == FDT_NOP:
            continue
        elif tok == FDT_END:
            break
        else:
            raise SystemExit("未知 token %d @ %d" % (tok, pos - 4))
    return root, info


# ---------------------------------------------------------------- 输出
def fmt_value(v):
    if not v:
        return "<empty>"
    # 字符串列表？（要求切分后至少有一个非空片段，且全部是可见 ASCII）
    if v[-1:] == b"\x00":
        parts = [p for p in v.split(b"\x00") if p != b""]
        if parts and all(all(32 <= c < 127 for c in p) for p in parts):
            return ", ".join('"%s"' % p.decode("utf-8", "replace") for p in parts)
    # 全是可见 ASCII？
    if all(32 <= c < 127 for c in v):
        return '"%s"' % v.decode("utf-8", "replace")
    # u32 数组
    if len(v) % 4 == 0:
        return "<" + " ".join("0x%08x" % x for x in struct.unpack(">%dI" % (len(v) // 4), v)) + ">"
    return "[" + " ".join("%02x" % c for c in v) + "]"


def to_dts(node, indent=0, out=None):
    if out is None:
        out = []
    pad = "\t" * indent
    if node.parent is None:
        out.append("/ {")
    else:
        out.append("%s%s {" % (pad, node.name if node.name else "/"))
    for n, v in node.props:
        out.append("%s\t%s = %s;" % (pad, n, fmt_value(v)))
    for c in node.children:
        to_dts(c, indent + 1, out)
    out.append("%s};" % pad)
    return out


def walk(node):
    yield node
    for c in node.children:
        yield from walk(c)


def find_by_path(root, path):
    if path in ("/", ""):
        return root
    cur = root
    for seg in path.strip("/").split("/"):
        nxt = cur.child(seg)
        if nxt is None:
            return None
        cur = nxt
    return cur


# ---------------------------------------------------------------- phandle
def phandle_map(root):
    """phandle 数值 -> 节点。优先 phandle，其次 linux,phandle。"""
    m = {}
    for n in walk(root):
        v = n.get_u32("phandle")
        if v is None:
            v = n.get_u32("linux,phandle")
        if v is not None and v not in m:
            m[v] = n
    return m


def max_phandle(root):
    m = phandle_map(root)
    return max(m) if m else 0


# ---------------------------------------------------------------- 序列化
def serialize(root, info):
    """Node 树 -> FDT 二进制。字符串表重建，属性顺序保持原样。"""
    strings = bytearray()
    stroff = {}

    def get_stroff(name):
        if name in stroff:
            return stroff[name]
        off = len(strings)
        strings.extend(name.encode("utf-8") + b"\x00")
        stroff[name] = off
        return off

    sb = bytearray()

    def align4(b):
        while len(b) % 4:
            b.append(0)

    def emit(n):
        sb.extend(struct.pack(">I", FDT_BEGIN_NODE))
        sb.extend(n.name.encode("utf-8") + b"\x00")
        align4(sb)
        for pn, pv in n.props:
            sb.extend(struct.pack(">III", FDT_PROP, len(pv), get_stroff(pn)))
            sb.extend(pv)
            align4(sb)
        for c in n.children:
            emit(c)
        sb.extend(struct.pack(">I", FDT_END_NODE))

    emit(root)
    sb.extend(struct.pack(">I", FDT_END))

    rsv = bytearray()
    for a, s in info.get("rsvmap", []):
        rsv.extend(struct.pack(">QQ", a, s))
    rsv.extend(struct.pack(">QQ", 0, 0))          # 终止项

    HDR = 40
    off_rsvmap = HDR                              # 40 是 8 的倍数，rsvmap 要求 8 对齐
    off_struct = off_rsvmap + len(rsv)
    off_strings = off_struct + len(sb)
    align4(strings)
    totalsize = off_strings + len(strings)

    hdr = struct.pack(">10I",
                      0xD00DFEED, totalsize, off_struct, off_strings, off_rsvmap,
                      17, info.get("last_comp", 16), info.get("boot_cpuid", 0),
                      len(strings), len(sb))
    return bytes(hdr) + bytes(rsv) + bytes(sb) + bytes(strings)


# ---------------------------------------------------------------- 命令
def cmd_info(data):
    root, info = parse(data)
    print("FDT 大小   : %d B" % info["totalsize"])
    print("版本       : %d" % info["version"])
    print("boot_cpuid : %d" % info["boot_cpuid"])
    print("顶层节点   : %d" % len(root.children))
    print("总节点数   : %d" % sum(1 for _ in walk(root)))
    print()
    print("顶层节点列表:")
    for c in root.children:
        print("    %s" % (c.name if c.name else "/"))


def cmd_dts(data, outfile=None):
    root, _ = parse(data)
    lines = to_dts(root)
    txt = "\n".join(lines) + "\n"
    if outfile:
        with open(outfile, "w", encoding="utf-8") as f:
            f.write(txt)
        print("已写出 %s  (%d 行)" % (outfile, len(lines)))
    else:
        sys.stdout.write(txt)


def cmd_find(data, kw):
    root, _ = parse(data)
    kw_l = kw.lower()
    hits = []
    for n in walk(root):
        hay = n.path().lower()
        for pn, pv in n.props:
            hay += " " + pn.lower()
            try:
                hay += " " + pv.decode("utf-8", "replace").lower()
            except Exception:
                pass
        if kw_l in hay:
            hits.append(n)
    print("匹配 %d 个节点:" % len(hits))
    for n in hits:
        print("    %s" % n.path())
    return hits


def cmd_node(data, path):
    root, _ = parse(data)
    n = find_by_path(root, path)
    if n is None:
        raise SystemExit("找不到节点 %s" % path)
    for line in to_dts(n):
        print(line)


def cmd_grep(data, pat):
    root, _ = parse(data)
    lines = to_dts(root)
    rx = re.compile(pat, re.I)
    for i, ln in enumerate(lines, 1):
        if rx.search(ln):
            print("%5d: %s" % (i, ln))


def cmd_phmap(data):
    root, _ = parse(data)
    m = phandle_map(root)
    print("共 %d 个 phandle，最大值 0x%x" % (len(m), max(m) if m else 0))
    for v in sorted(m):
        print("    0x%02x (%3d)  ->  %s" % (v, v, m[v].path()))


def cmd_resolve(data, vals):
    root, _ = parse(data)
    m = phandle_map(root)
    for s in vals:
        v = int(s, 0)
        n = m.get(v)
        if n is None:
            print("    0x%02x (%3d)  ->  <无此 phandle>" % (v, v))
        else:
            print("    0x%02x (%3d)  ->  %s" % (v, v, n.path()))
            for pn, pv in n.props:
                if pn in ("compatible", "reg", "status", "clock-names"):
                    print("          %s = %s" % (pn, fmt_value(pv)))


def cmd_pack(data, outfile):
    """往返：解析 -> 序列化 -> 再解析，校验语义一致。"""
    root, info = parse(data)
    out = serialize(root, info)
    with open(outfile, "wb") as f:
        f.write(out)
    root2, info2 = parse(out)

    def sig(n):
        return (n.path(),
                tuple((pn, pv) for pn, pv in n.props),
                tuple(sig(c) for c in n.children))

    same = sig(root) == sig(root2)
    print("原大小 %d B  ->  新大小 %d B" % (len(data), len(out)))
    print("节点数 %d -> %d" % (sum(1 for _ in walk(root)), sum(1 for _ in walk(root2))))
    print("phandle 数 %d -> %d" % (len(phandle_map(root)), len(phandle_map(root2))))
    print("rsvmap 项 %d -> %d" % (len(info["rsvmap"]), len(info2["rsvmap"])))
    print("语义一致: %s" % ("是" if same else "否 !!"))
    if not same:
        raise SystemExit("往返校验失败，别用这个输出")
    print("已写出 %s" % outfile)


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    cmd = sys.argv[1]
    with open(sys.argv[2], "rb") as f:
        data = f.read()
    if cmd == "info":
        cmd_info(data)
    elif cmd == "dts":
        cmd_dts(data, sys.argv[3] if len(sys.argv) > 3 else None)
    elif cmd == "find":
        cmd_find(data, sys.argv[3])
    elif cmd == "node":
        cmd_node(data, sys.argv[3])
    elif cmd == "grep":
        cmd_grep(data, sys.argv[3])
    elif cmd == "phmap":
        cmd_phmap(data)
    elif cmd == "resolve":
        cmd_resolve(data, sys.argv[3:])
    elif cmd == "pack":
        cmd_pack(data, sys.argv[3])
    else:
        raise SystemExit(__doc__)


if __name__ == "__main__":
    main()
