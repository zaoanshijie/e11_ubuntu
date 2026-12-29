#!/usr/bin/python3
"""A text-only OpenAI-compatible chat relay for a local Unix socket. No audio device access."""
import ipaddress,json,os,re,socket,struct,time,urllib.request,urllib.error,urllib.parse
from pathlib import Path
from collections import deque
SYS_PROMPT="你是中文智能音箱小飞。当用户想控制本机音乐（播放、点歌、暂停、继续、停止、切歌、切换模式）、调节音箱音量，或查看本机存储空间、负载、内存、温度、运行时间、系统状态时（包括晦涩口语、暗示或长句末尾顺带提出），必须调用 device_skill 工具执行，不要只口头答应；若用户同时聊了心情或其他话题，在 prefix_speech 中用十五字内口语简短回应。普通问答不调用工具，结合上下文直接一到两句自然口语简答，二十五字以内，不用表情、格式、英文、网址或推理过程，数字写汉字。你无法联网查实时新闻，也不支持音乐和状态之外的设备操作。"
ALLOWED_ACTIONS=('play','pause','resume','stop','next','prev','mode','vol_up','vol_down','vol_set','vol_query','mute','music_info','status')
TOOLS=[{
    "type":"function",
    "function":{
        "name":"device_skill",
        "description":"控制本机音箱播放本地音乐、调节音量，或只读查询本机NAS存储容量、系统负载、内存、芯片温度、运行时间与整体状态。",
        "parameters":{
            "type":"object",
            "properties":{
                "action":{"type":"string","enum":list(ALLOWED_ACTIONS)},
                "arg":{"type":"string","description":"可选参数：play填歌手或歌名关键词(泛指放歌留空；外号转正式名如周董填周杰伦)；mode填随机播放/单曲循环/列表循环/顺序播放；vol_set填0到100整数；status填storage/load/memory/temp/uptime/version/summary"},
                "prefix_speech":{"type":"string","description":"可选：若用户除了设备指令还聊了心情或其他问题，先用十五字内纯中文口语回应那部分；纯控制或纯查询留空"}
            },
            "required":["action"]
        }
    }
}]
MAX_HISTORY=6
CONTEXT_TTL=90.0
RATE_LIMIT=12
def validate_base_url(raw):
    base=str(raw or '').strip().rstrip('/')
    u=urllib.parse.urlparse(base)
    if u.scheme!='https' or not u.hostname or u.username or u.password or u.query or u.fragment:
        raise ValueError('invalid base_url')
    host=u.hostname.lower().rstrip('.')
    if host=='localhost' or host.endswith('.localhost'):
        raise ValueError('unsafe host')
    try:
        ip=ipaddress.ip_address(host)
        if ip.is_private or ip.is_loopback or ip.is_link_local or ip.is_reserved or ip.is_multicast:
            raise ValueError('unsafe ip')
    except ValueError as e:
        if str(e)=='unsafe ip':raise
    return base
def get_config():
    from studio import CFG
    path=CFG/'studio.json'
    if not path.exists():path=path.with_name('api.json')
    if path.is_symlink() or path.stat().st_mode & 0o077: raise ValueError('unsafe settings')
    cfg=json.loads(path.read_text(encoding='utf-8-sig'))
    base=validate_base_url(cfg.get('base_url'))
    model=str(cfg.get('model','')).strip()
    key=str(cfg.get('api_key','')).strip()
    if not re.fullmatch(r'[A-Za-z0-9._:/-]{2,80}',model) or len(key)<8:
        raise ValueError('invalid settings')
    out={'base_url':base,'model':model,'api_key':key}
    for opt in ('enable_thinking','thinking','enable_tools'):
        if opt in cfg:out[opt]=cfg[opt]
    return out
class BlockRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args): return None
client=urllib.request.build_opener(urllib.request.ProxyHandler({}),BlockRedirect)
def sanitize_text(raw,limit=54):
    s=re.sub(r'<think>.*?</think>','',str(raw or ''),flags=re.S).strip()
    s=re.sub(r'[^\u3400-\u9fff0-9。？！，、：,.?! ]','',s).strip()
    if not re.search(r'[\u3400-\u9fff0-9]',s):return ''
    if len(s)>limit: s=s[:limit].rsplit('。',1)[0]+'。' if '。' in s[:limit] else s[:limit]+'。'
    return s
def _post_chat(cfg,payload):
    from studio import public_endpoint
    public_endpoint(cfg['base_url'])
    data=json.dumps(payload,ensure_ascii=False).encode('utf-8')
    req=urllib.request.Request(
        cfg['base_url']+'/chat/completions',
        data=data,
        headers={
            'Authorization':'Bearer '+cfg['api_key'],
            'Content-Type':'application/json',
            'User-Agent':'OpenAI/Python 1.0',
        },
    )
    with client.open(req,timeout=25) as r:
        return json.loads(r.read(65536))
