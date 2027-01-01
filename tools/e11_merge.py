#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""E11 RC6: offline only. Never open block devices, never overwrite files."""
import json
import re
import argparse
import hashlib
import os
from pathlib import Path
import struct
import sys
import zlib

START, A, B, C, END = 0x8000, 0x288000, 0x800000, 0xc00000, 0x2000000
FRONT = '3828d13762a2bf5cccebf7b992be2daf34ff05dbabf5e3b01544557a4eaba0a7'
REAR = '1c30f28f262898af24e1524ae7d9fc2c55817559117d57746c9c0c0506452445'
ROOT = Path(__file__).resolve().parent


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def read(p, sizes):
    require(p.is_file() and not p.is_symlink() and p.stat().st_size in sizes, '文件类型或长度不匹配: '+p.name)
    with p.open('rb') as f:
        data = f.read(max(sizes)+1)
    require(len(data) in sizes, '读取长度异常')
    return data


V, SLOT = 0x380000-START, 65536
BLANK = (bytes(SLOT), b'\xff'*SLOT)


def vendor(middle, partial=False):
    versions = {}
    for i in range(4):
        off = 0x380000-A+i*65536
        x = middle[off:off+65536]
        if x in (bytes(65536), b'\xff'*65536):
            continue
        tag, ver, nxt, n, used, free = struct.unpack_from('<4sI4H', x)
        require(tag == b'DVKR' and 0 < ver < 0xffffffff and ver not in versions and
                ver == int.from_bytes(x[-4:], 'little') and nxt == (i+1)%4 and
                0 < n <= 126 and used+free == 64504, 'Vendor 槽头尾或容量异常')
        items = {}
        cursor = 0
        for j in range(n):
            key, pos, size, _ = struct.unpack_from('<4H', x, 16+8*j)
            require(key not in items and pos == cursor and size and pos+size <= used, 'Vendor 条目异常')
            items[key] = x[1024+pos:1024+pos+size]
            cursor += (size+63) & ~63
        require(cursor == used, 'Vendor 目录异常')
        versions[ver] = (i, items, x)
    if partial:
        return versions
    require(versions, '无有效厂商数据，拒绝填零')
    latest = versions[max(versions)][1]
    require(len(latest.get(3, b'')) == 12 and latest.get(1) and
            len(latest.get(2, b'')) == len(latest.get(4, b'')) == 6, '身份记录不完整')
    return latest


def config(path):
    def unique(pairs):
        require(len(dict(pairs)) == len(pairs), '重复配置键')
        return dict(pairs)
    c = json.loads(read(path, range(1, 4097)).decode('utf-8-sig'), object_pairs_hook=unique)
    require(isinstance(c, dict) and {'sn', 'mac', 'cuie'} <= set(c) <=
            {'sn', 'mac', 'cuie', 'lan', 'lan2', 'wifi', 'bt'} and
            all(isinstance(v, str) for v in c.values()), '需要 sn/mac/cuie 字符串，可选 lan/lan2/wifi/bt')
    require(re.fullmatch('[A-Za-z0-9]{22}', c['sn']) and re.fullmatch('[0-9]{15}', c['cuie']), 'SN 或 CUIE 格式错误')
    for k in set(c)-{'sn', 'cuie'}:
        require(re.fullmatch(r'(?i:[a-f0-9]{12}|[a-f0-9]{2}([:-])[a-f0-9]{2}(?:\1[a-f0-9]{2}){4})', c[k]), 'MAC 格式错误: '+k)
        c[k] = bytes.fromhex(c[k].replace(':', '').replace('-', ''))
    require(c['mac'] in (c.get('lan'), c.get('lan2', c['mac'])), '背标 MAC 必须对应一个 LAN')
    return c


