#!/bin/sh
set -eu
cmp phase2-backup/e11-volkeys.py /usr/local/bin/e11-volkeys.py
sed -i 's/^CARD = "0"/CARD = "rockchipi2s1sou"/' /usr/local/bin/e11-volkeys.py
if [ ! -e /etc/asound.conf ];then
cat >/etc/asound.conf <<'EOF'
pcm.!default {
 type asym
 playback.pcm "plughw:rockchipi2s1sou,0"
 capture.pcm "plughw:E11PDM,0"
}
ctl.!default { type hw card "rockchipi2s1sou" }
EOF
fi
chmod 644 /etc/systemd/system/e11-gc2083.service.d/light.conf
systemctl restart e11-volkeys
amixer scontrols
aplay -q -D default -d 1 -c2 -f S16_LE -r 48000 -t raw /dev/zero
arecord -q -t raw -D hw:E11PDM,0 -f S16_LE -r 16000 -c4 -d 2 | python3 -c 'import array,sys,statistics
a=array.array("h",sys.stdin.buffer.read())
for j in range(4):
 b=a[3200+j::4]; print(j,len(b),min(b),max(b),round(statistics.pstdev(b),2),len(set(b)))'
systemctl is-active e11-volkeys e11-backlight e11-rtsp
modprobe spidev
echo spidev >/sys/bus/spi/devices/spi3.0/driver_override
echo spi3.0 >/sys/bus/spi/drivers/spidev/bind
ls -l /dev/spidev3.0
