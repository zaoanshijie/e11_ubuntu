import urllib.request as u,json,time,subprocess as sp
from pathlib import Path
base=Path('/vol1/1000')
headers={'Authorization':'Bearer '+(base/'E11-面板访问码.txt').read_text().strip()}
def req(route='/api',**args):
 return u.urlopen(u.Request('http://127.0.0.1:18657'+route,json.dumps(args).encode(),headers),timeout=30)
def a(op='state',value=None,**kw):
 with req(op=op,value=value,**kw) as r:return json.load(r)
s=a()
print(s,flush=True)
import tempfile,urllib.error
assert not s['playing'] and not s['rec'] and s['keys']
for path in ['../','/etc','Photos/../Music']:
 try:a('list',path);raise AssertionError()
 except urllib.error.HTTPError as e:assert e.code==400
print('folder validation passed')
with tempfile.TemporaryDirectory(dir=base,prefix='E11Verify') as t:
 try:
  for file in ['01.wav','02.wav']:
   sp.run(['ffmpeg','-loglevel','error','-f','lavfi','-i','anullsrc=r=48000:cl=stereo','-t','1.5',t+'/'+file],check=True)
  a('folder',Path(t).name,kind='music')
  for mode,first,expected in [('顺序播放','02.wav',None),('单曲循环','01.wav','01.wav'),('列表循环','02.wav','01.wav'),('随机播放','01.wav','02.wav')]:
   a('mode',mode);a('play',first);time.sleep(2.25)
   state=a()
   print(mode,state['track'],state['playing'],flush=True)
   assert (state['track'] if state['playing'] else None)==expected
   a('stop')
 finally:
  a('stop');a('folder',s['cfg']['music'],kind='music');a('mode',s['cfg']['mode'])
print('PASS')
