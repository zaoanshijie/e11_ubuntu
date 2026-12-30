#!/usr/bin/python3
import os, runpy, sys, tempfile
from pathlib import Path

if not __debug__: raise SystemExit('Do not disable assertions')
api = runpy.run_path(str(Path(__file__).with_name('e11-fit.py')))
fit = Path(sys.argv[1]).read_bytes()
off = api['OFFSET']
api['validate'](fit)
with tempfile.TemporaryFile() as disk:
    fd = disk.fileno()
    initial = b'P'*off + fit[:4] + b'X'*(len(fit)-4) + b'S'*4096
    disk.write(initial); disk.flush()
    for sample in [fit[:-512],fit+b'!',fit[:8192]+bytes(512)+fit[8704:],bytes(33521664)]:
        try: api['program'](fd,sample)
        except SystemExit: pass
        else: raise AssertionError('accepted invalid input')
    assert os.pread(fd,len(initial),0)==initial
    api['program'](fd,fit)
    assert os.pread(fd,len(initial),0)==initial[:off]+fit+initial[off+len(fit):]
    api['program'](fd,fit)
print('PASS: four rejections, prefix/suffix, readback, repeat')
