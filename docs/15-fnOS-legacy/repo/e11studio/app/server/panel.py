#!/usr/bin/python3
"""AIUniBOX E11 LAN controller. All media tasks belong to the service."""
import errno, tempfile
import fcntl, json, math, os, queue, random, re, secrets, shutil, signal, struct
import subprocess as sp
import threading as th
import time, urllib.request
from datetime import datetime
import socketserver, socket, pwd
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

BASE=Path('/vol1/1000')
DATA=BASE/'.e11-panel'
DATA.mkdir(exist_ok=True,mode=0o700)
if DATA.is_symlink(): raise RuntimeError('invalid state directory')
KEY=BASE/'E11-面板访问码.txt'
if not KEY.exists():
    with KEY.open('x') as f: f.write(secrets.token_hex(10)+'\n')
if KEY.is_symlink(): raise RuntimeError('invalid code file')
code=KEY.read_text().strip()
if len(code)<12: raise RuntimeError('invalid code')
ROOT=Path(__file__).resolve().parent
RTSP='rtsp://127.0.0.1:8554/e11'
AUDIO={'.mp3','.flac','.wav','.m4a','.aac','.opus','.ogg','.wma','.ape','.alac'}
CARD='rockchipi2s1sou'
cfg=dict(audio=True,music='Music',photo='Photos/E11',video='Videos/E11',mode='顺序播放',step=3,answer='拍照')
prefs=DATA/'prefs.json'
if prefs.is_file(): cfg.update(json.loads(prefs.read_text()))
lock=th.RLock()
closing=th.Event()
listeners=set()
st=dict(track='',playing=False,paused=False,elapsed=0,duration=0,deadline=0,
        rec=0,ready=False,error='',last='',keys=False,volume=None,services={})
def background(fn,*args):
    th.Thread(target=fn,args=args,daemon=True).start()
def warn(msg):
    st['error']=str(msg)[:160]
    print(st['error'],flush=True)
def persist():
    t=DATA/'prefs.tmp'
    t.write_text(json.dumps(cfg,ensure_ascii=False))
    t.replace(prefs)
def directory(s,create=False):
    p=BASE
    if not isinstance(s,str) or len(s)>1024: raise ValueError('目录无效')
    for part in s.split('/') if s else []:
        if not part or part.startswith(('.','@')) or '\x00' in part or '\\' in part: raise ValueError('仅支持个人目录')
        p=p/part
        if p.is_symlink(): raise ValueError('不支持链接目录')
        if create: p.mkdir(exist_ok=True)
        if not p.is_dir(): raise ValueError('目录不存在，请重新选择')
    return p
for k in ('music','photo','video'): directory(cfg[k],True)
def listing(s):
    dirs,files=[],[]
    for p in directory(s).iterdir():
        if p.name.startswith(('.','@')) or p.is_symlink():continue
        if p.is_dir(): dirs.append(p.name)
        elif p.suffix.lower() in AUDIO and p.is_file(): files.append(p.name)
    return dict(dirs=sorted(dirs,key=str.casefold),files=sorted(files,key=str.casefold))
def amix(side,v=None):
    out=sp.check_output(['amixer','-c',CARD,'cget' if v is None else 'cset','name=Playback Volume '+side]+([] if v is None else [str(v)]),timeout=3,text=True)
    return int(re.search(r':\s*values=(\d+)',out)[1])
mixlock=th.Lock()
def volume(v=None,delta=0):
    with mixlock:
        if v is None:v=amix('Left')
        if delta or v!=st['volume'] or v==0:
            v=min(208,max(0,int(v)+delta))
            amix('Left',v)
            amix('Right',v)
        st['volume']=v
def status_loop():
    while not closing.is_set():
        try:
            with mixlock: st['volume']=amix('Left')
            units=['e11-gc2083','e11-rtsp','e11-onvif','e11-power']
            out=sp.run(['systemctl','is-active',*units],capture_output=True,text=True,timeout=4)
            st['services']=dict(zip(units,out.stdout.splitlines()))
            st['mic']='E11PDM' in Path('/proc/asound/cards').read_text()
            st['free']=round(shutil.disk_usage(BASE).free/2**30,2)
            st['temp']=round(int(Path('/sys/class/thermal/thermal_zone0/temp').read_text())/1000,1)
        except Exception as e:print(type(e).__name__,flush=True)
        closing.wait(3)