def recover(raw, c, derive, replace):
    versions = vendor(raw[A-START:B-START], partial=True)
    ver = max(versions, default=1)
    idx, items, original = versions.get(ver, (-1, {}, bytes(SLOT)))
    nxt = (idx+1) % 4
    off = V+nxt*SLOT
    require(raw[off:off+SLOT] in BLANK and ver < 0xfffffffe, '无空闲下一槽或版本溢出')
    require(not {1, 2, 3, 4} <= items.keys(), '基础身份完整，请用普通合成')
    require(original[-8:-4] == bytes(4), '未知 Vendor 校验字段，停止')
    for _, history, _ in versions.values():
        require(all(history[k] == items.get(k) for k in history.keys() & {1, 2, 3, 4, 38}),
                '历史槽存在不同身份记录，先人工核对')
    if 38 in items:
        require(items[38].startswith(c['cuie'].encode()+b'_'), 'CUIE 与 ID38 冲突')
    else:
        print('CUIE: format checked only; ID38 unavailable, not created')
    previous = items.get(3, b'')
    require(not previous or len(previous) == 12, '双 LAN 长度异常')
    lan = c.get('lan', previous[:6])
    lan2 = c.get('lan2', c['mac'])
    require(lan, '无第一组 LAN，必须指定 lan')
    require(not previous or lan == previous[:6], '已有 LAN1 冲突')
    if replace:
        require(len(versions) == 1 and idx == 0 and ver == 2 and set(items) == {3} and
                lan2 == c['mac'] and previous[6:] != lan2, '仅允许旧机单槽 V2 仅含双 LAN 时恢复 LAN2')
    else:
        require(not previous or lan2 == previous[6:], '已有 LAN2 冲突')
    values = {3: lan+lan2}
    for key, name, delta in [(2, 'wifi', -20000), (4, 'bt', 20000)]:
        val = c.get(name, items.get(key))
        if val is None:
            require(derive, '缺少 '+name+'，请手动指定或显式 --derive-radio')
            number = int.from_bytes(c['mac'], 'big')+delta
            require(0 < number < 2**48, '推算越界')
            val = number.to_bytes(6, 'big')
            print('Estimated, NOT verified:', name)
        values[key] = val
    macs = [lan, lan2, values[2], values[4]]
    require(len(set(macs)) == 4 and all(len(m) == 6 and m not in (bytes(6), b'\xff'*6)
            and (i == 3 or not m[0] & 1) for i, m in enumerate(macs)), 'MAC 无效或重复')
    values[1] = c['sn'].encode()+b'\0'
    slot = bytearray(original)
    used = struct.unpack_from('<H', slot, 12)[0]
    count = len(items)
    if replace:
        slot[1030:1036] = lan2
    for key, val in values.items():
        if key in items:
            require(items[key] == val or (key == 3 and replace), '已有身份冲突 ID '+str(key))
            continue
        require(count < 126 and used+64 <= 64504, '厂商槽空间不足')
        struct.pack_into('<4H', slot, 16+8*count, key, used, len(val), 0)
        slot[1024+used:1024+used+len(val)] = val
        count += 1
        used += 64
    struct.pack_into('<4sI4H', slot, 0, b'DVKR', ver+1, (nxt+1)%4, count, used, 64504-used)
    struct.pack_into('<I', slot, SLOT-4, ver+1)
    result = raw[:off]+slot+raw[off+SLOT:]
    require(vendor(result[A-START:B-START]) == {**items, **values}, '恢复记录回读异常')
    print('Vendor: new slot', nxt, 'version', ver+1, 'added IDs', sorted(values.keys()-items.keys()), 'replace LAN2:', replace)
    return result


def gpt(x):
    header = bytearray(x[512:604])
    require(header[:8] == b'EFI PART' and struct.unpack_from('<I', header, 12)[0] == 92, 'GPT 格式不符')
    crc = struct.unpack_from('<I', header, 16)[0]
    header[16:20] = bytes(4)
    lba, n, size, checksum = struct.unpack_from('<QIII', header, 72)
    require(zlib.crc32(header) == crc and lba == 2 and size == 128 and 3 <= n <= 128, 'GPT 头异常')
    table = x[1024:1024+n*size]
    require(zlib.crc32(table) == checksum, 'GPT 目录损坏')
    parts = []
    for i in range(n):
        e = table[i*size:(i+1)*size]
        if e[:16] != bytes(16):
            start, end = struct.unpack_from('<QQ', e, 32)
            require(end >= start, '分区范围异常')
            parts.append((start, end, e[56:].decode('utf-16le').rstrip('\0')))
    expected = [(i*8192, (i+1)*8192-1, name) for i, name in enumerate(
        ('security', 'uboot_a', 'uboot_b', 'trust_a', 'trust_b', 'misc', 'dtbo_a', 'dtbo_b'), 1)]
    require(parts and (min(parts)[0] == 65536 or (parts[:8] == expected and
            all(p[0] >= 73728 for p in parts[8:]))), '非支持的 GPT 布局')


