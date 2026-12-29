"""Admin-only settings. Never return secrets to the client."""
import json, os, ipaddress, re, socket, tempfile, threading, time
from urllib.parse import urlsplit
from pathlib import Path

import deploy, subprocess, sys
legacy_home=Path('/home/admin/e11-talk57')
TALK=legacy_home if (legacy_home/'cfg').is_dir() else deploy.DATA
CFG=TALK/'cfg'
RUN=Path('/run/e11panel')
BASE=Path('/run')
LOCK=threading.Lock()
DEFAULT=dict(word='小飞小飞',sensitivity='normal',turns=10,cloud=False,enable_tools=True,tts_enabled=False)
ROLES=('nasctl','localvoice','qwen','wake')

def write(path,text):
    with tempfile.NamedTemporaryFile(mode='w',encoding='utf8',dir=path.parent,delete=False) as f:
        f.write(text)
    os.replace(f.name,path)

def settings():
    path=CFG/'studio.json'
    if not path.exists():path=CFG/'api.json'
    if not path.exists():return DEFAULT.copy()
    if path.is_symlink() or path.stat().st_mode & 0o077:
        raise ValueError('请检查语音配置文件权限，应为 600')
    return {**DEFAULT,**json.loads(path.read_text(encoding='utf-8-sig'))}

def proxy_address(u,ip):
    # Opt-in for a single DNS name on networks using synthetic proxy answers.
    if ip not in ipaddress.ip_network('198.18.0.0/15') or u.port not in (None,443):
        return False
    allow=CFG/'proxy-host'
    if not allow.is_file() or allow.is_symlink() or allow.stat().st_mode & 0o077:
        return False
    host=allow.read_text('ascii').strip().lower()
    return bool(re.fullmatch(r'[a-z0-9.-]+[.][a-z]{2,63}',host)) and host==u.hostname

def public_endpoint(base):
    u=urlsplit(base)
    if (u.scheme!='https' or not u.hostname or u.username is not None or u.password is not None
        or u.query or u.fragment or not re.fullmatch(r'[A-Za-z0-9.-]+(:\d{1,5})?',u.netloc)
        or not re.fullmatch(r'[/A-Za-z0-9_.~-]*',u.path) or '..' in u.path or len(base)>300):
        raise ValueError('请填写公网 HTTPS 根地址，不含参数和密钥')
    try:
        addresses=socket.getaddrinfo(u.hostname,u.port or 443,type=socket.SOCK_STREAM)
    except (OSError,ValueError):
        raise ValueError('无法解析接口地址，请检查网络和端口')
    for addr in addresses:
        ip=ipaddress.ip_address(addr[4][0])
        if proxy_address(u,ip):continue
        if not ip.is_global or ip.is_multicast:
            raise ValueError('接口不能指向内网或本机')

    return addresses

def keyword(word):
    if not re.fullmatch('[一-鿿]{3,8}',word):raise ValueError('请输入 3 至 8 个汉字')
    mapping=json.loads(Path(__file__).with_name('pinyin.json').read_text('utf8'))
    if any(ch not in mapping for ch in word):raise ValueError('包含模型不支持的读音，请换用常用字')
    return ' '.join(mapping[ch] for ch in word)+' @'+word+'\n'

def unit(role):
    return BASE/('e11studio-'+role)

def active(role):
    try:return time.time()-(unit(role)/'alive').stat().st_mtime < 5
    except OSError:return False

installer=None

def deploy_start():
    global installer
    if installer is not None and installer.poll() is None:return
    deploy.progress('loading','正在检查本地资源',0)
    installer=subprocess.Popen([sys.executable,'-IB',str(deploy.SERVER/'deploy.py')])

def setup_state():
    st=deploy.status()
    if st['stage']=='loading' and installer is not None and installer.poll() is not None:
        return dict(stage='error',text='部署中断，请重试',percent=0)
    return st

def missing():
    result=[f for f in ('arecord','aplay','ffmpeg','ffprobe','amixer','pgrep') if not (Path('/usr/bin')/f).is_file()]
    try:cards=Path('/proc/asound/cards').read_text()
    except OSError:cards=''
    for card in ['rockchipi2s1sou','E11PDM']:
        if card not in cards:result.append(card)
    return result