# The ALSA sink controls pacing. Slow browser clients only drop their own packets.
generation=0
player=None
decoder=None
musiclock=th.RLock()
def halt(p):
    if p and p.poll() is None:
        p.terminate()
        try:p.wait(1)
        except sp.TimeoutExpired:p.kill();p.wait()
def stop_music(clear=True):
    global generation
    with musiclock:
        generation+=1
        st.update(playing=False,paused=False,elapsed=0)
        if clear:st['deadline']=0
        halt(decoder)
        halt(player)
def choose(files,direction=1,auto=False):
    if not files: raise ValueError('音乐目录里还没有可播放的文件')
    track=st['track']
    if track not in files:return random.choice(files) if cfg['mode']=='随机播放' else files[0]
    if auto and cfg['mode']=='单曲循环':return track
    if cfg['mode']=='随机播放':return random.choice([x for x in files if x!=track] or files)
    i=files.index(track)+direction
    if auto and i==len(files) and cfg['mode']=='顺序播放':return None
    return files[i%len(files)]
def play(name=None,direction=1):
    with musiclock:
        files=listing(cfg['music'])['files']
        if name is None:name=choose(files,direction)
        if name not in files:raise ValueError('请选择当前目录的音乐')
        stop_music(False)
        st.update(track=name,playing=True,duration=0,error='')
        background(play_loop,generation,name)
def play_loop(gen,name):
    global player,decoder
    try:
        while gen==generation and not closing.is_set():
            path=directory(cfg['music'])/name
            if path.is_symlink() or not path.is_file():raise ValueError('音乐文件已移动')
            opts=['-v','error','-protocol_whitelist','file,pipe','-format_whitelist','mp3,flac,wav,mov,mp4,m4a,3gp,3g2,mj2,aac,ogg,asf,ape']
            probe=sp.run(['ffprobe',*opts,'-show_entries','format=duration','-of','csv=p=0',str(path)],capture_output=True,text=True,timeout=8)
            try:dur=float(probe.stdout)
            except ValueError:dur=0
            with musiclock:
                if gen!=generation:return
                st.update(track=name,duration=dur if math.isfinite(dur) else 0,elapsed=0)
                decoder=d=sp.Popen(['ffmpeg','-nostdin',*opts,'-i',str(path),'-vn','-ac','2','-ar','48000','-f','s16le','pipe:1'],stdout=sp.PIPE)
                player=p=sp.Popen(['aplay','-q','-D','plughw:'+CARD+',0','-t','raw','-f','S16_LE','-r','48000','-c','2','--buffer-time=180000'],stdin=sp.PIPE)
            count=0
            while gen==generation:
                if st['paused']:time.sleep(.08);continue
                chunk=d.stdout.read(7680)
                if not chunk:break
                p.stdin.write(chunk)
                if gen!=generation:return
                count+=len(chunk)
                st['elapsed']=round(count/192000,2)
                for q in tuple(listeners):
                    try:q.put_nowait(chunk)
                    except queue.Full:pass
            p.stdin.close()
            if p.wait() or d.wait() or not count:raise ValueError('解码或播放失败，请检查文件和声卡占用')
            if gen!=generation:return
            name=choose(listing(cfg['music'])['files'],auto=True)
            if not name:break
    except Exception as e:
        if gen==generation:warn('音箱播放失败，请检查格式和声卡占用')
    finally:
        with musiclock:
            if gen==generation:stop_music(False)
def toggle():
    if st['playing']:st['paused']=not st['paused']
    else:play(st['track'] or None)

capture=th.Lock()
recorder=None
target=None
def reserve():
    if shutil.disk_usage(BASE).free<512*1024**2:raise ValueError('剩余空间不足 512 MB，已停止写入')
def output(k,suffix):
    reserve()
    return directory(cfg[k])/datetime.now().strftime('E11_%Y%m%d_%H%M%S_%f'+suffix)
