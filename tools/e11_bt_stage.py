#!/usr/bin/python3 -I
"""Stage only the two verified E11 vendor files in a fresh offline directory."""
import argparse
import hashlib
from pathlib import Path

FILES = {
    'fw': (81864, '733b0ead0009fd4ac63cd03de13dc6d55b86990f29da7ae42b2c288ee2b7c11f'),
    'config': (53, 'd49196cc5b3e654fa0dc3875daa06a9bfac07e2c9b7eda8fc3909952ee1fe6d5'),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('firmware', type=Path, help='extracted vendor/firmware directory')
    parser.add_argument('output', type=Path, help='new directory, must not exist')
    args = parser.parse_args()
    payload = {}
    for kind, (size, digest) in FILES.items():
        src = args.firmware / ('rtl8822es_8822cs_' + kind)
        if src.is_symlink() or not src.is_file():
            parser.error('missing or linked file: ' + src.name)
        with src.open('rb') as stream:
            data = stream.read(size + 1)
        if len(data) != size or hashlib.sha256(data).hexdigest() != digest:
            parser.error('unverified file: ' + src.name)
        payload['rtl8822es_' + kind + '.bin'] = data
    try:
        args.output.mkdir(mode=0o700)
    except FileExistsError:
        parser.error('output exists')
    dest = args.output / 'rtl_bt'
    dest.mkdir()
    for name, data in payload.items():
        with (dest / name).open('xb') as stream:
            stream.write(data)
    print('Verified firmware pair staged in', dest)


if __name__ == '__main__':
    main()
