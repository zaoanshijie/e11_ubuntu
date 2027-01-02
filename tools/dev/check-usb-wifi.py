"""Check a local E11 Wi-Fi USB build offline. Never mount or open a device."""
import hashlib
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path


def check(ok, message):
    if not ok:
        raise SystemExit(message)


def run(*args):
    return subprocess.check_output(args, text=True, env={**os.environ, "LC_ALL": "C"}).strip()


def payload(path, image_type, arch):
    data = path.read_bytes()
    check(len(data) > 64, f"truncated {path.name}")
    header, content = bytearray(data[:64]), data[64:]
    magic, hcrc, _, length, _, _, crc, _, cpu, kind, compression = struct.unpack_from(">7I4B", header)
    header[4:8] = bytes(4)
    check(magic == 0x27051956 and zlib.crc32(header) == hcrc, f"invalid {path.name} header")
    check((kind, cpu, compression) == (image_type, arch, 0), f"wrong {path.name} type")
    check(length == len(content) and zlib.crc32(content) == crc, f"invalid {path.name} payload")
    return content


def digest(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def verify(out, tmp):
    image = out / "e11-ubuntu-usb.img.zst"
    check(image.is_file(), "expected a regular USB image file")
    check(digest(image) == Path(str(image) + ".sha256").read_text().split()[0], "USB SHA256 mismatch")
    disk = tmp / "disk.img"
    run("zstd", "-dq", "--sparse", image, "-o", disk)
    check("No problems found" in run("sgdisk", "-v", disk), "invalid GPT")
    table = json.loads(run("sfdisk", "--json", disk))["partitiontable"]
    parts = table["partitions"]
    check(table["label"] == "gpt" and table["sectorsize"] == 512, "unexpected disk layout")
    check([(p["name"], p["start"]) for p in parts] == [("e11boot", 2048), ("e11root", 780288)], "unexpected partitions")
    boot, root = tmp / "boot", tmp / "root"
    for n, (p, fs) in enumerate(zip(parts, (boot, root)), 1):
        run("dd", "if=" + str(disk), "of=" + str(fs), "bs=1M", "iflag=skip_bytes,count_bytes",
            "skip=" + str(512 * p["start"]), "count=" + str(512 * p["size"]), "conv=sparse", "status=none")
        uuid = run("blkid", "-p", "-s", "UUID", "-o", "value", fs)
        check(uuid == f"e11b00a0-0000-4000-8000-{n:012d}", "unexpected filesystem UUID")
        run("e2fsck", "-fn", fs)
    check(run("blkid", "-p", "-s", "LABEL", "-o", "value", root) == "e11rootusb", "wrong USB label")

    def read(fs, path):
        target = tmp / Path(path).name
        subprocess.run(["debugfs", "-R", f"dump {path} {target.name}", fs], cwd=tmp, check=True)
        check(target.is_file() and target.stat().st_size, f"missing {path}")
        return target

    kernel = Path(sys.argv[2]).resolve(strict=True) if len(sys.argv) > 2 else out / "e11-kernel/6.18.70"
    check(disk.stat().st_size == 11205083136, "wrong image length")
    for path in ("/home", "/root", "/etc/NetworkManager/system-connections"):
        target = tmp / "audit" / Path(path).name
        target.mkdir(parents=True)
        subprocess.run(["debugfs", "-R", f"rdump {path} {target.name}", root], cwd=target.parent, check=True)
        check((target / Path(path).name).is_dir(), "cannot inspect " + path)
        check(not any(".ssh" in f.parts and f.is_file() for f in target.rglob("*")), "SSH login material")
        if path.endswith("system-connections"):
            check([f.name for f in target.rglob("*") if f.is_file()] == ["e11-eth0.nmconnection"], "unexpected network profile")
    check("ssh_host_" not in run("debugfs", "-R", "ls -p /etc/ssh", root), "shared SSH keys")
    check("ssh-keygen -A" in read(root, "/etc/systemd/system/e11-ssh-hostkeys.service").read_text(),
          "missing host key generation")
    check("Requires=e11-ssh-hostkeys.service" in read(root, "/etc/systemd/system/ssh.service.d/10-e11.conf").read_text(),
          "missing SSH dependency")
    for name in ("e11_panel.ko", "e11_backlight.ko", "e11gc.ko", "e11_pan.ko", "acm8623.ko",
                 "phy-rockchip-inno-csidphy.ko", "btrtl.ko", "hci_uart.ko", "camera-ptz.dtb", "camera-ptz-bt.dtb", "SHA256SUMS"):
        check(digest(read(root, "/opt/e11/lab/" + name)) == digest(kernel / "lab" / name), "wrong " + name)
    if os.getenv("CI"):
        for folder, forbidden in (("/usr/lib/firmware/rtl_bt", "rtl8822es"), ("/usr/lib", "librknnrt"),
                                  ("/etc/NetworkManager/system-connections", "wifi")):
            check(forbidden not in run("debugfs", "-R", "ls -p " + folder, root).lower(), "private file in image")
    for name, expected in [("Image", kernel / "Image"), ("dtb/rockchip/rk3566-e11.dtb", kernel / "rk3566-e11.dtb"),
                           ("uInitrd", out / "uInitrd-6.18.70"), ("boot.scr", out / "usb-boot.scr")]:
        check(digest(read(boot, "/" + name)) == digest(expected), f"wrong {name}")
    cmd = read(boot, "/boot.cmd").read_bytes()
    check(('setenv e11_root "UUID=' + uuid + '"').encode() in cmd, "root UUID not selected")
    check(payload(tmp / "boot.scr", 6, 2) == struct.pack(">II", len(cmd), 0) + cmd, "bad boot script")
    check(payload(tmp / "uInitrd", 3, 22).startswith(bytes.fromhex("28b52ffd")), "expected zstd initramfs")
    env = read(boot, "/fnEnv.txt").read_text()
    check(not re.search(r"^\s*rootpart\s*=\s*\S", env, re.M), "USB root overridden in fnEnv")
    stat = run("debugfs", "-R", "stat /Image", boot)
    blocks = re.search(r"Blockcount:\s+(\d+)", stat)
    check(blocks and int(blocks[1]) * 512 >= (tmp / "Image").stat().st_size, "sparse kernel")
    fstab = read(root, "/etc/fstab").read_text()
    mounts = [ln.split() for ln in fstab.splitlines() if ln.strip() and not ln.lstrip().startswith("#")]
    check([m[0] for m in mounts if m[1] == "/"] == ["LABEL=e11rootusb"], "wrong root mount")
    check(not any(m[1] == "/data" for m in mounts), "automatic data mount")
    unit = run("debugfs", "-R", "stat /etc/systemd/system/e11-data-init.service", root)
    check('Fast link dest: "/dev/null"' in unit, "data-init is not masked")
    check("e11-data-init.sh" not in run("debugfs", "-R", "ls -p /usr/local/sbin", root), "data initializer present")
    mod = "lib/modules/6.18.70/"
    ko = read(root, "/usr/" + mod + "extra/88x2es.ko")
    check(digest(ko) == digest(kernel / "modules" / mod / "extra/88x2es.ko"), "wrong module")
    check(run("modinfo", "-F", "vermagic", ko).startswith("6.18.70 "), "wrong module version")
    aliases = read(root, "/usr/" + mod + "modules.alias").read_text()
    check("alias sdio:c07v024CdA822* 88x2es" in aliases.splitlines(), "missing SDIO alias")
    deps = read(root, "/usr/" + mod + "modules.dep").read_text()
    check(re.search(r"^extra/88x2es\.ko:.*cfg80211", deps, re.M), "missing cfg80211 dependency")
    print("PASS: GPT, ext4, boot, USB root, data isolation, Wi-Fi module and indexes")


if __name__ == "__main__":
    output = Path(sys.argv[1]).resolve(strict=True)
    with tempfile.TemporaryDirectory(dir=output) as directory:
        verify(output, Path(directory))
