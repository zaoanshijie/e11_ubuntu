#!/usr/bin/python3
from voice import *
import socket,subprocess as sp,contextlib,collections,struct,re,json
os.environ["ALSA_CONFIG_PATH"]=str(wakepath/'audio.conf')
runtime=Path('/run/e11-localvoice')
FIXED_SHORT='中国的首都是北京。'
FIXED_LONG='今天天气晴朗，微风习习。非常适合出门散步锻炼身体。'
MAX_SESSION_TURNS=10
NOISE_SET={'小飞小飞','小飞','我在请说','谢谢观看','谢谢大家'}
EXIT_SET={'再见','拜拜','退下','退下吧','退出','结束','结束对话','取消','不用了','没事了','没有了','没别的了','好了不用了','可以了','谢谢再见','小飞再见','好的再见','先这样','闭嘴','停止'}
BENCH_MAP={
    b'O1':('q1.wav','offline',FIXED_SHORT),
    b'O2':('q2.wav','offline',FIXED_SHORT),
    b'O3':('q3.wav','offline',FIXED_SHORT),
    b'O4':('q1.wav','offline',FIXED_LONG),
    b'P1':('q1.wav','offline_play',FIXED_SHORT),
    b'P4':('q1.wav','offline_play',FIXED_LONG),
    b'A1':('q1.wav','bench_api',None),
    b'A2':('q2.wav','bench_api',None),
    b'A3':('q3.wav','bench_api',None),
}
N9_MAP={
    b'N9A':'播放牛仔很忙',
    b'N9B':'下一首',
    b'N9C':'音量调到百分之五十',
    b'N9D':'声音大一点',
    b'N9E':'暂停播放',
    b'N9F':'停止播放',
}
S_MAP={
    b'S1':'来点周董的旋律烘托一下气氛',
    b'S2':'这声音太震耳朵了，帮我收着点',
    b'S3':'今天真累啊，安慰我一句，然后顺便换一首歌',
    b'S4':'太吵了先别唱了，让屋里安静会儿',
    b'S5':'帮我瞅瞅盒子的盘是不是快塞满了',
}
def nasctl_call(payload,timeout=5.0):
    try:
        with socket.socket(socket.AF_UNIX) as c:
            c.settimeout(timeout)
            c.connect('/run/e11-nasctl/sock')
            c.sendall((json.dumps(payload,ensure_ascii=False)+'\n').encode('utf-8'))
            raw=c.makefile('rb').readline(8192).decode('utf-8').strip()
            return json.loads(raw) if raw else {}
    except Exception:
        return {}
def clean_text(text):
    return re.sub(r'[^\u3400-\u9fffA-Za-z0-9]','',text)
def is_exit_phrase(text):
    c=clean_text(text)
    return c in EXIT_SET or (2<=len(c)<=8 and any(c.endswith(s) for s in ('再见','拜拜','退下','结束对话','不用了','没事了')))
def query_turn(question,reset=False):
    with socket.socket(socket.AF_UNIX) as c:
        c.settimeout(30)
        c.connect('/run/e11-qwen/api')
        payload=json.dumps({'op':'ask','text':question,'reset':bool(reset)},ensure_ascii=False).encode('utf-8')+b'\n'
        c.sendall(payload)
        raw=c.makefile('rb').readline(4096).decode('utf-8').strip()
        if not raw:return '',None,0
        if raw.startswith('{'):
            obj=json.loads(raw)
            return str(obj.get('answer','')).strip(),obj.get('skill'),int(obj.get('history_turns',0))
        return raw,None,0
def query(question):
    return query_turn(question,reset=True)[0]
def clear_context():
    try:
        with socket.socket(socket.AF_UNIX) as c:
            c.settimeout(5)
            c.connect('/run/e11-qwen/api')
            c.sendall(b'{"op":"clear"}\n')
            raw=c.makefile('rb').readline(512).decode('utf-8').strip()
            return bool(raw and json.loads(raw).get('ok'))
    except Exception:
        return False
