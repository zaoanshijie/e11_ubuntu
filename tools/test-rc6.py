#!/usr/bin/env python3
"""python test-rc6.py ZIP-DIR OLD40 LABEL-JSON GOLDEN40 FACTORY32 (private files)"""
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

if not __debug__:
    sys.exit('Run test harness without -O')
folder, old, label, golden, factory = map(Path, sys.argv[1:])
V = 0x378000
S = 65536
failures = 0


def run(*args, ok=True):
    global failures
    p = subprocess.run([sys.executable, '-O', folder/'e11_merge.py', *args], capture_output=True)
    if ok:
        assert p.returncode == 0, p.stderr
    else:
        assert p.returncode and b'STOP:' in p.stderr, p.stderr
        failures += 1


def args(src, cfg):
    return ['--backup', src, '--config', cfg, '--sha256', hashlib.sha256(src.read_bytes()).hexdigest()]


with tempfile.TemporaryDirectory() as td:
    d = Path(td)
    out, src, cfg = d/'out', d/'src', d/'config'
    legacy = args(old, label)+['--derive-radio', '--replace-legacy-lan2']
    run(*legacy, '--check')
    run(*legacy, '--out', out)
    run(*legacy, '--verify', golden)
    assert out.read_bytes() == golden.read_bytes()
    run(*legacy, '--out', out, ok=False)
    run(*legacy, '--verify', old, ok=False)
    run(*legacy, '--extract', d/'bad', ok=False)
    run(*args(old, label), '--derive-radio', '--check', ok=False)
    run(*args(old, label), '--replace-legacy-lan2', '--check', ok=False)
    run(*args(golden, label), '--check', ok=False)
    run(*args(factory, label), '--check', ok=False)
    run('--data', old, '--config', label, '--check', ok=False)
    run('--backup', old, '--derive-radio', '--check', ok=False)
    c = dict(sn='X'*22, cuie='1'*15, mac='02:01:02:03:04:05', lan='02-01-02-03-04-06',
             lan2='020102030405', wifi='020102030407', bt='020102030408')
    base = golden.read_bytes()
    cfg.write_text(json.dumps(c), encoding='utf-8-sig')
    for fill in [0, 255]:
        raw = base[:V]+bytes([fill])*4*S+base[V+4*S:]
        src.write_bytes(raw)
        target = d/str(fill)
        run(*args(src, cfg), '--out', target)
        run('--backup', target, '--check')
        x = target.read_bytes()
        assert x[:V] == raw[:V] and x[V+S:] == raw[V+S:]
        assert struct.unpack_from('<4sI4H', x, V) == (b'DVKR', 2, 1, 4, 256, 64248)
        assert x[V+1024:V+1036] == bytes.fromhex('020102030406020102030405')
        assert x[V+1088:V+1094] == bytes.fromhex(c['wifi'])
        assert x[V+1152:V+1158] == bytes.fromhex(c['bt'])
        assert x[V+1216:V+1239] == b'X'*22+b'\0'
        assert x[V+S-4:V+S] == struct.pack('<I', 2)
        run('--backup', src, '--check', ok=False)
    for patch in [dict(sn=''), dict(cuie=123), dict(cuie='0'), dict(wifi=c['lan2']),
                  dict(mac='020102030409'), dict(bt='ff'*6), dict(lan='01'*6),
                  dict(wifi='00'*6), dict(extra='x'), dict(lan='02-01:02:03:04:06')]:
        cfg.write_text(json.dumps({**c, **patch}))
        run(*args(src, cfg), '--out', d/'bad', ok=False)
    for text in [json.dumps(c)[:-1]+',"sn":"X"}', '[]', '{', json.dumps({k:c[k] for k in ('sn','mac','cuie')})]:
        cfg.write_text(text)
        run(*args(src, cfg), '--check', ok=False)
    cfg.write_text(json.dumps(c))
    run(*args(src, cfg), '--replace-legacy-lan2', '--check', ok=False)
    for pos in (0, V, 0x7f8000):
        src.write_bytes(raw[:pos]+bytes([raw[pos]^1])+raw[pos+1:])
        run(*args(src, cfg), '--check', ok=False)
    # Unknown flagged item and complete ID38 survive a repair byte for byte.
    slot = bytearray(S)
    struct.pack_into('<4sI4H', slot, 0, b'DVKR', 9, 1, 2, 192, 64312)
    struct.pack_into('<8H', slot, 16, 89, 0, 3, 7, 38, 64, 80, 0)
    slot[1024:1027] = b'ABC'
    slot[1088:1168] = b'1'*15+b'_'+b'e'*64
    struct.pack_into('<I', slot, S-4, 9)
    src.write_bytes(raw[:V]+slot+raw[V+S:])
    run(*args(src, cfg), '--out', d/'partial')
    result = (d/'partial').read_bytes()
    assert result[:V+S] == src.read_bytes()[:V+S] and result[V+2*S:] == raw[V+2*S:]
    new = result[V+S:V+2*S]
    assert new[16:32] == slot[16:32] and new[1024:1216] == slot[1024:1216]
    cfg.write_text(json.dumps({**c, 'cuie':'2'*15}))
    run(*args(src, cfg), '--check', ok=False)
    assert not (d/'bad').exists() and out.read_bytes() == base
    print('PASS: legacy golden, erased 00/FF, partial ID38/flags, readback;', failures, 'rejections')
