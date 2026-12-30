#!/usr/bin/python3
"""Synthetic inventory only; does not access any block device."""
from copy import deepcopy
from pathlib import Path
import runpy
import unittest

check = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'e11-storage.py'))['check']


def fixture():
    rows = []
    for disk, tran, tag, base, starts in [('sdb', 'usb', 'e11b00a0', 10, [2048, 780288]),
                                          ('mmcblk0', 'mmc', 'e11b0070', 0, [65536, 876544, 21981184])]:
        entry = dict(kname=disk, pkname=None, type='disk', tran=tran, pttype='gpt', card='MMC',
                     size=32 << 30, ro=False, mountpoints=[None], holders=[], uuid=None, partuuid=None)
        entry['log-sec'] = 512
        rows.append(entry)
        for number, start in enumerate(starts, 1):
            name = disk + ('p' if tran == 'mmc' else '') + str(number)
            rows.append(dict(entry, kname=name, pkname=disk, type='part', start=start, fstype='ext4',
                             size=[380, 10304, 18000][number-1] << 20,
                             uuid=f'{tag}-0000-4000-8000-{number:012d}',
                             partuuid=f'0e11{base+number:04d}-0000-4000-8000-{tag}{number:04d}'))
    return dict(devices=rows, root='sdb2', compatible=['chinaunicom,aiunibox-e11'])


class Layout(unittest.TestCase):
    def test_plan(self):
        self.assertEqual(check(fixture()), ['sdb1 -> mmcblk0p1 (380 MiB)', 'sdb2 -> mmcblk0p2 (10304 MiB)'])

    def test_rejections(self):
        state = fixture()
        for i, change in [(0, dict(tran='sata')), (1, dict(start=0)), (2, dict(size=11000 << 20)),
                          (3, dict(card='SD')), (3, dict(pttype='dos')), (3, {'log-sec':4096}),
                          (4, dict(size=396 << 20)), (4, dict(ro=True)), (5, dict(start=876543)),
                          (5, dict(size=10305 << 20)), (5, dict(holders=['dm-1'])), (6, dict(mountpoints=['/data'])),
                          (6, dict(partuuid='wrong')), (6, dict(fstype='vfat'))]:
            case = deepcopy(state)
            case['devices'][i].update(change)
            with self.subTest(row=i, change=change), self.assertRaises(ValueError):
                check(case)
        for field in ['partuuid','uuid']:
            extra = dict(kname='sdc1', pkname='sdc', uuid=None, partuuid=None)
            extra[field] = state['devices'][2][field]
            with self.subTest(duplicate=field), self.assertRaises(ValueError):
                check(dict(state, devices=state['devices'] + [extra]))
        for change in [dict(root='mmcblk0p2'), dict(root='sdb1'), dict(compatible=[]), dict(devices=state['devices'][:-1])]:
            with self.subTest(keys=list(change)), self.assertRaises(ValueError):
                check(dict(state, **change))


if __name__ == '__main__':
    unittest.main()
