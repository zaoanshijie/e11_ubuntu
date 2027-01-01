"""Offline checks for the E11 fixed-sector Linux lab profile."""
import hashlib
from pathlib import Path
import subprocess
import sys


def require(ok, why):
    if not ok:
        raise SystemExit(why)


fit, tee = map(Path, sys.argv[1:])
blob = fit.read_bytes()
require(blob[:4] == bytes.fromhex('d00dfeed') and len(blob) <= 2**21 and len(blob) % 512 == 0, 'FIT size/header')
base = (int.from_bytes(blob[4:8], 'big') + 511) & ~511
require(40 <= base < len(blob), 'FIT tree size')


def get(node, prop, fmt='s'):
    return subprocess.check_output(['fdtget', '-t', fmt, fit, node, prop], text=True).strip()


conf = '/configurations/conf'
require(get('/configurations', 'default') == 'conf', 'Default config')
require(get(conf, 'firmware') == 'atf-1' and get(conf, 'fdt') == 'fdt', 'Firmware/FDT')
loads = ['uboot'] + ['atf-%d' % i for i in range(2, 7)] + ['optee']
require(get(conf, 'loadables').split() == loads, 'Loadables')
names = subprocess.check_output(['fdtget', '-l', fit, '/images'], text=True).split()
require(sorted(names) == sorted(loads + ['atf-1', 'fdt']), 'Component set')
spans = []
for name in names:
    node = '/images/' + name
    start = base + int(get(node, 'data-offset', 'x'), 16)
    end = start + int(get(node, 'data-size', 'x'), 16)
    require(base <= start < end <= len(blob) and all(end <= a or b <= start for a, b in spans), 'Bad range: ' + name)
    spans.append((start, end))
    data = blob[start:end]
    digest = bytes(int(x, 16) for x in get(node + '/hash', 'value', 'bx').split())
    require(get(node + '/hash', 'algo') == 'sha256' and hashlib.sha256(data).digest() == digest, 'Bad hash: ' + name)
    if name == 'optee':
        require(get(node, 'load', 'x') == '8400000' and data == tee.read_bytes(), 'Wrong BL32')
    if name == 'uboot':
        orders = [x.rstrip() for x in data.split(b'\0') if x.startswith(b'boot_targets=')]
        require(orders == [b'boot_targets=usb0 mmc1 mmc0'], 'Wrong boot order')
        require(b'E11-ONCE: mmc0 first, request consumed' in data and b'if nvme dev 0' not in data, 'Wrong boot policy')
print('E11 Linux FIT: nine payloads verified, slot headroom:', 2**21 - len(blob))