def answer(text,history_pairs):
    if not re.fullmatch(r'[\u3400-\u9fffA-Za-z0-9，。？！：、,.?! %+-]{2,100}',text):
        return '',None
    msg=[{"role":"system","content":SYS_PROMPT}]
    for u_txt,a_txt in history_pairs:
        msg.append({"role":"user","content":u_txt})
        msg.append({"role":"assistant","content":a_txt})
    msg.append({"role":"user","content":text})
    cfg=get_config()
    payload=dict(model=cfg['model'],messages=msg,max_tokens=512,temperature=0.35,stream=False)
    for opt in ('enable_thinking','thinking'):
        if opt in cfg:payload[opt]=cfg[opt]
    if cfg.get('enable_tools',True) is not False:
        payload['tools']=TOOLS
    try:
        obj=_post_chat(cfg,payload)
    except urllib.error.HTTPError as e:
        if e.code==400 and 'tools' in payload:
            payload.pop('tools',None)
            obj=_post_chat(cfg,payload)
        else:
            raise
    mobj=obj['choices'][0]['message']
    tcs=mobj.get('tool_calls') or []
    if tcs:
        fn=(tcs[0].get('function') or {})
        if fn.get('name')=='device_skill':
            try:args=json.loads(fn.get('arguments') or '{}')
            except Exception:args={}
            act=str(args.get('action') or '').strip()
            if act in ALLOWED_ACTIONS:
                arg=re.sub(r'[^\u3400-\u9fffA-Za-z0-9._ -]','',str(args.get('arg') or '')).strip()[:40]
                prefix=sanitize_text(str(args.get('prefix_speech') or '') or str(mobj.get('content') or ''),limit=32)
                return prefix,{'action':act,'arg':arg}
    return sanitize_text(mobj.get('content'),limit=54),None
def serve():
    os.umask(0o077)
    sock=socket.socket(socket.AF_UNIX)
    path=Path('/run/e11studio-qwen/api')
    path.unlink(missing_ok=True)
    sock.bind(str(path));sock.listen(4)
    recent=deque()
    history=deque(maxlen=MAX_HISTORY)
    last_ts=0.0
    print('ready')
    while True:
        c,_=sock.accept()
        with c:
            c.settimeout(2)
            if struct.unpack('3i',c.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12))[1]!=os.getuid(): continue
            try:
                line=c.makefile('rb').readline(2048).decode('utf-8').strip()
                if not line:continue
                now=time.monotonic()
                if line.startswith('{'):
                    req=json.loads(line)
                    op=req.get('op')
                    if op=='clear':
                        history.clear();last_ts=0.0
                        print('context cleared')
                        c.sendall((json.dumps({'ok':True,'history_turns':0})+'\n').encode('utf-8'))
                        continue
                    if op=='status':
                        if history and now-last_ts>CONTEXT_TTL:
                            history.clear();last_ts=0.0
                        cfg=get_config()
                        c.sendall((json.dumps({'ok':True,'history_turns':len(history),'model':cfg['model']})+'\n').encode('utf-8'))
                        continue
                    if op!='ask':continue
                    if req.get('reset') or (history and now-last_ts>CONTEXT_TTL):
                        history.clear();last_ts=0.0
                    while recent and recent[0]<now-60: recent.popleft()
                    if len(recent)>=RATE_LIMIT:
                        print('rate limited')
                        c.sendall((json.dumps({'answer':'','skill':None,'history_turns':len(history),'rate_limited':True})+'\n').encode('utf-8'))
                        continue
                    text=str(req.get('text','')).strip()
                    recent.append(now)
                    out,skill=answer(text,list(history))
                    if skill:
                        hist_txt=(out+f'（已执行本机操作：{skill["action"]}）').strip()
                        history.append((text,hist_txt))
                        last_ts=time.monotonic()
                        c.sendall((json.dumps({'answer':out,'skill':skill,'history_turns':len(history)},ensure_ascii=False)+'\n').encode('utf-8'))
                        print('text request complete',round(time.monotonic()-now,2),'turns',len(history),'skill',skill['action'])
                    else:
                        if out:
                            history.append((text,out))
                            last_ts=time.monotonic()
                        c.sendall((json.dumps({'answer':out,'skill':None,'history_turns':len(history)},ensure_ascii=False)+'\n').encode('utf-8'))
                        print('text request complete',round(time.monotonic()-now,2),'turns',len(history))
                else:
                    while recent and recent[0]<now-60: recent.popleft()
                    if len(recent)>=RATE_LIMIT:continue
                    recent.append(now)
                    out,_=answer(line,[])
                    c.sendall(out.encode('utf-8'))
                    print('text request complete',round(time.monotonic()-now,2),'turns',0)
            except urllib.error.HTTPError as e: print('HTTP',e.code)
            except Exception as e: print('request failure',type(e).__name__)
if __name__=='__main__': serve()
