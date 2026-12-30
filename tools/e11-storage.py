#!/usr/bin/python3 -I
"""Read-only E11 inventory and layout checks. No installation backend."""
import argparse
import json
import os
import platform
import subprocess
import sys
from pathlib import Path

BOARD = 'chinaunicom,aiunibox-e11'
EMMC = 'mmcblk0'
MIB = 1 << 20
FIELDS = 'KNAME,PKNAME,TYPE,TRAN,MAJ:MIN,RO,LOG-SEC,SIZE,START,PTTYPE,PARTUUID,UUID,LABEL,FSTYPE,MOUNTPOINTS'


def collect():
    dt = Path('/proc/device-tree')
    devices = json.loads(subprocess.check_output(
        ['/usr/bin/lsblk', '--bytes', '--json', '--list', '--output', FIELDS],
        env={'PATH': '/usr/sbin:/usr/bin:/sbin:/bin', 'LC_ALL': 'C'}, timeout=15))['blockdevices']
    dev = os.stat('/').st_dev
    root_id = f'{os.major(dev)}:{os.minor(dev)}'
    for disk in devices:
        sysdir = Path('/sys/class/block') / disk['kname']
        if disk['kname'] == EMMC:
            disk['card'] = (sysdir/'device/type').read_text().strip()
        if disk['kname'] == EMMC or disk['pkname'] == EMMC:
            disk['holders'] = [p.name for p in (sysdir/'holders').iterdir()]
    roots = [d for d in devices if d['maj:min'] == root_id]
    if len(roots) != 1:
        raise ValueError('cannot identify unique root device')
    root = roots[0]
    parent = next((d for d in devices if d['kname'] == root['pkname']), {})
    return dict(model=(dt/'model').read_text().rstrip('\0'),
                compatible=(dt/'compatible').read_text().rstrip('\0').split('\0'),
                kernel=platform.release(), os=platform.freedesktop_os_release()['PRETTY_NAME'],
                root=root['kname'], transport=parent.get('tran'), devices=devices)


def check(state):
    def require(ok, why):
        if not ok:
            raise ValueError(why)
    require(BOARD in state['compatible'], 'not E11')
    rows = state['devices']
    dev = {d['kname']: d for d in rows}
    require(len(dev) == len(rows), 'ambiguous device names')
    root = dev[state['root']]
    src = root['pkname']
    require(src and src != EMMC and dev[src]['tran'] == 'usb' and root['type'] == 'part', 'root must be USB')
    require(EMMC in dev and dev[EMMC].get('card') == 'MMC', 'missing eMMC')
    parts = {}
    for disk, starts, tag, base in [(src, [2048, 780288], 'e11b00a0', 10),
                                    (EMMC, [65536, 876544, 21981184], 'e11b0070', 0)]:
        d = dev[disk]
        require(d['type'] == 'disk' and d['pttype'] == 'gpt' and d['log-sec'] == 512, disk + ': expected GPT/512')
        children = [p for p in rows if p['pkname'] == disk]
        require(len(children) == len(starts), disk + ': partition count')
        if disk == EMMC:
            for p in [d] + children:
                require(p['ro'] is False and not any(p['mountpoints']) and not p['holders'], p['kname'] + ': busy or read-only')
        parts[disk] = []
        for i, start in enumerate(starts, 1):
            name = disk + ('p' if disk[-1].isdigit() else '') + str(i)
            require(name in dev, 'missing ' + name)
            p = dev[name]
            require(p['pkname'] == disk and p['type'] == 'part' and p['start'] == start, name + ': wrong layout')
            end = start * 512 + p['size']
            require(p['size'] > 0 and end <= d['size'] - 33*512, name + ': out of bounds')
            if i == 1:
                # E11 leaves 16 MiB between eMMC p1 and p2. Never include it in p1.
                require(p['size'] == 380 * MIB, name + ': unexpected boot size')
            elif i < len(starts):
                require(end + MIB == starts[i] * 512, name + ': expected 1 MiB gap before p3')
            require(p['fstype'] == 'ext4', name + ': not ext4')
            for field, expected in [('uuid', f'{tag}-0000-4000-8000-{i:012d}'),
                                    ('partuuid', f'0e11{base+i:04d}-0000-4000-8000-{tag}{i:04d}')]:
                require(p[field] == expected and sum(r[field] == expected for r in rows) == 1,
                        name + ': wrong or duplicate ' + field)
            parts[disk].append(p)
    require(root == parts[src][1], 'USB root is not p2')
    require(parts[src][1]['size'] <= parts[EMMC][1]['size'], 'USB root partition larger than target')
    return [f"{a['kname']} -> {b['kname']} ({b['size']//MIB} MiB)" for a,b in zip(parts[src], parts[EMMC])]