def snapshot():
    if not capture.acquire(False):raise ValueError('拍照中，请稍候')
    try:
        path=output('photo','.jpg')
        shot=sp.run(['/usr/local/sbin/e11-camera','jpg'],capture_output=True,timeout=12) if not st['rec'] else None
        if not shot or shot.returncode or not shot.stdout:
            shot=sp.run(['ffmpeg','-nostdin','-v','error','-rtsp_transport','tcp','-i',RTSP,'-frames:v','1','-q:v','2','-f','mjpeg','pipe:1'],capture_output=True,timeout=15)
        if shot.returncode or not shot.stdout.startswith(b'\xff\xd8'):raise ValueError('拍照失败，请检查摄像头服务')
        with path.open('xb') as f:f.write(shot.stdout)
        st['last']=str(path.relative_to(BASE))
        return st['last']
    finally:capture.release()
microphone=None
def record():
    global recorder,target,microphone
    if recorder:raise ValueError('正在录像')
    target=output('video','.mp4')
    audio=cfg['audio']
    args=['ffmpeg','-nostdin','-v','error','-n','-rtsp_transport','tcp',
          '-thread_queue_size','512','-analyzeduration','100000','-probesize','65536','-i',RTSP]
    # Start ALSA only after the on-demand RTSP input has completed probing.
    with tempfile.TemporaryDirectory(prefix='e11-rec-') as tmp:
        fifo=Path(tmp)/'mic'
        if audio:
            os.mkfifo(fifo,0o600)
            args+=['-thread_queue_size','128','-f','s16le','-ar','16000','-ac','4',
                   '-probesize','4096','-analyzeduration','1','-i',str(fifo),
                   '-map','0:v:0','-map','1:a:0','-af','pan=mono|c0=0.25*c0+0.25*c1+0.25*c2+0.25*c3,volume=12dB,alimiter=limit=0.90:level=false',
                   '-c:a','aac','-b:a','64k']
        else:args+=['-map','0:v:0']
        args+=['-c:v','copy','-movflags','+frag_keyframe+empty_moov+default_base_moof',str(target)]
        p=sp.Popen(args)
        try:
            if audio:
                end=time.monotonic()+13
                while True:
                    if p.poll() is not None or time.monotonic()>end or closing.is_set():
                        raise ValueError('视频连接超时，请检查 RTSP 服务')
                    try:fd=os.open(fifo,os.O_WRONLY|os.O_NONBLOCK)
                    except OSError as e:
                        if e.errno!=errno.ENXIO:raise
                        time.sleep(.025)
                    else:break
                with os.fdopen(fd,'wb') as pipe:
                    os.set_blocking(fd,True)
                    microphone=sp.Popen(['arecord','-q','-D','hw:E11PDM,0','-t','raw',
                         '-r','16000','-c','4','-f','S16_LE','--period-time=32000','--buffer-time=128000'],stdout=pipe)
                time.sleep(.22)
                if microphone.poll() is not None:raise ValueError('麦克风不可用或被占用，请检查声卡，或关闭录像收音')
            recorder=p
            st.update(rec=time.time(),ready=False)
        except Exception:
            halt(microphone);microphone=None;halt(p)
            if target.is_file() and target.stat().st_size<1024:target.unlink()
            raise
def finish():
    global recorder,microphone
    p=recorder
    if not p:return
    recorder=None
    st.update(rec=0,ready=False)
    try:
        if p.poll() is None:
            p.send_signal(signal.SIGINT)
            try:p.wait(8)
            except sp.TimeoutExpired:halt(p)
    finally:
        halt(microphone);microphone=None
    if not target.exists() or target.stat().st_size<1024:raise ValueError('录像未生成，请等待视频接通后再停止')
    st['last']=str(target.relative_to(BASE))
    info=sp.run(['ffprobe','-v','error','-show_entries','stream=codec_type','-of','csv=p=0',str(target)],capture_output=True,text=True,timeout=5)
    if 'video' not in info.stdout:raise ValueError('录像文件缺少视频轨，请检查摄像头')
    if cfg['audio'] and 'audio' not in info.stdout:raise ValueError('录像缺少音轨，请检查麦克风')
    return st['last']
def watchdog():
    while not closing.wait(.4):
        try:
            if st['deadline'] and time.time()>=st['deadline']:stop_music()
            with lock:
                if recorder:
                    st['ready']=target.exists() and target.stat().st_size>1024
                    if microphone and microphone.poll() is not None:
                        finish();warn('麦克风采集中断，录像已停止')
                    elif recorder.poll() is not None or (not st['ready'] and time.time()-st['rec']>20):
                        finish();warn('录像流已中断')
                    elif shutil.disk_usage(BASE).free<512*1024**2:
                        finish();warn('空间不足，录像已停止')
        except Exception as e:warn(e)
