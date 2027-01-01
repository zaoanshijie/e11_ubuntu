#!/usr/bin/env python3
"""Read-only fingerprint check for two studied E11 Android builds, not a general parser."""
import argparse
import hashlib
from pathlib import Path
import struct

KERNELS = {
    'c15979e65c5ae2f7faa0ecd4a5a512c4cd5ac871cc8439b23afb43ccb5e5a11b': '20251021',
    'e2d7bb5369018210e9f8512d8a9132f69827ca3455bbb2751bd9b2ed67abaef4': '20260304',
}
DT = '6dca1cfa197d1535b5a9fb966967243f3d755348f9e745d43033c12121e6d79c'
DTBO_HEADER = 'aec78734e890309a666f6b960085eb5dda6b511f335953155e0b9bbc00ac8ca2'
OVERLAY = 'acf746c91caa230f7958ba2df4e6daf325881e7bce855657aa3b535f440dfec3'


def require(ok, what):
    if not ok:
        raise ValueError('unrecognized '+what)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def inspect(f):
    # Fixed layout only; never follow offsets from untrusted partition entries.
    f.seek(512)
    header = f.read(512)
    require(header[:8] == b'EFI PART' and struct.unpack_from('<Q', header, 72)[0] == 2
            and struct.unpack_from('<I', header, 84)[0] == 128, 'GPT layout')
    entries = f.read(128*12)
    require(len(entries) == 1536, 'partition array')
    versions = []
    for j, slot in enumerate('ab'):
        for i, name, start, length in [(6+j, 'dtbo_', 57344+j*8192, 8192),
                                       (10+j, 'boot_', 77824+j*196608, 196608)]:
            item = entries[i*128:i*128+128]
            require(item[56:].decode('utf-16-le').rstrip('\0') == name+slot and
                    struct.unpack_from('<QQ', item, 32) == (start,start+length-1), name+slot)
            f.seek(start*512)
            if name == 'dtbo_':
                require(sha(f.read(64)) == DTBO_HEADER and sha(f.read(559)) == OVERLAY, 'DTBO')
                continue
            boot = f.read(2048)
            require(boot[:8] == b'ANDROID!' and struct.unpack_from('<I',boot,8)[0] == 31301648
                    and struct.unpack_from('<II',boot,36) == (2048,2), 'boot header')
            version = KERNELS.get(sha(f.read(31301648)))
            require(version, 'kernel')
            for offset in (0x5932600,0x5ea5800):
                f.seek(start*512+offset)
                require(sha(f.read(135268)) == DT, 'kernel DTB')
            versions.append(version)
    return versions


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('image', type=Path)
    path = p.parse_args().image
    require(path.is_file() and not path.is_symlink(), 'image type')
    with path.open('rb') as f:
        versions = inspect(f)
    print('Known kernel/DTB/DTBO fingerprints A/B:', *versions)
    print('ethernet1 -> GMAC1; Vendor fallback: ID3.second. Not a runtime MAC measurement.')
