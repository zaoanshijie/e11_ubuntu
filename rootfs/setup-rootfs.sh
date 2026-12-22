#!/bin/bash
# 在 Ubuntu Base 24.04 arm64 chroot 内执行（qemu-user-static 模拟）。
# 只做用户态、软件包、账号与服务配置；不安装 Ubuntu 官方内核。
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8
export LC_ALL=C.UTF-8

echo "[setup-rootfs] apt-get update"
apt-get update

echo "[setup-rootfs] install packages"
apt-get install -y --no-install-recommends \
    systemd systemd-sysv udev systemd-resolved dbus kmod \
    initramfs-tools e2fsprogs gdisk \
    network-manager iproute2 iputils-ping iw rfkill ethtool \
    openssh-server sudo ca-certificates curl wget \
    locales tzdata \
    alsa-utils v4l-utils usbutils \
    procps psmisc less nano vim-tiny \
    fdisk cloud-guest-utils \
    zstd xz-utils

echo "[setup-rootfs] locale / timezone / hostname"
echo "e11-ubuntu" > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1 localhost
127.0.1.1 e11-ubuntu

::1 localhost ip6-localhost ip6-loopback
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters
EOF
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
echo "Asia/Shanghai" > /etc/timezone
sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen
locale-gen en_US.UTF-8
update-locale LANG=en_US.UTF-8

echo "[setup-rootfs] users"
for g in sudo audio video input plugdev netdev; do
    getent group "$g" >/dev/null 2>&1 || groupadd --system "$g"
done
if ! id -u e11 >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G sudo,audio,video,input,plugdev,netdev e11
fi
# 实验室默认口令；首次登录后必须修改（见 docs/03-实施细则.md）
echo 'e11:e11' | chpasswd
echo 'root:e11' | chpasswd

echo "[setup-rootfs] ssh"
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/10-e11.conf <<'EOF'
PasswordAuthentication yes
PermitRootLogin prohibit-password
EOF

echo "[setup-rootfs] enable services"
systemctl enable ssh.service
systemctl enable NetworkManager.service
systemctl enable systemd-resolved.service
systemctl enable serial-getty@ttyS2.service
systemctl enable e11-data-init.service

echo "[setup-rootfs] apt cleanup"
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb

dpkg-query -W -f='${Package} ${Version}\n' > /tmp/rootfs-packages.txt

echo "[setup-rootfs] done"