def pan(x):
    body=f'<s:Envelope xmlns:s="http://www.w3.org/2003/05/soap-envelope"><s:Body><ContinuousMove xmlns="http://www.onvif.org/ver20/ptz/wsdl"><Velocity><PanTilt x="{x}" y="0"/></Velocity></ContinuousMove></s:Body></s:Envelope>'
    with urllib.request.urlopen('http://127.0.0.1:18089/onvif/ptz_service',body.encode(),timeout=3) as res:res.read()
def key_action():
    try:
        if cfg['answer']=='拍照':snapshot()
        elif cfg['answer']=='播放 / 暂停':toggle()
        elif cfg['answer']=='下一首':play()
        elif cfg['answer']=='录像 / 停止':
            with lock:
                if recorder:finish()
                else:record()
    except Exception as e:warn(e)
def keys():
    # Exclusive read on adc-keys only. Closing the fd restores the original daemon.
    while not closing.is_set():
        try:
            with open('/dev/input/by-path/platform-adc-keys-event','rb',buffering=0) as dev:
                fcntl.ioctl(dev,0x40044590,1)
                st['keys']=True
                while not closing.is_set():
                    _,_,typ,key,val=struct.unpack('llHHi',dev.read(24))
                    if typ!=1 or not val:continue
                    if key in (114,115):volume(delta=cfg['step']*(2 if key==115 else -2))
                    if key==248 and val==1:background(key_action)
        except Exception as e:
            st['keys']=False
            print('keys',type(e).__name__,flush=True)
            closing.wait(4)
def action(a):
    op=a.get('op')
    v=a.get('value')
    if op=='state':return dict(st,cfg=cfg,now=time.time())
    if op=='list':return listing(v)
    if op=='photo':return dict(saved=snapshot())
    if op=='pan':pan(-1 if v=='left' else 1);return {}
    if op=='folder':
        k=a['kind']
        if k not in ('music','photo','video'):raise ValueError('目录类型无效')
        directory(v,True)
        if k=='music' and v!=cfg[k]:
            stop_music();st.update(track='',duration=0)
        cfg[k]=v;persist()
    elif op=='play':play(v)
    elif op=='toggle':toggle()
    elif op=='next':play()
    elif op=='prev':play(direction=-1)
    elif op=='stop':stop_music()
    elif op=='volume':volume(int(v))
    elif op=='timer':
        minutes=float(v)
        if not 0<=minutes<=1440:raise ValueError('定时范围为 0 到 1440 分钟')
        st['deadline']=time.time()+minutes*60 if minutes else 0
    elif op in ('mode','step','answer'):
        allowed={'mode':['顺序播放','随机播放','列表循环','单曲循环'],'step':[1,2,3,5],'answer':['拍照','播放 / 暂停','下一首','录像 / 停止']}
        if v not in allowed[op]:raise ValueError('选项无效')
        cfg[op]=v;persist()
    elif op=='audio':
        with lock:
            if recorder:raise ValueError('请先停止录像再调整收音')
            if type(v)!=bool:raise ValueError('开关状态无效')
            cfg['audio']=v;persist()
    elif op=='record':
        with lock:record()
    elif op=='finish':
        with lock:return dict(saved=finish())
    elif op=='clear':st['error']=''
    else:raise ValueError('未知操作')
    return {}
class DesktopServer(socketserver.ThreadingUnixStreamServer):
    daemon_threads=True
    def verify_request(self,conn,addr):
        cred=conn.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12)
        uid=struct.unpack('3i',cred)[1]
        return uid in (0,pwd.getpwnam('www-data').pw_uid)
