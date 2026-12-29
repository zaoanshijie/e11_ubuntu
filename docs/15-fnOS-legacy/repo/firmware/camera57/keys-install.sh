#!/bin/sh
set -eu
cp -an /usr/local/sbin/e11-camera phase2-backup/e11-camera-prephoto
sed -i 's|/run/e11cam\.|/tmp/e11cam.|g' /usr/local/sbin/e11-camera
install -m755 pan57 /usr/local/sbin/e11-pan
install -m644 power57.py /usr/local/lib/e11-gc2083/
install -m755 e11-snap /usr/local/sbin/
install -m644 e11-snap.service e11-power.service /etc/systemd/system/
python3 - <<'PY'
from pathlib import Path
p=Path('/usr/local/bin/e11-volkeys.py')
s=Path('phase2-backup/volkeys-prephoto.py').read_text()
i=s.index('            elif code == KEY_MICMUTE:')
j=s.index('if __name__',i)
s=s[:i]+'''            elif code == KEY_MICMUTE and value == 1:
                log("?????")
                subprocess.run(["systemctl","--no-block","start","e11-snap.service"],check=False)


'''+s[j:]
s=s.replace('????????','?????')
compile(s,str(p),'exec')
p.write_text(s)
PY
systemctl daemon-reload
systemctl stop e11-volkeys
for side in Left Right;do amixer -q -c rockchipi2s1sou cset "name=Playback Volume $side" 128;done
systemctl start e11-volkeys e11-power
sleep 1
systemctl is-active e11-power e11-volkeys
journalctl -u e11-power -n 3 --no-pager
