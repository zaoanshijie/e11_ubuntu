"""One-shot fixed probes and an opt-in speech relay. No audio input, files or history."""
import base64, http.client, io, json, os, re, socket, ssl, struct, threading, time, wave
from urllib.parse import urlsplit
from pathlib import Path

SAMPLE='你好，我是小飞。今天想听点什么？我陪你慢慢选。'
SOCK=Path('/run/e11studio-qwen/speech')
MAX=3200000
gate=threading.Lock()

def credentials(a,c,prefix=''):
    base=str(a.get('base_url','')).strip().rstrip('/')
    model=str(a.get('model','')).strip()
    key=str(a.get('key','')).strip()
    if not key:
        if base!=str(c.get(prefix+'base_url','')).rstrip('/'):
            raise ValueError('更换地址后请重新输入对应的密钥')
        key=c.get(prefix+'api_key','')
    if not re.fullmatch(r'[!-~]{8,1024}',key):raise ValueError('请检查 API Key')
    if not re.fullmatch(r'[A-Za-z0-9._:/-]{2,80}',model):raise ValueError('请填写有效的模型 ID')
    return dict(base_url=base,model=model,api_key=key)

def speech_settings(a,c):
    conf=credentials(a,c,'tts_')
    voice=str(a.get('voice','')).strip()
    provider=a.get('provider')
    if provider not in ('dash','compatible') or not re.fullmatch(r'[A-Za-z0-9_.:-]{1,100}',voice):
        raise ValueError('请选择合成服务和音色 ID')
    if provider!=c.get('tts_provider',provider) and not str(a.get('key','')).strip():
        raise ValueError('切换合成协议后请重新输入语音密钥')
    return dict(conf,provider=provider,voice=voice)

def post(conf,path,payload,sse=False):
    from studio import public_endpoint
    url=conf['base_url']
    addresses=public_endpoint(url)
    u=urlsplit(url)
    # Connect to a validated address, with certificate and SNI bound to the configured hostname.
    conn=http.client.HTTPSConnection(u.hostname,u.port or 443,timeout=10,context=ssl.create_default_context())
    ip=next((a[4][0] for a in addresses if a[0]==socket.AF_INET),addresses[0][4][0])
    conn._create_connection=lambda target,timeout,*args,**kwargs: socket.create_connection((ip,target[1]),timeout)
    headers={'Authorization':'Bearer '+conf['api_key'],'Content-Type':'application/json','User-Agent':'OpenAI/Python 1.0'}
    if sse:headers['X-DashScope-SSE']='enable'
    try:
        conn.request('POST',u.path+path,body=json.dumps(payload,ensure_ascii=False).encode(),headers=headers)
        res=conn.getresponse()
        if res.status!=200:
            msg={400:'请求参数或模型不兼容',401:'密钥无效或已失效',402:'请检查余额',403:'没有模型权限或地域不匹配',404:'地址或模型不存在',429:'请求过多或配额不足'}.get(res.status,'请检查地址和服务状态')
            raise ValueError(f'HTTP {res.status} · {msg}')
        if sse:return chunks(res)
        data=res.read(MAX+1)
        if len(data)>MAX:raise ValueError('返回内容过大')
        return data
    except ssl.SSLError:raise ValueError('HTTPS 证书验证失败，请检查地址和系统时间') from None
    except TimeoutError:raise ValueError('接口超时，请检查网络或稍后重试') from None
    except (OSError,http.client.HTTPException):raise ValueError('无法连接服务，请核对地址和网络') from None
    finally:conn.close()

def chunks(res):
    data=bytearray()
    start=time.monotonic()
    total=0
    for line in iter(lambda:res.readline(MAX+1),b''):
        total+=len(line)
        if total>MAX*2 or time.monotonic()-start>15:break
        if not line.startswith(b'data:'):continue
        try:
            out=json.loads(line[5:])['output']
            raw=(out.get('audio') or {}).get('data')
            if raw:data.extend(base64.b64decode(raw,validate=True))
            if len(data)>MAX:break
            if out.get('finish_reason')=='stop' and data:return bytes(data)
        except Exception:break
    raise ValueError('未收到完整音频，请核对合成模型和音色')