def resources(disk, targets, source='/'):
    """Read-only checks. Refuse even a recoverable GPT or ext4 inconsistency."""
    env = {'PATH': '/usr/sbin:/usr/bin:/sbin:/bin', 'LC_ALL': 'C'}
    def read(*cmd):
        return subprocess.check_output(cmd, env=env, stderr=subprocess.STDOUT,
                                       text=True, timeout=45)
    report = read('sgdisk', '-v', disk).strip()
    if not report.startswith('No problems found.'):
        raise ValueError('GPT requires review: ' + report[:180])
    fs = os.statvfs(source)
    usage = (fs.f_blocks - fs.f_bfree) * fs.f_frsize
    inodes = fs.f_files - fs.f_ffree
    for target in targets:
        fields = dict(line.split(':', 1) for line in read('dumpe2fs', '-h', target).splitlines() if ':' in line)
        if fields['Filesystem state'].strip() != 'clean':
            raise ValueError(target + ': unclean filesystem')
        block = int(fields['Block size'])
        capacity = int(fields['Block count']) * block
        if capacity > int(read('blockdev', '--getsize64', target)):
            raise ValueError(target + ': filesystem exceeds partition')
    usable = capacity - int(fields['Reserved block count']) * block
    if usage + max(512*MIB, usage//10) > usable or inodes + 8192 > int(fields['Inode count']):
        raise ValueError('insufficient root partition capacity or inodes')
    return dict(gpt_ok=True, used_mib=usage//MIB, used_inodes=inodes,
                target_mib=usable//MIB, target_inodes=int(fields['Inode count']))


def main():
    install = Path(sys.argv[0]).name == 'e11-install'
    parser = argparse.ArgumentParser(description='Read-only E11 storage inspection', allow_abbrev=False)
    if install:
        parser.add_argument('--check', required=True, action='store_true', help='layout only; never writes')
    parser.add_argument('--json', action='store_true')
    args = parser.parse_args()
    try:
        if install and os.geteuid() != 0:
            raise ValueError('run with sudo')
        data = collect()
        if install:
            plan = check(data)
            stats = resources('/dev/mmcblk0', ['/dev/mmcblk0p1', '/dev/mmcblk0p2'])
            data = dict(layout_ok=True, read_only=True, plan=plan, resources=stats,
                        protected=['GPT', 'bootloader', 'mmcblk0p3'])
        if args.json:
            print(json.dumps(data))
        elif install:
            print('READ ONLY: layout check passed; no installation performed')
            print(*data['plan'], sep='\n')
            print('Protected: GPT, bootloader, mmcblk0p3')
        else:
            print(data['model'], data['os'], data['kernel'], sep=' | ')
            print(f"Root: /dev/{data['root']} ({data['transport']})")
            for d in data['devices']:
                if d['type'] == 'part':
                    print(d['kname'], d['size']//MIB, 'MiB', d['label'] or '-', d['uuid'] or '-',
                          ','.join(filter(None, d['mountpoints'])) or 'unmounted')
    except (OSError, subprocess.SubprocessError, ValueError, KeyError, TypeError) as exc:
        print(json.dumps({'error': str(exc)}) if args.json else 'REFUSED: ' + str(exc), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
