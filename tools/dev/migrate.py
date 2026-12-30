#!/usr/bin/python3 -I
"""Offline file migration engine. No block-device writer or partition editor.
Only used by the private, loop-backed integration test until board approval.
"""
import os
from pathlib import Path
import subprocess
import tempfile
import stat
import shutil

USB = 'UUID=e11b00a0-0000-4000-8000-000000000002'
EMMC = 'PARTUUID=0e110002-0000-4000-8000-e11b00700002'
DATA = '0e110003-0000-4000-8000-e11b00700003'
PAYLOAD = ['Image', 'uInitrd', 'dtb/rockchip/rk3566-e11.dtb']


def require(ok, message):
    if not ok:
        raise ValueError(message)


def regular(base, name):
    p = base / name
    require(p.resolve(strict=True) == p and stat.S_ISREG(p.lstat().st_mode) and p.stat().st_size, name)
    return p


def place(base, name, content):
    p = base / name
    require(p.parent.resolve(strict=True) == p.parent, 'unsafe path ' + name)
    with tempfile.NamedTemporaryFile(dir=p.parent, delete=False) as f:
        f.write(content)
        os.fchmod(f.fileno(), 0o644)
        f.flush()
        os.fsync(f.fileno())
    os.replace(f.name, p)


def migrate(src_boot, src_root, dst_boot, dst_root, templates, to_usb=False):
    mounts = (src_boot, src_root, dst_boot, dst_root)
    require(len({p.stat().st_dev for p in mounts}) == 4, 'overlapping devices')
    for i, p in enumerate(mounts):
        require(p.resolve() == p and p.is_mount() and p != Path('/'), 'offline mounts required')
        require(bool(os.statvfs(p).f_flag & os.ST_RDONLY) == (i < 2), 'wrong mount mode')
        dev = Path('/sys/dev/block') / f'{os.major(p.stat().st_dev)}:{os.minor(p.stat().st_dev)}'
        require((dev/'loop/backing_file').is_file(), 'lab accepts loop slices only')
    prefix = 'usb-' if to_usb else ''
    root = USB if to_usb else EMMC
    cmd = regular(templates, prefix + 'boot.cmd').read_bytes()
    scr = regular(templates, prefix + 'boot.scr').read_bytes()
    require(scr[72:] == cmd and f'setenv e11_root "{root}"'.encode() in cmd, 'wrong template')
    env = regular(templates, 'fnEnv.txt').read_bytes()
    require(b'rootpart=' not in env and b'root=' not in env, 'unsafe boot override')
    for name in PAYLOAD:
        regular(src_boot, name)
    for name in ['etc/fstab', 'usr/local/sbin/e11-info']:
        regular(src_root, name)
    for name in ['etc', 'etc/systemd/system', 'usr/local/sbin']:
        require((src_root/name).resolve(strict=True) == src_root/name, name)
    for name in ['data', 'dev', 'proc', 'run', 'sys', 'tmp', 'mnt', 'media']:
        p = src_root/name
        require(not p.is_symlink(), 'invalid root directory ' + name)
    usage = os.statvfs(src_root)
    target = os.statvfs(dst_root)
    require((usage.f_blocks-usage.f_bfree)*usage.f_frsize + (512<<20) < target.f_blocks*target.f_frsize,
            'root capacity')
    require(usage.f_files-usage.f_ffree + 8192 < target.f_files, 'inode capacity')
    require(sum((src_boot/n).stat().st_size for n in PAYLOAD) + (8<<20) < shutil.disk_usage(dst_boot).total, 'boot capacity')
    # Whole filesystem copies: preserve hard links, xattrs, ACL and numeric ownership.
    options = ['rsync', '-aHAXx', '--numeric-ids', '--delete-before', '--delete-excluded', '--checksum',
               '--exclude=/lost+found', '--exclude=/etc/fstab', '--exclude=/usr/local/sbin/e11-data-init.sh',
               '--exclude=/etc/systemd/system/e11-data-init.service',
               '--exclude=/etc/systemd/system/*.wants/e11-data-init.service']
    options += ['--exclude=/' + d + '/*' for d in ('data','dev','proc','run','sys','tmp','mnt','media')]
    subprocess.run(options + [str(src_root)+'/', str(dst_root)+'/'], check=True)
    unit = dst_root/'etc/systemd/system/e11-data-init.service'
    require(unit.parent.resolve(strict=True) == unit.parent, 'invalid unit directory')
    unit.symlink_to('/dev/null')
    (dst_root/'data').mkdir(exist_ok=True)
    fstab = root + ' / ext4 defaults,noatime,errors=remount-ro 0 1\n'
    if not to_usb:
        fstab += f'PARTUUID={DATA} /data ext4 defaults,nofail,x-systemd.device-timeout=10 0 0\n'
    place(dst_root, 'etc/fstab', fstab.encode())
    require(not (dst_root/'usr/local/sbin/e11-data-init.sh').exists(), 'unexpected init script')
    subprocess.run(['sync','-f',str(dst_root)], check=True)
    # Publish boot.scr last. Do not inherit source rootpart or local backup files.
    with tempfile.TemporaryDirectory() as t:
        stage = Path(t)
        for name in PAYLOAD:
            (stage/name).parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(src_boot/name, stage/name)
        place(stage, 'fnEnv.txt', env)
        place(stage, 'boot.cmd', cmd)
        subprocess.run(['rsync', '-axc', '--delete-before', '--exclude=/lost+found', t+'/', str(dst_boot)+'/'], check=True)
    # A checksum match can leave the pre-existing sparse eMMC Image in place.
    # Recreate it with plain writes; never use sparse/reflink copy here.
    image = regular(dst_boot, 'Image')
    if image.stat().st_blocks * 512 < image.stat().st_size:
        with tempfile.NamedTemporaryFile(dir=dst_boot, delete=False) as f:
            with (src_boot/'Image').open('rb') as source:
                shutil.copyfileobj(source, f, 1 << 20)
            f.flush()
            os.fchmod(f.fileno(), 0o644)
            os.fsync(f.fileno())
        os.replace(f.name, image)
    for name in PAYLOAD:
        subprocess.run(['cmp', src_boot/name, regular(dst_boot, name)], check=True)
    image = dst_boot/'Image'
    require(image.stat().st_blocks * 512 >= image.stat().st_size, 'sparse Image')
    place(dst_boot, 'boot.scr', scr)
    subprocess.run(['sync','-f',str(dst_boot)], check=True)
