#!/bin/bash
# 在 Ubuntu Base 24.04 arm64 chroot 内执行（qemu-user-static 模拟）。
# 只做用户态、软件包、账号与服务配置；不安装 Ubuntu 官方内核。
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
export LANG=C.UTF-8
export LC_ALL=C.UTF-8

echo "[setup-rootfs] apt-get update"
apt-get update

echo "[setup-rootfs] install packages (base + LXQt desktop + diagnostics)"
apt-get install -y --no-install-recommends \
    systemd systemd-sysv udev systemd-resolved dbus dbus-x11 kmod \
    initramfs-tools e2fsprogs gdisk fdisk parted dosfstools exfatprogs \
    ntfs-3g btrfs-progs xfsprogs f2fs-tools \
    mmc-utils udisks2 cloud-guest-utils util-linux \
    sudo ca-certificates locales tzdata bash-completion \
    network-manager wpasupplicant iproute2 net-tools iputils-ping iw rfkill ethtool \
    chrony \
    openssh-server openssh-client curl wget tcpdump socat iperf3 \
    dnsutils traceroute mtr-tiny netcat-openbsd nm-tray \
    lxqt sddm sddm-theme-debian-maui qterminal pcmanfm-qt \
    xserver-xorg libgl1-mesa-dri xinit x11-xserver-utils x11-utils xterm xinput \
    wmctrl xdotool libinput-tools mesa-utils \
    fonts-dejavu-core fonts-wqy-microhei \
    procps psmisc htop lsof strace ltrace sysstat iotop \
    tmux screen less nano vim-tiny tree file zip unzip tar rsync jq \
    git python3 python3-serial \
    pciutils usbutils lshw i2c-tools gpiod smartmontools nvme-cli \
    lsscsi hdparm fio evtest lm-sensors \
    v4l-utils alsa-utils picocom minicom bluez bluetooth \
    stress-ng memtester ffmpeg mpv \
    zstd xz-utils lz4 device-tree-compiler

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

echo "[setup-rootfs] users / hardware groups"
for g in sudo audio video input plugdev netdev dialout i2c spi render bluetooth; do
    getent group "$g" >/dev/null 2>&1 || groupadd --system "$g"
done
E11_GROUPS="sudo,audio,video,input,plugdev,netdev,dialout,i2c,spi,render,bluetooth"
if ! id -u e11 >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G "$E11_GROUPS" e11
else
    usermod -aG "$E11_GROUPS" e11
fi
# 实验室默认口令；首次登录后必须修改（见 docs/03-实施细则.md）
echo 'e11:e11' | chpasswd
passwd -l root

echo "[setup-rootfs] ssh"
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/10-e11.conf <<'EOF'
PasswordAuthentication yes
PermitRootLogin prohibit-password
EOF

echo "[setup-rootfs] desktop (LXQt + SDDM autologin)"
mkdir -p /etc/sddm.conf.d /etc/X11
cat > /etc/sddm.conf.d/10-e11.conf <<'EOF'
[Autologin]
User=e11
Session=lxqt
Relogin=false

[Theme]
Current=debian-maui
EOF
echo "/usr/bin/sddm" > /etc/X11/default-display-manager
chmod 0755 /usr/local/bin/e11-display-rotate.sh 2>/dev/null || true

echo "[setup-rootfs] time sync (chrony; E11 无 RTC，靠 NTP 校准开机时间)"
# E11 无硬件 RTC，重启后系统时间会回到 rootfs 构建日期；改用 chrony 在联网后自动校时。
# 追加国内 NTP 源（保留默认 ntp.ubuntu.com 池），并确保大偏差时允许步进（makestep）。
if [ -f /etc/chrony/chrony.conf ]; then
    if ! grep -q '^pool ntp.aliyun.com' /etc/chrony/chrony.conf; then
        printf '\n# E11: CN NTP sources (no RTC; sync after network comes up)\npool ntp.aliyun.com iburst maxsources 4\npool cn.pool.ntp.org iburst maxsources 4\n' >> /etc/chrony/chrony.conf
    fi
    if ! grep -q '^makestep' /etc/chrony/chrony.conf; then
        echo 'makestep 1 3' >> /etc/chrony/chrony.conf
    fi
    grep -q '^pool ntp.aliyun.com' /etc/chrony/chrony.conf
    grep -q '^makestep' /etc/chrony/chrony.conf
else
    echo "chrony.conf missing after package install" >&2; exit 1
fi

echo "[setup-rootfs] enable services"
# NetworkManager 系统连接文件权限要求 0600（overlay 经 cp -a 带入，显式确保）
chown root:root /etc/NetworkManager/system-connections/e11-eth0.nmconnection
chmod 0600 /etc/NetworkManager/system-connections/e11-eth0.nmconnection
test "$(stat -c '%u:%g:%a' /etc/NetworkManager/system-connections/e11-eth0.nmconnection)" = 0:0:600
# Ubuntu Base 的 /usr/lib/NetworkManager/conf.d/10-globally-managed-devices.conf
# 只托管 wifi/gsm/cdma；overlay 在 /etc 用同名文件覆盖以托管 eth0 + DHCP。
# Ubuntu 24.04 默认以 ssh.socket 做套接字激活；若同时 enable ssh.service 会争用 22 端口
# No SMART-capable drive is normal on USB/eMMC. Keep monitoring when present.
install -d /etc/systemd/system/{smartmontools,nvmf-autoconnect}.service.d
printf '%s\n' '[Service]' 'Environment="smartd_opts=-q nodev0startup"' > /etc/systemd/system/smartmontools.service.d/20-e11.conf
# The packaged unit already orders itself after modprobe@nvme_fabrics.
printf '%s\n' '[Unit]' 'ConditionPathExists=/dev/nvme-fabrics' > /etc/systemd/system/nvmf-autoconnect.service.d/20-e11.conf
mkdir -p /etc/systemd/system/ssh.service.d
cat > /etc/systemd/system/e11-ssh-hostkeys.service <<'EOF'
[Unit]
Description=Create missing E11 SSH host keys
After=local-fs.target
Before=ssh.service

[Service]
Type=oneshot
ExecStart=/usr/bin/ssh-keygen -A
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
cat > /etc/systemd/system/ssh.service.d/10-e11.conf <<'EOF'
[Unit]
Requires=e11-ssh-hostkeys.service
After=e11-ssh-hostkeys.service
EOF
systemctl enable e11-ssh-hostkeys.service ssh.socket
systemctl disable ssh.service 2>/dev/null || true
systemctl enable NetworkManager.service
systemctl enable systemd-resolved.service
# chrony 与 systemd-timesyncd 互斥；镜像未装 timesyncd，仍显式禁用避免冲突
systemctl disable systemd-timesyncd.service 2>/dev/null || true
systemctl enable chrony.service
systemctl is-enabled chrony.service >/dev/null
systemctl enable serial-getty@ttyS2.service
systemctl enable e11-data-init.service
systemctl enable bluetooth.service 2>/dev/null || true
systemctl enable sddm.service
ln -sf /usr/lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service
systemctl set-default graphical.target

echo "[setup-rootfs] apt cleanup"
apt-get clean
rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb

dpkg-query -W -f='${Package} ${Version}\n' > /tmp/rootfs-packages.txt

echo "[setup-rootfs] done"
