#!/usr/bin/env python3
"""Private local regression: python test-rc5.py ZIP-DIR FACTORY32 OLD40 GOLDEN40"""
from pathlib import Path
import hashlib
import shutil
import subprocess
import sys
import tempfile

assert __debug__
folder, factory, old, golden = map(Path, sys.argv[1:])
sha = lambda b: hashlib.sha256(b).hexdigest()
with tempfile.TemporaryDirectory() as td:
    d = Path(td)
    for name in ['front-idb.bin', 'rear-fit.bin', 'e11_merge.py']:
        shutil.copyfile(folder/name, d/name)

    def run(*args, ok=True):
        p = subprocess.run([sys.executable, '-O', d/'e11_merge.py', *args], capture_output=True)
        assert (p.returncode == 0) == ok, p.stderr
        if not ok:
            assert b'STOP:' in p.stderr, p.stderr

    for index, source in enumerate([factory, old]):
        orig = source.read_bytes()
        raw = orig[-33521664:]
        tag = str(index)
        data, out, alt = [d/(tag+s) for s in ['.e11data', '.bin', '.alt']]
        args = ['--backup', source, '--sha256', sha(orig)]
        run(*args, '--check')
        run(*args, '--extract', data)
        run(*args, '--out', out)
        run('--data', data, '--sha256', sha(data.read_bytes()), '--out', alt)
        run(*args, '--verify', alt)
        merged = out.read_bytes()
        assert merged == alt.read_bytes() and len(merged) == 33521664
        assert merged[0x280000:0x7f8000] == raw[0x280000:0x7f8000]
        assert merged[0xbf8000:] == raw[0xbf8000:]
        assert merged[:0x280000] == (d/'front-idb.bin').read_bytes()
        assert merged[0x7f8000:0xbf8000] == (d/'rear-fit.bin').read_bytes()
        if index:
            assert merged == golden.read_bytes()
        run(*args, '--out', out, ok=False)
        run(*args, '--verify', old, ok=False)
        run('--backup', source, '--sha256', '0'*64, '--out', d/'bad', ok=False)
        data.write_bytes(data.read_bytes()[:-1]+bytes([data.read_bytes()[-1]^1]))
        run('--data', data, '--check', ok=False)
        assert out.read_bytes() == merged and source.read_bytes() == orig and not (d/'bad').exists()
    x = factory.read_bytes()
    for pos in (512, 1024, 0x8000, 0x88000, 0x380000, 0x38fffc, 0x800000, 0xa00000, 0xc00000):
        bad = bytearray(x)
        bad[pos] ^= 1
        (d/'bad-input').write_bytes(bad)
        run('--backup', d/'bad-input', '--check', ok=False)
    for junk in [x[:-1], x[0x380000:0x3c0000], bytes(len(x))]:
        (d/'bad-input').write_bytes(junk)
        run('--backup', d/'bad-input', '--check', ok=False)
    for name in ['front-idb.bin', 'rear-fit.bin']:
        f = d/name
        original = f.read_bytes()
        f.write_bytes(bytes([original[0]^1])+original[1:])
        run('--backup', factory, '--check', ok=False)
        f.write_bytes(original)
    print('PASS: 2 formats, 2 paths, protected ranges, golden image, readback, 22 rejection cases (-O)')
