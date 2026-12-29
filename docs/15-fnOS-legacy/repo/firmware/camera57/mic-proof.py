import subprocess,math,array
rate=16000
t=997
p=subprocess.Popen(['arecord','-q','-D','hw:E11PDM,0','-t','raw','-r','16000','-c','4','-f','S16_LE','-d','3'],stdout=subprocess.PIPE)
tone=array.array('h',(int(9000*math.sin(math.tau*t*(i//2)/48000)) for i in range(96000))).tobytes()
for n in range(3):
 if n==1:
  a=subprocess.Popen(['aplay','-q','-D','hw:rockchipi2s1sou,0','-t','raw','-r','48000','-c','2','-f','S16_LE'],stdin=subprocess.PIPE)
  import threading
  tr=threading.Thread(target=a.communicate,args=(tone,));tr.start()
 v=array.array('h',p.stdout.read(128000))
 if len(v)!=64000:raise RuntimeError(len(v))
 w=[complex(math.cos(math.tau*t*j/rate),math.sin(math.tau*t*j/rate)) for j in range(8000)]
 print('before tone after'.split()[n],[round(abs(sum(x*y for x,y in zip(v[16000+k::4],w)))/4000,2) for k in range(4)])
tr.join();print('playback',a.returncode,'capture',p.wait())