class Request(BaseHTTPRequestHandler):
    def route(self):
        self.desktop=isinstance(self.server,DesktopServer)
        self.path=self.path.split('?',1)[0]
        if not self.desktop:return True
        prefix='/app/e11panel'
        if self.path==prefix or self.path.startswith(prefix+'/'):
            self.path=self.path[len(prefix):] or '/'
        if self.headers.get('X-Trim-Userid')!='1000' or self.headers.get('X-Trim-Isadmin','').lower()!='true':
            self.reply({'error':'请使用本机管理员账号登录飞牛桌面'},status=403)
            return False
        if self.command=='POST' and self.headers.get('X-E11-Desktop')!='1':
            self.reply({'error':'请从面板发起操作'},status=403)
            return False
        return True
    def log_message(self,*a):pass
    def reply(self,data,typ='application/json',status=200):
        if not isinstance(data,bytes):data=json.dumps(data,ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header('Content-Type',typ)
        self.send_header('Cache-Control','no-store')
        self.send_header('X-Content-Type-Options','nosniff')
        self.send_header('X-Frame-Options','SAMEORIGIN' if self.desktop else 'DENY')
        self.send_header('Content-Length',str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    def do_GET(self):
        if not self.route():return
        if self.path=="/trim.js" and self.desktop:return self.reply((ROOT/"trim.js").read_bytes(),"text/javascript")
        if self.path in ('/','/index.html'):self.reply((ROOT/'index.html').read_bytes(),'text/html; charset=utf-8')
        elif self.path=='/icon.png':self.reply((ROOT.parent/'ui/images/icon_64.png').read_bytes(),'image/png')
        else:self.send_error(404)
    def do_POST(self):
        if not self.route():return
        self.connection.settimeout(12)
        auth=self.headers.get('Authorization','')
        if not self.desktop and not secrets.compare_digest(auth.encode(),('Bearer '+code).encode()):
            time.sleep(.35)
            return self.reply({'error':'访问码不正确'},status=401)
        try:
            if self.path=='/listen':
                if len(listeners)>=4:raise ValueError('试听人数已满')
                self.send_response(200);self.send_header('Content-Type','application/octet-stream')
                self.send_header('X-Accel-Buffering','no');self.send_header('Cache-Control','no-store');self.end_headers()
                q=queue.Queue(8);listeners.add(q)
                try:
                    while not closing.is_set():
                        try:data=q.get(timeout=1)
                        except queue.Empty:data=bytes(3840)
                        self.wfile.write(data)
                finally:listeners.discard(q)
                return
            if self.path=='/preview':
                self.send_response(200);self.send_header('Content-Type','multipart/x-mixed-replace; boundary=ffmpeg')
                self.send_header('X-Accel-Buffering','no');self.send_header('Cache-Control','no-store');self.end_headers()
                p=sp.Popen(['ffmpeg','-nostdin','-v','error','-rtsp_transport','tcp','-i',RTSP,'-vf','fps=4,scale=640:-2','-threads','1','-q:v','5','-f','mpjpeg','pipe:1'],stdout=sp.PIPE)
                try:
                    while not closing.is_set():
                        buf=p.stdout.read1(32768)
                        if not buf:break
                        self.wfile.write(buf)
                finally:halt(p)
                return
            n=int(self.headers.get('Content-Length','0'))
            if self.path!='/api' or not 0<n<=8192:raise ValueError('请求无效')
            obj=json.loads(self.rfile.read(n))
            if str(obj.get("op","")).startswith("studio."):
                if not self.desktop:
                    return self.reply({"error":"请从飞牛管理员桌面设置小飞"},status=403)
                import studio
                return self.reply(studio.handle(obj))
            self.reply(action(obj))
        except (BrokenPipeError,ConnectionResetError):pass
        except Exception as e:
            print(type(e).__name__,flush=True)
            self.reply({'error':str(e) if isinstance(e,ValueError) else '操作失败，请检查目录或硬件服务'},status=400)
if __name__=='__main__':
    srv=ThreadingHTTPServer(('0.0.0.0',18657),Request)
    sock=Path('/run/e11panel/app.sock')
    if sock.is_socket():sock.unlink()
    gw=DesktopServer(str(sock),Request)
    sock.chmod(0o666)
    import studio
    studio.deploy_start()
    background(gw.serve_forever)
    def quit_now(*_):
        closing.set()
        background(srv.shutdown)
    signal.signal(signal.SIGTERM,quit_now)
    for fn in (keys,watchdog,status_loop):background(fn)
    try:srv.serve_forever()
    finally:
        closing.set()
        stop_music()
        with lock:finish()
        gw.shutdown();gw.server_close()
        srv.server_close()
