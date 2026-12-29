#!/usr/bin/python3
import os, sys, time, wave, subprocess as sp, array, signal, json
from pathlib import Path
import socket
from deploy import ACTIVE as root
busy=Path('/run/e11studio-localvoice/busy')
def recording_busy():
    try:
        procs=sp.run(['pgrep','-u',str(os.getuid()),'-x','arecord'],capture_output=True,timeout=1)
        return len(procs.stdout.splitlines())>1
    except Exception:
        return True
def playback_busy():
    try:
        return 'RUNNING' in Path('/proc/asound/card0/pcm0p/sub0/status').read_text()
    except Exception:
        return True
def nasctl_op(op):
    try:
        with socket.socket(socket.AF_UNIX) as c:
            c.settimeout(0.8)
            c.connect('/run/e11studio-nasctl/sock')
            c.sendall((json.dumps({'op':op})+'\n').encode('utf-8'))
            raw=c.makefile('rb').readline(512).decode('utf-8').strip()
            return json.loads(raw) if raw else {}
    except Exception:
        return {}
def wake_duck():
    return bool(nasctl_op('wake_duck').get('ok'))
def wake_restore():
    nasctl_op('wake_restore')
def notify():
    try:
        with socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM) as c:
            c.settimeout(.1)
            c.sendto(b'Q','/run/e11studio-localvoice/notify')
        return True
    except OSError:
        print('voice link unavailable')
        return False
os.chdir(root)
sys.path.insert(0,str(root/'lib'))
os.environ["ALSA_CONFIG_PATH"]=str(Path(__file__).resolve().with_name("audio.conf"))
import sherpa_onnx as so
def net(name):
    return str(next(Path("model").glob(name+"-epoch-12-*.int8.onnx")))
k=so.KeywordSpotter(tokens="model/tokens.txt",encoder=net("encoder"),decoder=net("decoder"),joiner=net("joiner"),keywords_file="/run/e11panel/keywords.txt",num_threads=1,keywords_score=float(os.getenv("SCORE","2.1")),keywords_threshold=float(os.getenv("THRESH","0.10")),num_trailing_blanks=1)
def feed(s,pcm,ch):
    a=array.array("h",pcm)
    if ch==1: x=[v/32768 for v in a]
    else:
        x=[max(-1.,min(1.,(i+j+l+m)/8192.)) for i,j,l,m in zip(a[0::4],a[1::4],a[2::4],a[3::4])]
    s.accept_waveform(16000,x)
    while k.is_ready(s):
        k.decode_stream(s)
        if k.get_result(s):
            k.reset_stream(s)
            return True
    return False
def test():
    for path in sorted(Path("samples").glob("*.wav")):
        if path.name=="temp.wav": continue
        with wave.open(str(path)) as w:
            assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(16000,1,2)
            s=k.create_stream()
            hits=[]
            while data:=w.readframes(512):
                if feed(s,data,1): hits.append(round(w.tell()/16000,2))
            print(path.name,hits)
def live():
    mic=sp.Popen(['/usr/bin/arecord','-q','-D','e11mic','-t','raw','-r','16000','-c','4','-f','S16_LE','--period-time=32000','--buffer-time=128000'],stdout=sp.PIPE)
    reply=None
    def stop(*_): raise SystemExit
    signal.signal(signal.SIGTERM,stop)
    s=k.create_stream()
    until=0
    count=0
    try:
        while True:
            raw=mic.stdout.read(4096)
            if len(raw)!=4096: raise RuntimeError("mic closed")
            count+=1
            if count==5: Path("/run/e11studio-wake/ready").touch()
            if reply is not None:
                if reply.poll() is None: continue
                print("reply exit",reply.returncode)
                if reply.returncode==0 and not recording_busy():
                    if not notify(): wake_restore()
                else:
                    wake_restore()
                reply=None
            if time.monotonic()<until: continue
            if busy.exists(): continue
            if feed(s,raw,4):
                if recording_busy():
                    s=k.create_stream()
                    continue
                if playback_busy():
                    if not wake_duck():
                        s=k.create_stream()
                        continue
                    time.sleep(0.18)
                import display
                display.event('listen','我在，请说')
                print("wake: xiaofei xiaofei")
                until=time.monotonic()+2.6
                s=k.create_stream()
                reply=sp.Popen(['/usr/bin/aplay','-q','-D','plug:e11mix','reply.wav'])
    finally:
        for p in [mic,reply]:
            if p is not None and p.poll() is None:
                p.terminate()
                try: p.wait(timeout=2)
                except sp.TimeoutExpired: p.kill();p.wait()
if __name__=="__main__":
    if sys.argv[1:]==["--live"]: live()
    else: test()