def playback_running():
    try:
        return 'RUNNING' in Path('/proc/asound/card0/pcm0p/sub0/status').read_text()
    except Exception:
        return False
def _paced_reader(chunks):
    t_start=None
    idx=0
    def reader(_n):
        nonlocal t_start,idx
        if idx>=len(chunks):return b''
        if t_start is None:t_start=time.monotonic()
        rem=t_start+(idx+1)*0.032-time.monotonic()
        if rem>0:time.sleep(rem)
        out=chunks[idx]
        idx+=1
        return out
    return reader
def _mono_to_chunks(mono,tail_zeros=12):
    chunks=[]
    for off in range(0,len(mono),512):
        blk=mono[off:off+512]
        buf=array.array('h')
        for val in blk:
            s=val//64
            buf.extend((s,s,s,s))
        if len(blk)<512:
            buf.extend([0]*((512-len(blk))*4))
        chunks.append(buf.tobytes())
    zero=b'\x00'*4096
    chunks.extend(zero for _ in range(tail_zeros))
    return chunks
def wav_vad_reader(name):
    with wave.open(name) as w:
        assert (w.getframerate(),w.getnchannels(),w.getsampwidth())==(16000,1,2)
        mono=array.array('h',w.readframes(w.getnframes()))
    chunks=_mono_to_chunks(mono,tail_zeros=12)
    del mono
    return _paced_reader(chunks)
def tts_vad_reader(prompt_text):
    r=v.generate(prompt_text,sid=0,speed=1.05)
    src=r.samples
    sr=r.sample_rate
    n_out=int(len(src)*16000/sr)
    ratio=sr/16000.0
    mono=array.array('h',[0]*(12*512))
    src_len=len(src)
    for i in range(n_out):
        pos=i*ratio
        idx=int(pos)
        frac=pos-idx
        s0=src[idx]
        s1=src[idx+1] if idx+1<src_len else s0
        mono.append(int(max(-1.0,min(1.0,s0+(s1-s0)*frac))*18000))
    mono.extend([0]*(36*512))
    chunks=_mono_to_chunks(mono,tail_zeros=8)
    del r,src,mono
    return _paced_reader(chunks)
def silence_vad_reader(n_frames):
    zero=b'\x00'*4096
    chunks=[zero]*n_frames
    return _paced_reader(chunks)
def listen(meta=None,reader=None,wait_frames=130):
    mic=None
    if reader is None:
        mic=sp.Popen(['arecord','-q','-D','e11mic','-t','raw','-r','16000','-c','4','-f','S16_LE','--period-time=32000','--buffer-time=128000'],stdout=sp.PIPE)
        read_chunk=mic.stdout.read
    else:
        read_chunk=reader
    res=[]
    frames=[]; voiced=0; quiet=0; last=0; pre_frames=0; speech_frames=0; t_last_voiced=None
    try:
        before=collections.deque(maxlen=12)
        while True:
            raw=read_chunk(4096)
            if len(raw)!=4096:raise RuntimeError('mic')
            a=array.array('h',raw)
            x=[(i+j+m+n)*0.25 for i,j,m,n in zip(a[0::4],a[1::4],a[2::4],a[3::4])]
            avg=sum(x)/len(x)
            rms=math.sqrt(sum((val-avg)**2 for val in x)/len(x))
            if not frames:
                pre_frames+=1
                before.append(x)
                if rms>=15:
                    last+=1
                    if last>=2: frames=list(before);voiced=2;speech_frames=len(frames);t_last_voiced=time.monotonic()
                else:last=0
                if pre_frames>=wait_frames and not frames:break
            else:
                frames.append(x)
                speech_frames+=1
                if rms>11: quiet=0;voiced+=1;t_last_voiced=time.monotonic()
                else:quiet+=1
                if quiet>=28 or speech_frames>=260:break
        if frames and voiced>=6:
            y=[val for frame in frames for val in frame]
            gain=min(1/190,0.88/max(1,max(map(abs,y))))
            res=[max(-1,min(1,val*gain)) for val in y]
    finally:
        if mic is not None:
            mic.terminate()
            try:mic.wait(timeout=1)
            except sp.TimeoutExpired:mic.kill();mic.wait()
    t_end=time.monotonic()
    if meta is not None and res and t_last_voiced is not None:
        meta['speech_s']=round(len(frames)*512/16000,3)
        meta['voiced_frames']=voiced
        meta['quiet_frames']=quiet
        meta['tail_wait_s']=round(t_end-t_last_voiced,3)
        meta['t_last_voiced']=t_last_voiced
        meta['t_listen_end']=t_end
    return res
