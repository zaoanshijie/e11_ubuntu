#!/usr/bin/python3
"""Only .57 with unbound RK809 on I2C0. Handle short press pairs."""
import os,sys,time,fcntl,subprocess
from pathlib import Path
fd=os.open('/dev/i2c-0',os.O_RDWR|os.O_CLOEXEC)
def read(r):
 if os.write(fd,bytes([r]))!=1: raise IOError()
 return os.read(fd,1)[0]
def events():
 if Path('/sys/bus/i2c/devices/0-0020').exists(): raise RuntimeError('PMIC is bound')
 fcntl.ioctl(fd,0x703,0x20)
 bits=read(0xf8)&3
 if bits and os.write(fd,bytes([0xf8,bits]))!=2: raise IOError()
 return bits
fcntl.ioctl(fd,0x703,0x20)
if (read(0xed),read(0xee))!=(0x80,0x9a): raise RuntimeError('unexpected PMIC')
events()
armed='--enable' in sys.argv
print('double press mode', 'poweroff' if armed else 'dry run',flush=True)
first=down=None
last=time.monotonic()
while True:
 time.sleep(.06)
 bits=events()
 now=time.monotonic()
 if now-last>.45:
  first=down=None;last=now;continue
 last=now
 if first and now-first>3:first=None
 if not bits:continue
 print("edge",bits,round(now,3),flush=True)
 if bits&1:
  down=now
 if bits&2:
  if down is None or now-down>1.1:
   down=first=None;continue
  down=None
  if first is None:
   first=now
   print('short press 1',flush=True)
  elif .16<=now-first<=3:
   print('double press %.2fs'% (now-first),flush=True)
   first=None
   if armed:
    subprocess.run(['/usr/bin/systemctl','poweroff'],check=True)
    break