def synth(conf,text):
    if conf['provider']=='dash':
        payload=dict(model=conf['model'],input=dict(text=text,voice=conf['voice'],format='pcm',sample_rate=24000))
        data=post(conf,'/services/audio/tts/SpeechSynthesizer',payload,True)
        rate=24000
    else:
        payload=dict(model=conf['model'],input=text,voice=conf['voice'],response_format='wav')
        raw=post(conf,'/audio/speech',payload)
        try:
            with wave.open(io.BytesIO(raw)) as f:
                if f.getnchannels()!=1 or f.getsampwidth()!=2:raise ValueError()
                rate=f.getframerate()
                data=f.readframes(MAX)
        except Exception:raise ValueError('服务需支持单声道 16 位 PCM WAV') from None
    if not 8000<=rate<=48000 or len(data)%2 or not rate//5<len(data)<=rate*60 or not any(data):
        raise ValueError('音频为空或时长、采样率异常')
    return rate,data

def probe(kind,a,c):
    start=time.monotonic()
    if not gate.acquire(False):raise ValueError('测试正在进行，请稍候')
    try:
        if kind=='studio.test':
            cfg=credentials(a,c)
            payload=dict(model=cfg['model'],messages=[dict(role='user',content='请只回复：连接成功')],stream=False,max_tokens=512,temperature=0.35)
            if cfg['base_url']==c.get('base_url') and cfg['model']==c.get('model'):
                for k in ('thinking','enable_thinking'):
                    if k in c:payload[k]=c[k]
            if a.get('enable_tools') is True:
                from bridge import TOOLS
                payload['tools']=TOOLS
            data=post(cfg,'/chat/completions',payload)
            try:
                reply=json.loads(data)['choices'][0]['message']['content']
                if not isinstance(reply,str) or not re.sub(r'<think>.*?</think>','',reply,flags=re.S).strip():raise ValueError()
            except Exception:raise ValueError('已连接，但模型没有返回有效文本，请检查模型或思考模式') from None
            out={'model':cfg['model']}
        else:
            cfg=speech_settings(a,c)
            rate,data=synth(cfg,SAMPLE)
            buf=io.BytesIO()
            with wave.open(buf,'wb') as w:
                w.setparams((1,2,rate,0,'NONE','NONE'));w.writeframes(data)
            out={'wav':base64.b64encode(buf.getvalue()).decode()}
        return dict(out,ms=round((time.monotonic()-start)*1000))
    finally:gate.release()

def serve():
    from studio import settings,RUN
    SOCK.unlink(missing_ok=True)
    with socket.socket(socket.AF_UNIX) as s:
        s.bind(str(SOCK));s.listen(2)
        while True:
            conn,_=s.accept()
            with conn:
                try:
                    conn.settimeout(3)
                    if struct.unpack('3i',conn.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12))[1]!=os.getuid():continue
                    if not json.loads((RUN/'voice.json').read_text()).get('tts_enabled'):continue
                    conf=settings()
                    if not conf.get('tts_enabled'):continue
                    text=json.loads(conn.makefile('rb').readline(2048))
                    if not isinstance(text,str) or not 1<=len(text)<=256:continue
                    cfg={k:conf['tts_'+k] for k in ('provider','voice','api_key','model','base_url')}
                    rate,data=synth(cfg,text)
                    conn.sendall(struct.pack('!II',rate,len(data))+data)
                except Exception:continue

def remote(text):
    with socket.socket(socket.AF_UNIX) as s:
        s.settimeout(16);s.connect(str(SOCK))
        s.sendall(json.dumps(text,ensure_ascii=False).encode()+b'\n')
        with s.makefile('rb') as f:
            rate,n=struct.unpack('!II',f.read(8))
            if n>MAX:raise ValueError()
            data=f.read(n)
            if not n or len(data)!=n:raise ValueError()
            return rate,data