def state(c):
    enabled=(RUN/'voice.json').exists()
    roles=[r for r in ROLES if r!='qwen' or c['cloud'] or c['tts_enabled']]
    setup=setup_state()
    problem=missing()
    legacy=any((BASE/p).exists() for p in ('e11-localvoice/notify','e11-nasctl/sock','e11-qwen/api','systemd/system/e11panel-runtime.service.d/81-e11-wake.conf'))
    faults=[r for r in roles if (unit(r)/'error').exists() or not active(r)]
    reason=('请先停止旧版语音服务并撤销共享设置' if legacy else setup['text'] if setup['stage']!='ready' else '请检查 E11 系统镜像，缺少 · '+', '.join(problem) if problem else '服务未就绪 · '+', '.join(faults) if faults else '')
    ready=enabled and not reason and (unit('wake')/'ready').exists()
    return dict(setup=setup,**{k:c[k] for k in DEFAULT},model=c.get('model',''),base_url=c.get('base_url',''),
                speech=dict(provider=c.get('tts_provider','dash'),base_url=c.get('tts_base_url',''),
                    voice=c.get('tts_voice','longanhuan_v3.1'),model=c.get('tts_model','qwen-audio-3.1-tts-flash'),
                    has_key=bool(c.get('tts_api_key'))),has_key=bool(c.get('api_key')),enabled=enabled,ready=bool(ready),reason=reason,
                busy=(unit('localvoice')/'busy').exists())

def handle(obj):
    op=obj['op']
    if op in ('studio.test','studio.preview'):
        import cloud
        return cloud.probe(op,obj['value'],settings())
    if op=='studio.screen':
        import display
        return display.select(obj.get('value'))
    with LOCK:
        if op=='studio.stop':
            (RUN/'voice.json').unlink(missing_ok=True)
            return {'enabled':False}
        c=settings()
        if op=='studio.state':return state(c)
        if (RUN/'voice.json').exists():raise ValueError('请先关闭小飞再调整设置')
        if op=='studio.retry':
            if setup_state()['stage']!='error':raise ValueError('当前无需重试')
            deploy_start()
            return state(c)
        if op=='studio.save':
            a=obj['value']
            word=a['word'].strip()
            keyword(word)
            if a['sensitivity'] not in ('low','normal','high') or a['turns'] not in (1,3,6,10):
                raise ValueError('请检查唤醒或对话设置')
            base=a['base_url'].strip().rstrip('/')
            model=a['model'].strip()
            key=a.get('key','').strip()
            old=c.get('base_url','').rstrip('/')
            if a.get('forget'):
                base=model=key=''
                a['cloud']=False
                c['api_key']=''
            if base!=old and not key and not a.get('forget'):
                raise ValueError('更换接口地址时必须重新输入密钥')
            if base!=old or model!=c.get('model'):
                c.pop('thinking',None)
                c.pop('enable_thinking',None)
            key=key or c.get('api_key','')
            if a['cloud'] or base or model or key:
                if a['cloud'] or base!=old:public_endpoint(base)
                if not re.fullmatch(r'[A-Za-z0-9._:/-]{2,80}',model):raise ValueError('请填写有效的模型 ID')
                if not re.fullmatch(r'[!-~]{8,1024}',key):raise ValueError('请检查 API Key')
            c.update(word=word,sensitivity=a['sensitivity'],turns=a['turns'],base_url=base,model=model,
                     api_key=key,cloud=a['cloud'] is True,enable_tools=a['enable_tools'] is True)
            if 'speech' in a:
                import cloud
                t=a['speech']
                c['tts_enabled']=t.get('enabled') is True
                if c['tts_enabled'] and t.get('consent') is not True:
                    raise ValueError('请先确认云端播报的文字发送范围')
                if t.get('forget'):
                    c={k:v for k,v in c.items() if not k.startswith('tts_')}
                    c['tts_enabled']=False
                elif c['tts_enabled'] or t.get('key') or t.get('configured'):
                    info=cloud.speech_settings(t,c)
                    if c['tts_enabled'] or info['base_url']!=c.get('tts_base_url'):public_endpoint(info['base_url'])
                    c.update({'tts_'+k:v for k,v in info.items()})
            if CFG.is_symlink() or TALK.is_symlink():raise ValueError('配置路径异常')
            CFG.mkdir(mode=0o700,parents=True,exist_ok=True)
            write(CFG/'studio.json',json.dumps(c,ensure_ascii=False))
            return state(c)
        if op!='studio.start':raise ValueError('不支持的操作')
        st=state(c)
        if st['reason']:raise ValueError(st['reason'])
        if c['cloud']:
            if not st['has_key']:raise ValueError('请先配置模型和密钥')
            public_endpoint(c['base_url'])
        if c['tts_enabled']:public_endpoint(c['tts_base_url'])
        if any((unit(r)/'running').exists() for r in ROLES):raise ValueError('服务正在退出，请稍后重试')
        write(RUN/'keywords.txt',keyword(c['word']))
        write(RUN/'voice.json',json.dumps({k:c[k] for k in DEFAULT}))
        return state(c)