def parse(raw, recovery=False):
    if len(raw) == END:
        gpt(raw)
        raw = raw[START:]
    require(len(raw) == END-START and b'\xcc'*512 not in raw, '长度错误或读盘填充异常')
    front, rear = raw[:A-START], raw[B-START:C-START]
    factory = sha(front) == '6e58e316092ff3e96e68e4048c22be61360d181b1606e0122ced2d5f9eca4222'
    rc1 = (sha(front), sha(rear)) == (
        '44bf3f9c00cf9679aea0fe2458488a5635d1826306d7c6b2b80e468def98f607',
        '028ca0d6109babfa788f6d95db36c56f78a3625af23f22df42dffc1c1fe18baa')
    if recovery and rc1:
        return raw
    if factory:
        require(sha(rear) == '0989376b84ace55f8849d60cc750bd6c915da56a8658f35ff78d17c4d6dcd26e' and
                raw[C-START:C-START+len(rear)] == rear, '原厂 FIT 副本不匹配')
    else:
        require((sha(front), sha(rear)) in {
            (FRONT, REAR), (FRONT, '648a5764d929a15a4a44e16b86112da6e1819e947fb312cfbd7ed063548693b4'),
            ('14c7e43544cbb11f69bb20a52bc1ac05e102b18c177ca725e022f15d035b78bf',
             'd4ccd7266d09cbfd32c6b7ba1bfb8387e699239f5a0003169b3be3513bbc95be')}, '未知或损坏的 IDB/FIT 组合，停止')
    if not recovery:
        vendor(raw[A-START:B-START])
    return raw


def compose(raw, folder=ROOT):
    front = read(folder/'front-idb.bin', [A-START])
    rear = read(folder/'rear-fit.bin', [C-B])
    require(sha(front) == FRONT and sha(rear) == REAR, '发布段摘要错误')
    result = front + raw[A-START:B-START] + rear + raw[C-START:]
    require(len(result) == END-START and result[A-START:B-START] == raw[A-START:B-START]
            and result[C-START:] == raw[C-START:], '保护区校验失败')
    return result


def main():
    p = argparse.ArgumentParser(description=__doc__)
    src = p.add_mutually_exclusive_group(required=True)
    src.add_argument('--backup', type=Path, help='本机前 32 MiB 或 LBA40 至 32 MiB 备份')
    src.add_argument('--data', type=Path, help='由 --extract 导出的本机专用数据文件')
    action = p.add_mutually_exclusive_group(required=True)
    action.add_argument('--check', action='store_true')
    action.add_argument('--extract', type=Path)
    action.add_argument('--out', type=Path)
    action.add_argument('--verify', type=Path, help='对比从 LBA 0x40 回读的 33521664 字节')
    p.add_argument('--sha256', help='独立确认的输入摘要，写文件或核对时必填')
    p.add_argument('--config', type=Path, help='本机背标 JSON；仅补缺，须配合 --backup')
    p.add_argument('--derive-radio', action='store_true', help='显式允许估算缺失的 WiFi/BT 地址')
    p.add_argument('--replace-legacy-lan2', action='store_true', help='仅旧 V2 单槽 LAN 布局，按背标修正 LAN2')
    a = p.parse_args()
    require(a.config or not (a.derive_radio or a.replace_legacy_lan2), '恢复选项需要 --config')
    require(not a.config or (a.backup and not a.extract), '恢复仅支持 --backup 和 check/out/verify')
    if a.backup:
        source = read(a.backup, [END, END-START])
        raw = parse(source, bool(a.config))
        if a.config:
            raw = recover(raw, config(a.config), a.derive_radio, a.replace_legacy_lan2)
    else:
        require(not a.extract, '只可从原备份提取')
        source = read(a.data, [40+B-A+END-C])
        require(source[:8] == b'E11DATA5' and hashlib.sha256(source[40:]).digest() == source[8:40], '数据文件损坏')
        body = source[40:]
        vendor(body[:B-A])
        raw = bytes(A-START)+body[:B-A]+bytes(C-B)+body[B-A:]
    if not a.check or a.sha256:
        require(a.sha256 and a.sha256.lower() == sha(source), '请先独立核对输入 --sha256')
    result = compose(raw)
    print('Input SHA256:', sha(source))
    print('LBA 0x40 / 0xFFC0 sectors SHA256:', sha(result))
    if a.check:
        return
    if a.verify:
        require(read(a.verify, [END-START]) == result, '回读不一致，切勿复位')
        print('Readback OK')
        return
    if a.extract:
        body = raw[A-START:B-START]+raw[C-START:]
        result = b'E11DATA5'+hashlib.sha256(body).digest()+body
    target = a.out or a.extract
    require(not target.exists() and not target.is_symlink() and not target.is_reserved(), '输出必须为新普通文件')
    os.umask(0o077)
    with target.open('xb') as f:
        f.write(result)
        f.flush()
        os.fsync(f.fileno())
    require(read(target, [len(result)]) == result, '输出回读失败，禁止使用')
    print('Private output:', target, len(result), sha(result))


if __name__ == '__main__':
    try:
        main()
    except (ValueError, OSError, struct.error) as e:
        sys.exit('STOP: '+str(e))
