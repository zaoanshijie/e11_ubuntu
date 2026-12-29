#!/usr/bin/env python3
"""Sample E11 SARADC channel 0 raw value and adc-keys EV_KEY events.

Run on the device (Linux): python3 /tmp/keyraw.py
Writes /tmp/keyraw.log for 30 minutes: raw value changes and EV_KEY events.
Press VOL+ / VOL- each for 1-2 s, then read the log to see the pressed raw
values (idle raw is 1023). Used to calibrate the U-Boot adc-keys thresholds.
"""
import time, os, select, struct, glob
p='/sys/bus/iio/devices/iio:device0/in_voltage0_raw'
evpath=None
for e in glob.glob('/sys/class/input/event*'):
    try:
        if open(e+'/device/name').read().strip()=='adc-keys':
            evpath='/dev/input/'+os.path.basename(e)
    except Exception: pass
log=open('/tmp/keyraw.log','w',buffering=1)
log.write('START ev=%s\n' % evpath)
ev=os.open(evpath, os.O_RDONLY|os.O_NONBLOCK) if evpath else None
last=None; t0=time.time()
while time.time()-t0 < 1800:
    try: raw=int(open(p).read())
    except Exception: raw=-1
    if last is None or abs(raw-last)>8:
        log.write('%.2f raw=%d\n' % (time.time()-t0, raw)); last=raw
    if ev is not None:
        try:
            r,_,_=select.select([ev],[],[],0.02)
            if r:
                d=os.read(ev, 24)
                if len(d)==24:
                    _,_,typ,code,val=struct.unpack('llHHi', d)
                    if typ==1: log.write('%.2f EV code=%d val=%d\n' % (time.time()-t0, code, val))
        except Exception: pass
    time.sleep(0.06)
log.write('END\n')
