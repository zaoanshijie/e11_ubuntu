#!/usr/bin/python3 -I
"""Read-only comparison for E11. No addresses or identifiers in output."""
import json
import re
import struct
import subprocess
from pathlib import Path


def decode(data):
    if len(data) != 4 * 65536:
        raise ValueError('short vendor read')
    slots = {}
    for i in range(4):
        x = data[i*65536:(i+1)*65536]
        if x in (bytes(65536), b'\xff'*65536):
            continue
        tag, version, nxt, count, used, free = struct.unpack_from('<4sI4H', x)
        if not (tag == b'DVKR' and 0 < version < 0xffffffff and version not in slots
                and version == int.from_bytes(x[-4:], 'little') and nxt == (i+1)%4
                and 0 < count <= 126 and used + free == 64504):
            raise ValueError('invalid vendor header')
        items = {}
        cursor = 0
        for j in range(count):
            key, pos, size, _ = struct.unpack_from('<4H', x, 16+8*j)
            if key in items or pos != cursor or not size or pos+size > used:
                raise ValueError('invalid vendor entry')
            items[key] = x[1024+pos:1024+pos+size]
            cursor += (size+63) & ~63
        if cursor != used:
            raise ValueError('invalid vendor length')
        slots[version] = items
    if not slots:
        raise ValueError('no vendor slot')
    v = slots[max(slots)]
    lan = v.get(3, b'')
    if len(lan) not in (0, 12):
        raise ValueError('unexpected LAN data')
    return max(slots), {'ID3.first': lan[:6], 'ID3.second': lan[6:],
                        'ID2.wifi': v.get(2), 'ID4.bt': v.get(4)}


def valid(x):
    return bool(x and len(x) == 6 and not x[0] & 1 and any(x))


def match(x, refs):
    if not valid(x):
        return None
    return [k for k, v in refs.items() if v == x]


def mac(text):
    if re.fullmatch(r'(?:[\da-fA-F]{2}:){5}[\da-fA-F]{2}', text):
        return bytes.fromhex(text.replace(':', ''))


def read(path):
    try:
        return path.read_bytes()
    except OSError:
        return b''


def command(args):
    try:
        return subprocess.check_output(args, stderr=subprocess.DEVNULL, timeout=8).decode(errors='replace')
    except (OSError, subprocess.SubprocessError):
        return ''


def efuse_check(text, cur, perm, vendor):
    # RTL8822ES logical EEPROM offset 0x16a; never print the map.
    left, sep, right = text.partition('\nHW eFuse Map\n')
    if not sep or 'Driver eFuse Map From HW' not in left or 'fail' in text.lower():
        raise ValueError('hardware map unavailable')
    def address(part):
        rows = [line.split()[1:] for line in part.splitlines() if line.startswith('0x160\t')]
        if len(rows) != 1 or len(rows[0]) != 16:
            raise ValueError('unexpected efuse row')
        data = bytes.fromhex(''.join(rows[0]))
        if len(data) != 16 or not valid(data[10:]):
            raise ValueError('invalid efuse data')
        return data[10:]
    hw = address(right)
    return {k: hw == x if valid(x) else None for k, x in
            [('cache', address(left)), ('current', cur), ('permanent', perm), ('ID2', vendor)]}


def main():
    import argparse
    parser = argparse.ArgumentParser()
    parser.add_argument('--efuse', action='store_true', help='read RTL8822ES hardware map (temporarily wakes WiFi)')
    args = parser.parse_args()
    with open('/dev/mmcblk0', 'rb', buffering=0) as f:
        f.seek(0x380000)
        version, refs = decode(f.read(262144))
    report = {'version': version, 'valid': {k: valid(v) for k, v in refs.items()}}
    for name in ('eth0', 'wlan0'):
        p = Path('/sys/class/net') / name
        if not p.exists():
            report[name] = None
            continue
        cur = mac(read(p/'address').decode().strip())
        perm = mac(command(['/usr/sbin/ethtool', '-P', name]).strip().split(' ')[-1])
        r = report[name] = {'current': match(cur, refs), 'permanent': match(perm, refs),
                            'same': cur == perm if valid(cur) and valid(perm) else None,
                            'assign_type': read(p/'addr_assign_type').decode().strip()}
        if name == 'eth0':
            for prop in ('mac-address', 'local-mac-address'):
                dt = read(p/'device/of_node'/prop)
                r[prop] = match(dt, refs)
                r[prop+'=current'] = dt == cur if valid(dt) and valid(cur) else None
        else:
            if args.efuse:
                if read(p/'device/vendor').strip().lower() != b'0x024c' or read(p/'device/device').strip().lower() != b'0xa822':
                    raise ValueError('unexpected SDIO device')
                data = read(Path('/proc/net/rtl88x2es/wlan0/efuse_map'))
                r['efuse_equals'] = efuse_check(data.decode('ascii'), cur, perm, refs['ID2.wifi'])
            param = read(Path('/sys/module/88x2es/parameters/rtw_initmac'))
            r['override'] = param.strip() not in (b'', b'(null)') if param else None
            log = command(['/usr/bin/dmesg'])
            init = re.findall(r'rtw_macaddr_cfg mac addr:([\da-fA-F:]{17})', log)
            r['init=current'] = mac(init[-1]) == cur if init and valid(cur) else None
            r['random_warning_seen'] = 'assign random MAC' in log if init else None
    report['bluetooth'] = None
    for hci in Path('/sys/class/bluetooth').glob('hci*'):
        if not re.fullmatch(r'hci[0-9]+', hci.name) or 'fe650000.serial' not in hci.resolve().parts:
            continue
        info = command(['/usr/bin/btmgmt', '-i', hci.name[3:], 'info'])
        found = re.findall(r'^\s*addr ([0-9a-fA-F:]{17}) version ', info, re.M)
        addr = mac(found[0]) if len(found) == 1 else None
        vendor = refs['ID4.bt']
        report['bluetooth'] = {'controller': hci.name,
                               'equals_ID4': addr == vendor if valid(addr) and valid(vendor) else None}
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