def say(text,mode='live',stats=None):
    t_say_start=time.monotonic()
    seg_count=0; tts_first_s=None; tts_total_s=0.0; first_submit_t=None; audio_dur_s=0.0
    for part in re.findall(r'.{1,35}(?:[。！？]|$)|.{1,30}[，、]|.{1,30}',text):
        if not part.strip():continue
        t_g=time.monotonic()
        r=v.generate(part,sid=0,speed=1.12)
        samples=r.samples
        if not len(samples):raise ValueError('empty audio')
        buf=array.array('h',(round(max(-1,min(1,x))*22000) for x in samples))
        data=buf.tobytes()
        dt_g=time.monotonic()-t_g
        seg_count+=1
        tts_total_s+=dt_g
        audio_dur_s+=len(buf)/r.sample_rate
        if tts_first_s is None:tts_first_s=time.monotonic()-t_say_start
        if mode in ('live','offline_play','bench_api','synth_session'):
            p=sp.Popen(['aplay','-q','-D','plug:e11mix','-t','raw','-r',str(r.sample_rate),'-c','1','-f','S16_LE'],stdin=sp.PIPE)
            try:
                try:
                    p.stdin.write(data[:8192])
                    p.stdin.flush()
                    if first_submit_t is None:first_submit_t=time.monotonic()
                    if len(data)>8192:p.stdin.write(memoryview(data)[8192:])
                except BrokenPipeError:
                    pass
                finally:
                    with contextlib.suppress(BrokenPipeError,OSError):p.stdin.close()
                rc=p.wait(timeout=25)
            except BaseException:
                p.kill();p.wait()
                raise
            if rc!=0:raise sp.CalledProcessError(rc,p.args)
        else:
            print('synthesized seconds',round(len(buf)/r.sample_rate,2))
    t_say_end=time.monotonic()
    if stats is not None:
        stats['segments']=seg_count
        stats['tts_first_s']=round(tts_first_s or 0.0,3)
        stats['tts_total_s']=round(tts_total_s,3)
        stats['audio_dur_s']=round(audio_dur_s,3)
        stats['t_first_submit']=first_submit_t
        stats['say_total_s']=round(t_say_end-t_say_start,3)
