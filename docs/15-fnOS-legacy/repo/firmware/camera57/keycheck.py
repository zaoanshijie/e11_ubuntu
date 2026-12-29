import os,time,fcntl,datetime
f=os.open('/dev/i2c-0',os.O_RDWR)
fcntl.ioctl(f,0x703,0x20)
def pm(r):
 os.write(f,bytes([r]))
 return os.read(f,1)[0]
adc=[open('/sys/bus/iio/devices/iio:device0/in_voltage%d_raw'%i) for i in range(8)]
def read(a):
 a.seek(0)
 return int(a.read())
last=[read(a) for a in adc]; p=pm(0xf8)
print(datetime.datetime.now(),last,'irq',hex(p),flush=True)
for _ in range(4500):
 time.sleep(.05)
 try:now=[read(a) for a in adc]; q=pm(0xf8)
 except (OSError,ValueError):continue
 if q!=p or any(abs(i-j)>110 for i,j in zip(last,now)):
  print(datetime.datetime.now(),now,'irq',hex(q),flush=True)
  last=now;p=q
