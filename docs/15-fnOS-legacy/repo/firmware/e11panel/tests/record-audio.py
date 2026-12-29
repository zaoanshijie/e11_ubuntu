from pathlib import Path
import sys,tempfile,subprocess as sp,math,time,array,json
sys.path.insert(0,sys.argv[1])
import panel as p
with tempfile.TemporaryDirectory(dir='/dev/shm',prefix='e11-audio-') as d:
 p.BASE=Path(d)
 p.cfg['video']=''
 for audio in [True,False]:
  p.cfg['audio']=audio
  before=time.monotonic()
  p.record()
  print('start time',time.monotonic()-before,flush=True)
  try:
   time.sleep(2)
   if audio:
    assert p.amix('Left')<=135
    tone=array.array('h',(int(8500*math.sin(math.tau*997*(i//2)/48000)) for i in range(96000))).tobytes()
    sp.run(['aplay','-q','-D','hw:rockchipi2s1sou,0','-t','raw','-r','48000','-c','2','-f','S16_LE'],input=tone,check=True)
    time.sleep(3)
   else:time.sleep(2)
  finally:p.finish()
  path=str(p.target)
  streams=json.loads(sp.check_output(['ffprobe','-v','error','-show_entries','stream=codec_name,duration,start_time,sample_rate,channels,width,height','-of','json',path]))['streams']
  print(streams,flush=True)
  assert len(streams)==1+audio
  if audio:
   samples=array.array('h',sp.check_output(['ffmpeg','-v','error','-i',path,'-map','0:a','-f','s16le','-']))
   weights=[complex(math.cos(math.tau*997*j/16000),math.sin(math.tau*997*j/16000)) for j in range(4000)]
   levels=[round(abs(sum(x*y for x,y in zip(samples[i:i+4000],weights)))/2000,2) for i in range(0,len(samples)-3999,4000)]
   print('997 Hz, 250ms',levels,flush=True)
   assert max(levels)>10
print('PASS')
