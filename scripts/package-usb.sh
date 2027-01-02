#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail
cd "$(dirname "$0")/.."
test "$(git rev-parse HEAD)" = "$GITHUB_SHA"
mkdir release
(
    cd input
    sha256sum -c <<EOF
67ae6096f2ed06e248b4d895c944b2bab315fb26da14529c17e90944a6f48370  E11-UBoot-0.1.8-rc6.zip
7b4eff6719990e38aca93a4844c2e86a1935090625c4611f7e89675e999c56cc  zstd-v1.5.6-win64.zip
EOF
    grep -Fx "git_commit=$GITHUB_SHA" usb-image-manifest.txt
    grep -Fx "usb_image_sha256=$(sha256sum e11-ubuntu-usb.img.zst | cut -c1-64)" usb-image-manifest.txt
    sha256sum -c e11-ubuntu-usb.img.zst.sha256
    grep -Fx 'rknn_runtime=omitted' rootfs-manifest.txt
    for f in e11-ubuntu-usb.img.zst{,.sha256} usb-image-manifest.txt rootfs-manifest.txt \
             e11-kernel-release.tar.zst linux-6.18.70-source.tar.gz rtl8822cs-source.tar.gz E11-UBoot-0.1.8-rc6.zip; do
        test -s "$f" && test ! -L "$f" || exit 1
        cp "$f" ../release/
    done
    unzip -p zstd-v1.5.6-win64.zip zstd-v1.5.6-win64/zstd.exe > zstd.exe
    test -s zstd.exe
)
cp docs/E11-RC8.md release/
zip -qj release/e11-usb-flasher-0.1.8-rc8.zip tools/windows/{flash-usb.cmd,e11-usb-flasher.ps1,README.md,zstd-LICENSE.txt} input/zstd.exe docs/E11-RC8.md
git archive -o release/E11-developer-rc8.zip HEAD -- LICENSE THIRD-PARTY-NOTICES.md \
    docs/{00-索引,STATUS,E11-RC8,release-audit,verification-20270101,16-integration,uboot-rc5,uboot-rc5-tests,uboot-rc6,system-mac,system-mac-rc5,system-mac-rc6}.md \
    docs/port docs/release-notes/usb-v0.1.8-rc8.md scripts tools dts configs boot rootfs \
    drivers/{audio,camera,panel,wifi,npu/rknpu} docs/15-fnOS-legacy/repo/firmware/camera57/regs.h
(
    cd release
    for f in *.zip; do unzip -tq "$f"; done
    sha256sum * > SHA256SUMS
    sha256sum -c SHA256SUMS
)
cp docs/release-notes/usb-v0.1.8-rc8.md release/notes.md