def one(audio,mode='live',meta=None,fixed_reply=None,reset=True,turn=1):
    if not audio:return None
    t0=time.monotonic()
    text=transcribe(a,audio).strip()
    text=re.sub(r'[^\u3400-\u9fffA-Za-z0-9，。？！：、,.?! %+-]','',text)[:100].strip()
    t_asr_done=time.monotonic()
    if mode=='check':print('synthetic question',text)
    elif mode=='synth_session':print('synthetic turn',turn,'question',text)
    c=clean_text(text)
    if len(c)<2 or c in NOISE_SET:return 'noise'
    if is_exit_phrase(text):return 'exit'
    print('recognized',round(t_asr_done-t0,2))
    t_llm_start=time.monotonic()
    hist_turns=0
    local_act={}
    if fixed_reply is not None:
        out=fixed_reply
        llm_src='fixed_offline'
    else:
        local_act=nasctl_call({'op':'intent','text':text,'strict':True})
        if local_act.get('matched'):
            out=str(local_act.get('reply','')).strip()
            llm_src='local_'+str(local_act.get('kind','nas'))
        else:
            llm_src='llm_api'
            try:out_txt,skill,hist_turns=query_turn(text,reset=reset)
            except (OSError,UnicodeError,ValueError):out_txt,skill,hist_turns='',None,0
            if skill:
                sres=nasctl_call({'op':'skill','action':skill.get('action',''),'arg':skill.get('arg','')})
                sreply=str(sres.get('reply','')).strip()
                if out_txt and sreply:
                    if '好' in out_txt and sreply.startswith('好的，'):sreply=sreply[3:]
                    p=out_txt.rstrip('。！？，、,.?! ')
                    out=f'{p}。{sreply}'
                else:
                    out=sreply or out_txt
                local_act=sres
                llm_src='cloud_skill_'+str(skill.get('action','nas'))
            elif out_txt:
                out=out_txt
            else:
                fb=nasctl_call({'op':'intent','text':text,'strict':False})
                if fb.get('matched'):
                    local_act=fb
                    out=str(fb.get('reply','')).strip()
                    llm_src='local_fb_'+str(fb.get('kind','nas'))
                else:
                    out=''
    t_llm_done=time.monotonic()
    if mode=='check': print('synthetic answer',out); assert out
    elif mode=='synth_session': print('synthetic turn',turn,'answer',out,'src',llm_src,'history_turns',hist_turns)
    say_stats={}
    say(out or '暂时连不上，请稍后再试。',mode,say_stats)
    if local_act.get('has_commit'):
        nasctl_call({'op':'commit'})
    t_done=time.monotonic()
    print('answered' if out else 'unavailable',round(t_done-t0,2))
    t_lv=meta.get('t_last_voiced') if meta else None
    t_fs=say_stats.get('t_first_submit')
    info={
        'mode':mode,'llm_src':llm_src,'ok':bool(out),'turn':turn,'history_turns':hist_turns,
        'speech_s':meta.get('speech_s') if meta and 'speech_s' in meta else round(len(audio)/16000,3),
        'tail_wait_s':meta.get('tail_wait_s') if meta else None,
        'asr_s':round(t_asr_done-t0,3),
        'llm_s':round(t_llm_done-t_llm_start,3),
        'tts_first_s':say_stats.get('tts_first_s'),
        'tts_total_s':say_stats.get('tts_total_s'),
        'submit_from_listen_s':round(t_fs-t0,3) if t_fs is not None else None,
        'approx_ttfa_s':round(t_fs-t_lv,3) if (t_fs is not None and t_lv is not None) else None,
        'post_listen_total_s':round(t_done-t0,3),
        'from_speech_end_total_s':round(t_done-t_lv,3) if t_lv is not None else None,
        'audio_dur_s':say_stats.get('audio_dur_s'),
        'segments':say_stats.get('segments'),
        'q_chars':len(text),'a_chars':len(out),
    }
    print('timing',json.dumps(info,separators=(',',':')))
    if not out:return 'api_error'
    return 'ok_end' if local_act.get('end_session') else 'ok'
def run_session(mode='live',readers=None,follow_wait_frames=312):
    completed_turns=0
    reason='max_turns'
    try:
        for turn in range(1,MAX_SESSION_TURNS+1):
            if turn>=2:
                time.sleep(0.35)
                if readers is None and playback_running():
                    reason='occupied'
                    break
            if readers is None:
                rdr=None
            elif readers:
                nxt=readers.pop(0)
                rdr=nxt() if callable(nxt) else nxt
            else:
                rdr=silence_vad_reader(follow_wait_frames+5)
            meta={}
            audio=listen(meta,rdr,wait_frames=(130 if turn==1 else follow_wait_frames))
            if not audio:
                reason='no_speech' if turn==1 else 'timeout'
                break
            status=one(audio,mode,meta,reset=(turn==1),turn=turn)
            if status=='noise':
                reason='noise' if turn==1 else 'timeout'
                break
            if status=='exit':
                if turn>=2 or mode=='synth_session':
                    say('好的，再见。',mode)
                reason='user_exit'
                break
            if status=='ok_end':
                completed_turns=turn
                reason='local_action'
                break
            if status!='ok':
                reason='api_error'
                break
            completed_turns=turn
    finally:
        nas_end=nasctl_call({'op':'session_end'})
        cleared=clear_context()
        print('session end',json.dumps({'mode':mode,'reason':reason,'turns':completed_turns,'context_cleared':cleared,'resumed':bool(nas_end.get('resumed'))},separators=(',',':')))
