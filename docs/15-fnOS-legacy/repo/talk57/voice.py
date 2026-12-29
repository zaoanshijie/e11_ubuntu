import sys,os,wave,time,array,math
from pathlib import Path
root=Path(__file__).resolve().parent
os.chdir(root)
wakepath=root.parent/'e11-wake57'
sys.path.insert(0,str(wakepath/'lib'))
import sherpa_onnx as so
def asr():
 return so.OfflineRecognizer.from_zipformer_ctc(model="asr/model.int8.onnx",tokens="asr/tokens.txt",num_threads=2)
def transcribe(a,samples):
 s=a.create_stream()
 s.accept_waveform(16000,samples)
 a.decode_stream(s)
 return s.result.text.strip()
def tts():
 v=so.OfflineTtsVitsModelConfig(model="tts/zh_CN-xiao_ya-medium.onnx",tokens="tts/tokens.txt",lexicon="tts/lexicon.txt")
 cfg=so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(vits=v,num_threads=2),rule_fsts="tts/phone.fst,tts/date.fst,tts/number.fst")
 return so.OfflineTts(cfg)
if __name__=="__main__":
 t=time.monotonic()
 a=asr()
 print('load asr',time.monotonic()-t)
 for file in ['q1.wav','q2.wav','q3.wav']:
  with wave.open(file) as w:
   samples=[x/32768 for x in array.array('h',w.readframes(w.getnframes()))]
  t=time.monotonic();print(transcribe(a,samples),time.monotonic()-t)
 t=time.monotonic();v=tts();print('load tts',time.monotonic()-t)
 t=time.monotonic();r=v.generate('中国的首都是北京。',sid=0,speed=1.1);print('speak',time.monotonic()-t,dir(r))
 print(len(r.samples),r.sample_rate)
