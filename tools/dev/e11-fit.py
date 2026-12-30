#!/usr/bin/python3
"""Lab only. E11 vendor FIT, fixed 8 MiB offset; no partition handling."""
import argparse, fcntl, hashlib, os, stat, struct
from pathlib import Path

OFFSET = 8 << 20
LIMIT = 4 << 20
MAGIC = b'\xd0\x0d\xfe\xed'

def require(ok, message):
    if not ok:
        raise SystemExit(message)

def validate(blob):
    require(1 << 20 <= len(blob) <= LIMIT and len(blob)%512 == 0 and blob[:4] == MAGIC, 'Invalid FIT size/header')
    def word(n): return struct.unpack_from('>I', blob, n)[0]
    size, pos, strings = word(4), word(8), word(12)
    require(40 <= pos < strings < size <= 65536, 'Invalid tree bounds')
    base = (size + 511) & ~511
    props, path = {}, []
    while pos < strings:
        token = word(pos); pos += 4
        if token == 1:
            end = blob.index(0, pos, strings)
            path.append(blob[pos:end]); pos = (end+4)&~3
        elif token == 2:
            path.pop()
        elif token == 3:
            length, name = word(pos), strings+word(pos+4); pos += 8
            key = tuple(path[1:])+(blob[name:blob.index(0,name,size)],)
            require(key not in props and pos+length <= strings, 'Duplicate or truncated property')
            props[key] = blob[pos:pos+length]; pos = (pos+length+3)&~3
        elif token == 9:
            break
        else:
            require(token == 4, 'Unexpected FDT token')
    require(not path and props[b'configurations',b'default'] == b'conf\0', 'Invalid configuration')
    images = {k[1] for k in props if len(k)>2 and k[0]==b'images'}
    require({b'uboot', b'fdt', b'atf-1'} <= images, 'Missing components')
    for item in images:
        def prop(*k): return props[(b'images', item)+k]
        start = base + int.from_bytes(prop(b'data-offset'),'big')
        length = int.from_bytes(prop(b'data-size'),'big')
        require(length and start+length<=len(blob), 'Payload outside FIT')
        data = blob[start:start+length]
        require(prop(b'hash',b'algo')==b'sha256\0' and hashlib.sha256(data).digest()==prop(b'hash',b'value'), f'Bad hash: {item}')
        if item==b'uboot':
            orders = [x.rstrip() for x in data.split(b'\0') if x.startswith(b'boot_targets=')]
            require(b'E11-USB1:' in data and orders in ([b'boot_targets=usb0 mmc1 mmc0'], [b'boot_targets=mmc0 usb0 mmc1']), 'Unexpected E11 boot order')
        if item==b'fdt': require(data.startswith(MAGIC) and b'e11_vcc5v0_host' in data, 'Wrong board')
    return hashlib.sha256(blob).hexdigest()

def program(fd, blob):
    validate(blob)
    fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
    old = os.pread(fd,len(blob),OFFSET)
    require(len(old)==len(blob) and old.startswith(MAGIC), 'No installed FIT')
    if old == blob:
        print('Identical, skipped'); return
    require(os.pwrite(fd,blob,OFFSET)==len(blob),'Short write; do not reboot')
    os.fsync(fd)
    os.posix_fadvise(fd,OFFSET,len(blob),os.POSIX_FADV_DONTNEED)
    require(os.pread(fd,len(blob),OFFSET)==blob,'Readback failed; do not reboot')
    print('Verified; no reboot issued')

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('itb',type=Path); p.add_argument('--write-sha256')
    args=p.parse_args()
    with args.itb.open('rb') as f: blob=f.read(LIMIT+1)
    digest=validate(blob); print('FIT',len(blob),digest)
    if args.write_sha256 is None: return
    require(args.write_sha256==digest and os.geteuid()==0,'Need root and expected build SHA256')
    require(b'chinaunicom,aiunibox-e11' in Path('/proc/device-tree/compatible').read_bytes().split(b'\0'),'Wrong board')
    sys=Path('/sys/class/block/mmcblk0')
    require((sys/'device/type').read_text().strip()=='MMC' and (sys/'queue/logical_block_size').read_text().strip()=='512','Wrong device')
    parts=list(sys.glob('mmcblk0p[0-9]*'))
    require(parts and min(int((d/'start').read_text()) for d in parts)==65536,'Unexpected partition layout')
    fd=os.open('/dev/mmcblk0',os.O_RDWR|os.O_SYNC|os.O_NOFOLLOW)
    try:
        st=os.fstat(fd)
        require(stat.S_ISBLK(st.st_mode) and os.makedev(*map(int,(sys/'dev').read_text().split(':')))==st.st_rdev,'Unexpected block device')
        program(fd,blob)
    finally: os.close(fd)

if __name__=='__main__': main()