def serve():
    os.umask(0o077)
    s=socket.socket(socket.AF_UNIX,socket.SOCK_DGRAM)
    path=runtime/'notify';path.unlink(missing_ok=True)
    s.bind(str(path));print('ready')
    while True:
        cmd=s.recv(16).strip()
        if cmd==b'T':
            with wave.open('q1.wav') as w:
                try: one([x/32768 for x in array.array('h',w.readframes(w.getnframes()))],'check')
                except Exception as e:print('check failed',type(e).__name__)
                finally: clear_context()
            continue
        if cmd in BENCH_MAP:
            fn,bmode,reply=BENCH_MAP[cmd]
            busy=runtime/'busy'
            busy.touch()
            try:
                meta={}
                one(listen(meta,wav_vad_reader(fn)),bmode,meta,reply,reset=True,turn=1)
            except Exception as e:print('bench error',cmd.decode('ascii','replace'),type(e).__name__)
            finally:
                if bmode=='bench_api':clear_context()
                if bmode in ('offline_play','bench_api'):time.sleep(0.45)
                busy.unlink(missing_ok=True)
            continue
        if cmd in (b'M1',b'M2',b'N0') or cmd in N9_MAP or cmd in S_MAP:
            busy=runtime/'busy'
            busy.touch()
            try:
                if cmd==b'M1':
                    readers=[
                        lambda:tts_vad_reader('中国的首都是哪里？'),
                        lambda:tts_vad_reader('那里有什么著名的美食？'),
                        lambda:tts_vad_reader('好的再见'),
                    ]
                    run_session('synth_session',readers=readers,follow_wait_frames=95)
                elif cmd==b'M2':
                    readers=[
                        lambda:tts_vad_reader('李白是哪个朝代的诗人？'),
                        lambda:silence_vad_reader(100),
                    ]
                    run_session('synth_session',readers=readers,follow_wait_frames=95)
                elif cmd==b'N0':
                    readers=[
                        lambda:tts_vad_reader('查询存储空间'),
                        lambda:tts_vad_reader('现在系统负载多少'),
                        lambda:tts_vad_reader('查看内存占用'),
                        lambda:tts_vad_reader('设备温度和运行时间'),
                        lambda:silence_vad_reader(40),
                    ]
                    run_session('synth_session',readers=readers,follow_wait_frames=35)
                else:
                    prompt=N9_MAP[cmd] if cmd in N9_MAP else S_MAP[cmd]
                    readers=[lambda p=prompt:tts_vad_reader(p),lambda:silence_vad_reader(40)]
                    run_session('synth_session',readers=readers,follow_wait_frames=35)
            except Exception as e:print('session test error',cmd.decode('ascii','replace'),type(e).__name__)
            finally:
                time.sleep(0.45)
                busy.unlink(missing_ok=True)
            continue
        if cmd!=b'Q':continue
        busy=runtime/'busy'
        busy.touch()
        try:
            run_session('live')
        except Exception as e:print('voice error',type(e).__name__)
        finally:
            time.sleep(0.45)
            busy.unlink(missing_ok=True)
if __name__=='__main__':
    t0=time.monotonic()
    a=asr()
    t1=time.monotonic()
    v=tts()
    t2=time.monotonic()
    print('models loaded',round(t1-t0,2),round(t2-t1,2))
    if sys.argv[1:]==['--live']:serve()
    else:
        with wave.open('q1.wav') as w:
            one([x/32768 for x in array.array('h',w.readframes(w.getnframes()))],'check')
