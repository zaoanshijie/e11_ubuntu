#!/usr/bin/env python3
"""E11 temporary LAN2 trial. Run from a trusted directory using system Python."""
import argparse
import fcntl
import json
import os
from pathlib import Path
import subprocess
import sys
import uuid

sys.path.insert(0, str(Path(__file__).resolve().parent))
from e11_mac_audit import decode, valid, mac, read

NET = Path('/sys/class/net/eth0')
NM = '/usr/bin/nmcli'


def check(ok, msg):
    if not ok:
        raise ValueError(msg)


def select(refs, cur, perm, dt, others):
    first, second = refs['ID3.first'], refs['ID3.second']
    check(valid(first) and first == cur == perm == dt, 'unexpected LAN1 baseline')
    check(valid(second) and not second[0] & 2, 'LAN2 must be global unicast')
    check(second not in [first, refs['ID2.wifi'], refs['ID4.bt'], *others], 'local address collision')
    return second


def run(*args):
    p = subprocess.run(args, capture_output=True, timeout=34, text=True,
                       env={'LC_ALL': 'C', 'PATH': '/usr/sbin:/usr/bin'})
    check(p.returncode == 0, 'command failed: '+Path(args[0]).name)
    return p.stdout.strip()


def current():
    return mac((NET/'address').read_text().strip())


def active():
    return str(uuid.UUID(run(NM, '-g', 'GENERAL.CON-UUID', 'dev', 'show', 'eth0')))


def verify(profile, target):
    check(active() == profile and current() == target, 'profile or address mismatch')
    paths = json.loads(run('/usr/sbin/ip', '-j', '-4', 'route', 'show', 'default', 'dev', 'eth0'))
    check(len(paths) == 1 and paths[0].get('protocol') == 'dhcp', 'expected one DHCP gateway')
    run('/usr/bin/ping', '-q', '-c', '2', '-W', '2', '-I', 'eth0', paths[0]['gateway'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--trial-lan2', action='store_true', help='interrupt eth0 briefly; auto-restore original profile')
    args = parser.parse_args()
    check(os.geteuid() == 0 and read(Path('/proc/device-tree/model')).rstrip(b'\0') == b'AIUniBOX E11 (RK3566)', 'requires E11 root')
    lock = open('/run/e11-lan-trial.lock', 'a')
    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    with open('/dev/mmcblk0', 'rb', buffering=0) as disk:
        disk.seek(0x380000)
        _, refs = decode(disk.read(262144))
    before = current()
    perm = mac(run('/usr/sbin/ethtool', '-P', 'eth0').split()[-1])
    target = select(refs, before, perm, read(NET/'device/of_node/mac-address'),
                    [mac(p.read_text().strip()) for p in NET.parent.glob('*/address')])
    origin = active()
    check(not (NET/'master').exists() and run(NM, '-g', 'connection.type,ipv4.method,802-3-ethernet.cloned-mac-address', 'con', 'show', 'uuid', origin).splitlines() == ['802-3-ethernet', 'auto'], 'requires simple DHCP without override')
    verify(origin, before)
    print('baseline: LAN1, DHCP and gateway OK; LAN2 eligible', flush=True)
    if not args.trial_lan2:
        return
    check('INVOCATION_ID' in os.environ and not os.isatty(0), 'use systemd-run as documented')
    trial = str(uuid.uuid4())
    guard = 'e11-return-'+trial
    restore = [NM, '-w', '25', 'con', 'up', 'uuid', origin, 'ifname', 'eth0']
    run('/usr/bin/systemd-run', '--quiet', '--unit='+guard, '--on-active=100s', '--timer-property=AccuracySec=1s', *restore)
    run('/usr/bin/systemctl', 'is-active', '--quiet', guard+'.timer')
    created = switched = False
    try:
        run(NM, 'con', 'add', 'save', 'no', 'type', 'ethernet', 'ifname', 'eth0',
            'con-name', 'e11-trial-'+trial, 'autoconnect', 'no', 'connection.uuid', trial,
            '802-3-ethernet.cloned-mac-address', target.hex(':'), 'ipv4.method', 'auto', 'ipv6.method', 'disabled')
        created = True
        check(active() == origin and current() == before, 'baseline changed')
        switched = True
        run(NM, '-w', '25', 'con', 'up', 'uuid', trial, 'ifname', 'eth0')
        verify(trial, target)
        print('trial: LAN2, DHCP and gateway OK', flush=True)
    finally:
        if switched:
            run(*restore)
        verify(origin, before)
        if created:
            run(NM, 'con', 'delete', 'uuid', trial)
        run('/usr/bin/systemctl', 'stop', guard+'.timer')
        print('original LAN1, profile, DHCP and gateway verified', flush=True)


if __name__ == '__main__':
    try:
        main()
    except (ValueError, OSError, subprocess.SubprocessError) as exc:
        sys.exit(str(exc) if type(exc) is ValueError else 'trial failed; check local console')
