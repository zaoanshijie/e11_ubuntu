"""Generate the local response with the installed voice, without recording the user."""
import sys, wave, array
from pathlib import Path
sys.path.insert(0,str(Path.cwd()/'lib'))
import sherpa_onnx as so
v=so.OfflineTtsVitsModelConfig(model='tts/zh_CN-xiao_ya-medium.onnx',tokens='tts/tokens.txt',lexicon='tts/lexicon.txt')
tts=so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(vits=v,num_threads=2)))
r=tts.generate('我在，请说。',sid=0,speed=1.12)
samples=array.array('h',(int(max(-1,min(1,s))*22000) for s in r.samples))
if not r.sample_rate//3 < len(samples) < r.sample_rate*8 or max(samples)<50:raise ValueError('invalid speech')
with wave.open('reply.wav','wb') as w:
    w.setparams((1,2,r.sample_rate,0,'NONE','NONE'))
    w.writeframes(samples.tobytes())
