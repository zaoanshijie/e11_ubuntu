#!/usr/bin/python3 -I
"""Run under sudo unshare --mount --propagation private. No device arguments."""
import hashlib
import os
import runpy
import subprocess
import tempfile
from contextlib import ExitStack
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parents[1]
out = root/'out-p1'
api = runpy.run_path(str(here/'migrate.py'))
require = api['require']
M = 1 << 20


def run(*args):
    return subprocess.check_output(args, text=True).strip()


def layout(img):
    import json
    table = json.loads(run('sfdisk', '-J', img))['partitiontable']
    require(table['label']=='gpt' and table['sectorsize']==512, 'GPT geometry')
    return [(p['start']*512,p['size']*512) for p in table['partitions']]


def protected(img, slices):
    (a,b),(c,d) = slices[:2]
    hashes = []
    with img.open('rb') as f:
        for start,end in [(0,a),(a+b,c),(c+d,img.stat().st_size)]:
            f.seek(start)
            sha = hashlib.sha256()
            while f.tell() < end:
                buf = f.read(min(4*M,end-f.tell()))
                require(buf,'short read')
                sha.update(buf)
            hashes.append(sha.hexdigest())
    return hashes


def mount_slice(stack,img,slice_,directory,ro):
    offset,length = slice_
    args = ['losetup','--find','--show','--offset',str(offset),'--sizelimit',str(length)]
    if ro:
        args.append('--read-only')
    dev = run(*args,img)
    stack.callback(run,'losetup','-d',dev)
    require(int(run('blockdev','--getsize64',dev)) == length,'loop extent')
    directory.mkdir()
    opts = 'nodev,nosuid,noexec,' + ('ro,noload' if ro else 'rw')
    run('mount','-t','ext4','-o',opts,dev,directory)
    stack.callback(run,'umount',directory)
    return directory


def exercise(work):
    usb,emmc = work/'usb.img',work/'emmc.img'
    run('zstd','-dq',out/'e11-ubuntu-usb.img.zst','-o',usb)
    # Construct a disposable disk separately from the migration engine.
    with emmc.open('xb') as f:
        f.truncate(61194240*512)
        f.write((out/'e11-ubuntu-gpt.bin').read_bytes())
        f.seek(8*M); f.write(os.urandom(4096))
        f.seek(32*M)
        subprocess.run(['zstd','-dcq',out/'e11-ubuntu-from32mb.img.zst'],stdout=f,check=True)
    run('sgdisk','-e',emmc)
    for img in [usb,emmc]:
        require('No problems found.' in run('sgdisk','-v',img), 'test GPT invalid')
    u,e = layout(usb),layout(emmc)
    require(e[:2] == [(32*M,380*M),(428*M,10304*M)] and len(e)==3, 'eMMC layout')
    require(u == [(M,380*M),(381*M,10304*M)], 'USB layout')
    with emmc.open('r+b') as f:
        for where in [413*M,10732*M,e[2][0]+M,e[2][0]+e[2][1]-4096]:
            f.seek(where);f.write(os.urandom(4096))
    before = [protected(emmc,e),protected(usb,u)]
    with ExitStack() as stack:
        p = mount_slice(stack,usb,u[1],work/'seed',False)
        (p/'opt/e11-probe').write_text('usb')
        os.link(p/'opt/e11-probe',p/'opt/e11-link')
        os.setxattr(p/'opt/e11-probe','user.e11',b'meta')
        (p/'data').mkdir(exist_ok=True)
        (p/'data/do-not-copy').write_text('ignored')
    for reverse in (False,True):
        pairs = [(usb,u),(emmc,e)]
        if reverse:
            pairs.reverse()
        with ExitStack() as stack:
            mounts = [mount_slice(stack,img,sl,work/f'm{reverse}-{i}-{j}',i==0)
                      for i,(img,parts) in enumerate(pairs) for j,sl in enumerate(parts[:2])]
            boot,fs = mounts[2:]
            api['migrate'](*mounts,out,to_usb=reverse)
            probe = fs/'opt/e11-probe'
            require(probe.read_text()==('emmc' if reverse else 'usb') and probe.samefile(fs/'opt/e11-link'), 'hardlink')
            require(os.getxattr(probe,'user.e11')==b'meta','xattr')
            require(not (fs/'data/do-not-copy').exists(), 'data copied')
            require(os.readlink(fs/'etc/systemd/system/e11-data-init.service')=='/dev/null','init mask')
            require(os.readlink(fs/'usr/local/sbin/e11-install')=='e11-info','tool missing')
            require(not (fs/'usr/local/sbin/e11-reboot-emmc').exists(),'obsolete tool')
            fstab = (fs/'etc/fstab').read_text()
            require((' /data ' in fstab) != reverse and fstab.startswith(api['USB' if reverse else 'EMMC']+' / '),'fstab')
            run('mkimage','-l',boot/'boot.scr')
            if not reverse:
                probe.write_text('emmc')
            print('PASS', 'emmc -> usb' if reverse else 'usb -> emmc', fstab.strip(), flush=True)
    require(before == [protected(emmc,e),protected(usb,u)],'protected region changed')
    print('PASS protected SHA256',before)


if __name__ == '__main__':
    require(os.geteuid()==0 and os.readlink('/proc/self/ns/mnt') != os.readlink('/proc/1/ns/mnt'),'need private mount namespace')
    with tempfile.TemporaryDirectory(dir=root/'.work',prefix='migration-') as temp:
        exercise(Path(temp))
